@testable import DarIAData
import Foundation
import Testing

struct ChatRepositoryTests {
    @Test func forwardsTheRequestToTheServiceOfItsProvider() async throws {
        let service = ChatServiceSpy(reply: "Fascinating.")
        let repository = ChatRepository(services: [.appleIntelligence: service])
        let request = ChatRequestStub(messages: [
            ChatMessageStub(role: .user, text: "Hi"),
            ChatMessageStub(role: .assistant, text: "Hello."),
            ChatMessageStub(role: .user, text: "  How are you?  ")
        ])

        let response = try await repository.send(request)

        #expect(response.text == "Fascinating.")
        let received = try #require(await service.received)
        #expect(received.question.text == "How are you?")
        #expect(!received.hasImages)
        #expect(received.history.map(\.text) == ["Hi", "Hello."])
    }

    @Test func acceptsAQuestionWithOnlyAnImage() async throws {
        let service = ChatServiceSpy(reply: "A plant.")
        let repository = ChatRepository(services: [.appleIntelligence: service])
        let image = Data([0xFF, 0xD8])
        let request = ChatRequestStub(messages: [ChatMessageStub(role: .user, text: " ", imageData: image)])

        _ = try await repository.send(request)

        let received = try #require(await service.received)
        #expect(received.question.imageData == image)
        #expect(received.question.text.isEmpty)
        #expect(received.hasImages)
    }

    @Test func registersAServiceForEveryProvider() {
        let registered = Set(ChatRepository.defaultServices.keys)

        #expect(registered == Set(ChatProvider.Kind.allCases))
    }

    @Test func throwsWhenTheProviderHasNoService() async {
        let repository = ChatRepository(services: [:])
        let request = ChatRequestStub(messages: [ChatMessageStub(role: .user, text: "Hi")])

        await #expect(throws: ChatRepositoryError.unsupportedProvider(.appleIntelligence)) {
            try await repository.send(request)
        }
    }

    @Test func classifiesTheConversationWithItsClassifier() async throws {
        let classifier = ClassifierSpy(kind: .needsWeb)
        let repository = ChatRepository(services: [:], classifier: classifier)
        let messages: [any ChatMessageProtocol] = [
            ChatMessageStub(role: .user, text: "Weather in Madrid?"),
            ChatMessageStub(role: .assistant, text: "Sunny."),
            ChatMessageStub(role: .user, text: "And tomorrow?")
        ]

        let kind = try await repository.classify(messages)

        #expect(kind == .needsWeb)
        let received = try #require(await classifier.received)
        #expect(received.question.text == "And tomorrow?")
        #expect(received.history.count == 2)
    }

    @Test func summarizesTheMessagesWithTextWithItsSummarizer() async throws {
        let summarizer = SummarizerSpy(summary: "Identifying a plant")
        let repository = ChatRepository(services: [:], summarizer: summarizer)
        let messages: [any ChatMessageProtocol] = [
            ChatMessageStub(role: .user, text: "  What plant is this?  "),
            ChatMessageStub(role: .assistant, text: " "),
            ChatMessageStub(role: .assistant, text: "A pothos.")
        ]
        let summary = try await repository.summarize(messages)
        #expect(summary == "Identifying a plant")
        let received = try #require(await summarizer.received)
        #expect(received.map(\.text) == ["What plant is this?", "A pothos."])
    }

    @Test func summarizingAConversationWithoutTextThrowsMissingQuestion() async {
        let repository = ChatRepository(services: [:], summarizer: SummarizerSpy(summary: "Unused"))
        await #expect(throws: ChatRepositoryError.missingQuestion) {
            try await repository.summarize([ChatMessageStub(role: .user, text: " ")])
        }
    }

    @Test func summarizerPromptKeepsTheFirstMessages() {
        let messages = (1...8).map { ChatRequestDAO.Message(role: .user, text: "Message \($0)") }
        let prompt = AppleConversationSummarizer<OnDeviceModelSource>.prompt(for: messages)
        #expect(prompt.contains("User: Message 6"))
        #expect(!prompt.contains("Message 7"))
    }

    @Test func classifierPromptKeepsTheLatestContext() throws {
        let request = try ChatRequestDAO(ChatRequestStub(messages: (1...7).map {
            ChatMessageStub(role: $0.isMultiple(of: 2) ? .assistant : .user, text: "m\($0)")
        }))

        let prompt = AppleMessageClassifier<OnDeviceModelSource>.prompt(for: request)

        #expect(!prompt.contains("m2"))
        #expect(prompt.contains("Assistant: m6"))
        #expect(prompt.hasSuffix("Last message:\nUser: m7"))
    }

    @Test func throwsWhenTheLastMessageIsNotAQuestion() async {
        let repository = ChatRepository(services: [.appleIntelligence: ChatServiceSpy(reply: "")])
        let request = ChatRequestStub(messages: [
            ChatMessageStub(role: .user, text: "Hi"),
            ChatMessageStub(role: .assistant, text: "Hello.")
        ])

        await #expect(throws: ChatRepositoryError.missingQuestion) {
            try await repository.send(request)
        }
    }
}

private actor ChatServiceSpy: ChatProviderService {
    private let reply: String
    private(set) var received: ChatRequestDAO?

    init(reply: String) {
        self.reply = reply
    }

    func send(_ request: ChatRequestDAO) async throws -> ChatResponseDAO {
        received = request
        return ChatResponseDAO(text: reply)
    }
}

private actor ClassifierSpy: ChatMessageClassifier {
    private let kind: ChatMessageKind
    private(set) var received: ChatRequestDAO?

    init(kind: ChatMessageKind) {
        self.kind = kind
    }

    func classify(_ request: ChatRequestDAO) async throws -> ChatMessageKind {
        received = request
        return kind
    }
}

struct ChatPersonaTests {
    @Test func namesTheLanguageToAnswerIn() {
        let instructions = ChatPersona.instructions(replyLanguage: "Spanish")

        #expect(instructions.hasPrefix("You are DarIA"))
        #expect(instructions.contains("Always answer in Spanish"))
    }

    @Test func asksForTheLanguageWhenAnImageComesWithoutText() {
        #expect(ChatPersona.imageOnlyPrompt(language: "Spanish").hasSuffix("in Spanish."))
    }
}

struct ChatLanguageTests {
    @Test func usesTheLanguageOfTheQuestion() throws {
        let request = try ChatRequestDAO(ChatRequestStub(messages: [
            ChatMessageStub(role: .user, text: "¿Qué tiempo va a hacer mañana en Madrid?")
        ]))

        #expect(request.replyLanguage == "Spanish")
    }

    @Test func aShortQuestionTakesTheLanguageOfTheEarlierMessages() throws {
        let request = try ChatRequestDAO(ChatRequestStub(messages: [
            ChatMessageStub(role: .user, text: "Je voudrais une recette de crêpes pour ce soir, s'il te plaît."),
            ChatMessageStub(role: .assistant, text: "Here you go."),
            ChatMessageStub(role: .user, text: "ok")
        ]))

        #expect(request.replyLanguage == "French")
    }

    @Test func anImageWithoutTextTakesTheLanguageOfTheEarlierMessages() throws {
        let request = try ChatRequestDAO(ChatRequestStub(messages: [
            ChatMessageStub(role: .user, text: "Voy a mandarte una foto de mi planta, a ver qué le pasa."),
            ChatMessageStub(role: .assistant, text: "Adelante."),
            ChatMessageStub(role: .user, text: "", imageData: Data([0xFF, 0xD8]))
        ]))

        #expect(request.replyLanguage == "Spanish")
    }

    @Test func followsTheUserWhenTheyChangeLanguage() throws {
        let request = try ChatRequestDAO(ChatRequestStub(messages: [
            ChatMessageStub(role: .user, text: "¿Cuál es la capital de Australia?"),
            ChatMessageStub(role: .assistant, text: "Canberra."),
            ChatMessageStub(role: .user, text: "And what is the population of that city?")
        ]))

        #expect(request.replyLanguage == "English")
    }
}

struct ChatResponseDAOTests {
    @Test func joinsSentencesBrokenIntoLines() {
        let text = ChatResponseDAO.joiningLineBreaks(in: "Hola.\nComo si eso\nimportara.\n")

        #expect(text == "Hola. Como si eso importara.")
    }

    @Test func keepsParagraphsAndLists() {
        let text = ChatResponseDAO.joiningLineBreaks(in: "Dos cosas:\n- una\n- otra\n\nY ya.")

        #expect(text == "Dos cosas:\n- una\n- otra\n\nY ya.")
    }
}

private actor SummarizerSpy: ChatConversationSummarizer {
    private let summary: String
    private(set) var received: [ChatRequestDAO.Message]?

    init(summary: String) {
        self.summary = summary
    }

    func summarize(_ messages: [ChatRequestDAO.Message]) async throws -> String {
        received = messages
        return summary
    }
}
