import Foundation
import NaturalLanguage

/// Finds the language the user writes in, on the device with NaturalLanguage, so every provider is told by name
/// which language to answer in. Models left to work it out tend to drift to English, above all after reading web
/// search results in English or a short message such as "ok".
enum ChatLanguage {
    /// English name of the language to answer `question` in, such as "Spanish":
    /// 1. the language of the question, when it is long enough to tell;
    /// 2. otherwise, the language of the latest messages of the user together;
    /// 3. otherwise, the first language of the device.
    static func replyLanguage(question: String, earlierUserTexts: [String]) -> String {
        let recent = ([question] + earlierUserTexts.reversed().prefix(contextLimit)).joined(separator: "\n")
        let code = detect(question) ?? detect(recent) ?? Locale.preferredLanguages.first
        return englishName(of: code)
    }

    /// English name of a language identifier such as "es-ES", which models understand best.
    static func englishName(of identifier: String?) -> String {
        guard let identifier, let code = Locale(identifier: identifier).language.languageCode?.identifier else {
            return "English"
        }
        return Locale(identifier: "en").localizedString(forLanguageCode: code) ?? "English"
    }
}

private extension ChatLanguage {
    /// Earlier messages of the user read when the question alone is too short.
    static let contextLimit = 4
    /// Shorter texts ("ok", "hi") are not enough to tell the language.
    static let minimumLength = 12
    static let minimumConfidence = 0.6

    /// Identifier of the dominant language of `text`, or `nil` when it cannot be told with confidence.
    static func detect(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= minimumLength else { return nil }
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(trimmed)
        guard let (language, confidence) = recognizer.languageHypotheses(withMaximum: 1).first,
              confidence >= minimumConfidence else { return nil }
        return language.rawValue
    }
}
