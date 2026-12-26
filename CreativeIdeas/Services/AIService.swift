import Foundation

enum AIError: Error, LocalizedError {
    case missingKey
    case badResponse(String)
    case parseFailed

    var errorDescription: String? {
        switch self {
        case .missingKey: return "Enter your Gemini API key in Settings."
        case .badResponse(let message): return "The AI service returned an error: \(message)"
        case .parseFailed: return "Could not read the ideas."
        }
    }
}

final class AIService {
    private let session = URLSession.shared

    func generateIdeas(for input: String, apiKey: String) async throws -> [Idea] {
        guard !apiKey.trimmingCharacters(in: .whitespaces).isEmpty else { throw AIError.missingKey }
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let systemText = "You are a creative maker assistant. The user describes something they saw. Return ONLY valid JSON: {\"ideas\": [{\"title\": \"...\", \"detail\": \"...\"}]}. Give 5 creative ideas for how to build it or what to use it for."
        let body: [String: Any] = [
            "systemInstruction": ["parts": [["text": systemText]]],
            "contents": [["parts": [["text": input]]]],
            "generationConfig": ["responseMimeType": "application/json"]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let error = json["error"] as? [String: Any],
               let message = error["message"] as? String {
                throw AIError.badResponse(message)
            }
            throw AIError.badResponse("HTTP \((response as? HTTPURLResponse)?.statusCode ?? 0)")
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let first = candidates.first,
              let content = first["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let text = parts.first?["text"] as? String,
              let textData = text.data(using: .utf8),
              let parsed = try JSONSerialization.jsonObject(with: textData) as? [String: Any],
              let ideasArray = parsed["ideas"] as? [[String: String]] else {
            throw AIError.parseFailed
        }
        return ideasArray.map { Idea(title: $0["title"] ?? "", detail: $0["detail"] ?? "") }
    }
}
