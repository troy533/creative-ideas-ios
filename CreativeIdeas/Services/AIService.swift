import Foundation

enum AIError: Error, LocalizedError {
    case missingKey
    case badResponse(String)
    case parseFailed
    case overloaded

    var errorDescription: String? {
        switch self {
        case .missingKey: return "Enter your Gemini API key in Settings."
        case .badResponse(let message): return "The AI service returned an error: \(message)"
        case .parseFailed: return "Could not read the ideas."
        case .overloaded: return "The AI service is busy right now. Please try again in a moment."
        }
    }
}

final class AIService {
    private let session = URLSession.shared

    private let models = ["gemini-3.8-flash", "gemini-3.6-flash", "gemini-3.5-flash-lite"]

    func generateIdeas(for input: String, inventory: [String] = [], apiKey: String, model: String = "gemini-3.8-flash") async throws -> [Idea] {
        guard !apiKey.trimmingCharacters(in: .whitespaces).isEmpty else { throw AIError.missingKey }

        let inventoryText = inventory.isEmpty ? "No inventory items." : inventory.joined(separator: ", ")
        let fullInput = input + "\nInventory items: " + inventoryText

        var lastError: Error = AIError.overloaded
        var tryModels = [model] + models.filter { $0 != model }
        for currentModel in tryModels {
            for attempt in 0..<2 {
                do {
                    return try await call(model: currentModel, input: fullInput, apiKey: apiKey)
                } catch let error as AIError {
                    lastError = error
                    switch error {
                    case .badResponse(let message):
                        let lower = message.lowercased()
                        let retryable = lower.contains("high demand") || lower.contains("overloaded") || lower.contains("unavailable") || lower.contains("503") || lower.contains("429")
                        let modelMissing = lower.contains("not found") || lower.contains("no longer available") || lower.contains("404")
                        if !retryable && !modelMissing {
                            throw error
                        }
                        if retryable && attempt < 1 {
                            let delay = UInt64(pow(2.0, Double(attempt))) * 1_000_000_000
                            try? await Task.sleep(nanoseconds: delay)
                            continue
                        }
                    case .overloaded:
                        if attempt < 1 {
                            let delay = UInt64(pow(2.0, Double(attempt))) * 1_000_000_000
                            try? await Task.sleep(nanoseconds: delay)
                            continue
                        }
                    default:
                        throw error
                    }
                    break
                } catch {
                    lastError = error
                    if attempt < 1 {
                        let delay = UInt64(pow(2.0, Double(attempt))) * 1_000_000_000
                        try? await Task.sleep(nanoseconds: delay)
                        continue
                    }
                    break
                }
            }
        }
        throw lastError
    }

    private func call(model: String, input: String, apiKey: String) async throws -> [Idea] {
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 20

        let systemText = "You are a creative maker assistant. The user describes something they saw and lists items they have in inventory. Return ONLY valid JSON: {\"ideas\": [{\"title\": \"...\", \"detail\": \"...\", \"usefulness\": \"...\"}]}. Give 5 creative ideas for how to build it or what to use it for, using the inventory items when possible. For each idea, say what it is useful for."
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
              let ideasArray = parsed["ideas"] as? [[String: Any]] else {
            throw AIError.parseFailed
        }
        return ideasArray.map { item in
            Idea(
                title: item["title"] as? String ?? "",
                detail: item["detail"] as? String ?? "",
                usefulness: item["usefulness"] as? String ?? ""
            )
        }
    }
}
