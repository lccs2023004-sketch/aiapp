import Foundation

enum ApiClientError: LocalizedError {
    case invalidURL
    case httpError(statusCode: Int, body: String)
    case emptyReply

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid API_BASE_URL configuration."
        case let .httpError(statusCode, body):
            return "小精明 request failed (\(statusCode)): \(body)"
        case .emptyReply:
            return "小精明暫時未有回覆。"
        }
    }
}

struct ApiClient {
    let baseURL: URL

    static let systemPrompt =
        "你係「小精明」，一個醒目、簡潔、友善嘅手機 AI 助手。"

    init(baseURL: URL? = nil) throws {
        if let baseURL {
            self.baseURL = baseURL
            return
        }
        let raw = ProcessInfo.processInfo.environment["AL_API_URL"] ?? "http://localhost:8787"
        guard let url = URL(string: raw) else {
            throw ApiClientError.invalidURL
        }
        self.baseURL = url
    }

    func send(messages: [ChatMessage]) async throws -> String {
        let endpoint = baseURL.appending(path: "api/chat")
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let payload = ChatRequestPayload(
            systemPrompt: Self.systemPrompt,
            messages: messages.map { .init(role: $0.role, text: $0.text) }
        )
        request.httpBody = try JSONEncoder().encode(payload)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ApiClientError.emptyReply
        }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw ApiClientError.httpError(statusCode: http.statusCode, body: body)
        }

        let decoded = try JSONDecoder().decode(ChatResponsePayload.self, from: data)
        guard let reply = decoded.reply, !reply.isEmpty else {
            throw ApiClientError.emptyReply
        }
        return reply
    }
}
