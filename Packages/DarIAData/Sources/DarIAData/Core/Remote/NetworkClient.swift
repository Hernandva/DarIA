import Alamofire
import Foundation

/// HTTP verbs available to repositories. Keeps Alamofire types out of repository code.
enum RequestMethod: Sendable {
    case get
    case post
    case put
    case patch
    case delete

    var alamofireMethod: HTTPMethod {
        switch self {
        case .get: .get
        case .post: .post
        case .put: .put
        case .patch: .patch
        case .delete: .delete
        }
    }
}

/// Status code and body of an HTTP response, for services that read the body of error responses too.
struct HTTPResponse: Sendable {
    let statusCode: Int
    let data: Data
}

/// Sends a request and returns the raw response, whatever its status. Lets tests replace the network.
protocol HTTPTransport: Sendable {
    /// Throws only when no response arrived (no connection, timeout, cancellation).
    func send<Body: Encodable & Sendable>(
        _ url: URL,
        method: RequestMethod,
        body: Body,
        headers: [String: String]
    ) async throws -> HTTPResponse
}

/// The only type in the project that talks to Alamofire.
/// Repositories receive it in their initialiser so tests can inject a session with stubbed responses.
public final class NetworkClient: @unchecked Sendable {
    // `Session` is thread safe; the client holds no mutable state.
    public static let shared = NetworkClient()

    private let session: Session

    public init(session: Session = .default) {
        self.session = session
    }

    /// Sends `body` (query string for GET, JSON otherwise) and decodes the response DAO.
    func request<Body: Encodable & Sendable, Response: Decodable & Sendable>(
        _ url: URL,
        method: RequestMethod,
        body: Body?,
        headers: [String: String] = [:]
    ) async throws -> Response {
        let encoder: any ParameterEncoder = method == .get
            ? URLEncodedFormParameterEncoder.default
            : JSONParameterEncoder.default
        return try await session
            .request(
                url,
                method: method.alamofireMethod,
                parameters: body,
                encoder: encoder,
                headers: HTTPHeaders(headers)
            )
            .validate()
            .serializingDecodable(Response.self)
            .value
    }
}

extension NetworkClient: HTTPTransport {
    func send<Body: Encodable & Sendable>(
        _ url: URL,
        method: RequestMethod,
        body: Body,
        headers: [String: String]
    ) async throws -> HTTPResponse {
        let response = await session
            .request(
                url,
                method: method.alamofireMethod,
                parameters: body,
                encoder: JSONParameterEncoder.default,
                headers: HTTPHeaders(headers)
            )
            .serializingData(emptyResponseCodes: Set(200..<600))
            .response
        guard let httpResponse = response.response else {
            if Task.isCancelled { throw CancellationError() }
            throw response.error ?? URLError(.badServerResponse)
        }
        return HTTPResponse(statusCode: httpResponse.statusCode, data: response.data ?? Data())
    }
}
