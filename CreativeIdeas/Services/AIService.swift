import Foundation

enum AIError: Error, LocalizedError {
    case missingKey
    case badResponse
    case parseFailed

    var errorDescription: String? {
        switch self {
        case .missingKey: return "Enter your OpenAI API key in Settings."
        case .badResponse: return "The AI service returned an error."
        case .parseFailed: return "Could not read the ideas."
        }
    }
}

final class AIService {
    private let session = URLSession.shared

    func generateIdeas(for input: String, apiKey: String) async throws -> [Idea] {
        guard !apiKey.trimmingCharacters(in: .whitespaces).isEmpty else { throw AIError.missingKey }
        let url = URL(string: "https://api.openai.com/v1/chat/completions")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "model": "gpt-4o-mini",
            "messages": [
                ["role": "system", "content": "You are a creative maker assistant. The user describes something they saw. Return ONLY valid JSON: {\"ideas\": [{\"title\": \"...\", \"detail\": \"...\"}]}. Give 5 creative ideas for how to build it or what to use it for."],
                ["role": "user", "content": input]
            ],
            "response_format": ["type": "json_object"]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw AIError.badResponse
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any],
              let content = message["content"] as? String,
              let contentData = content.data(using: .utf8),
              let parsed = try JSONSerialization.jsonObject(with: contentData) as? [String: Any],
              let ideasArray = parsed["ideas"] as? [[String: String]] else {
            throw AIError.parseFailed
        }
        return ideasArray.map { Idea(title: $0["title"] ?? "", detail: $0["detail"] ?? "") }
    }
}
