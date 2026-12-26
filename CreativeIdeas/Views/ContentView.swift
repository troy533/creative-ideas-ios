import SwiftUI
import PhotosUI
import UIKit

struct ContentView: View {
    @State private var inputText: String = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var ideas: [Idea] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showSettings = false
    @AppStorage("gemini_api_key") private var apiKey: String = ""
    @AppStorage("gemini_model") private var selectedModel: String = "gemini-3.8-flash"

    private let ai = AIService()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label("Take / pick a photo", systemImage: "photo")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .onChange(of: selectedPhoto) { newValue in
                        Task {
                            if let data = try? await newValue?.loadTransferable(type: Data.self) {
                                photoData = data
                            }
                        }
                    }

                    if let photoData, let uiImage = UIImage(data: photoData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    TextField("Or describe what you saw...", text: $inputText, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(3...6)

                    Button {
                        Task { await generate() }
                    } label: {
                        if isLoading {
                            ProgressView()
                        } else {
                            Text("Get creative ideas")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isLoading || (inputText.isEmpty && photoData == nil))

                    if let errorMessage {
                        Text(errorMessage).foregroundColor(.red).font(.caption)
                    }

                    ForEach(ideas) { idea in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(idea.title).font(.headline)
                            Text(idea.detail).font(.body)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding()
            }
            .navigationTitle("Creative Ideas")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView(apiKey: $apiKey, selectedModel: $selectedModel)
            }
        }
    }

    private func generate() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        var prompt = inputText
        if photoData != nil {
            prompt += "\n(The user also attached a photo of the item.)"
        }
        if prompt.trimmingCharacters(in: .whitespaces).isEmpty {
            prompt = "An item the user photographed."
        }
        do {
            ideas = try await ai.generateIdeas(for: prompt, apiKey: apiKey, model: selectedModel)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

struct SettingsView: View {
    @Binding var apiKey: String
    @Binding var selectedModel: String
    @Environment(\.dismiss) private var dismiss

    private let modelOptions = ["gemini-3.8-flash", "gemini-3.6-flash", "gemini-3.5-flash", "gemini-3.5-flash-lite", "gemini-flash-latest"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Gemini API Key") {
                    SecureField("AIza...", text: $apiKey)
                        .textContentType(.password)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                }
                Section("Model") {
                    Picker("Model", selection: $selectedModel) {
                        ForEach(modelOptions, id: \.self) { model in
                            Text(model).tag(model)
                        }
                    }
                }
                Section {
                    Text("Your key is stored only on this device.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Link("Get a Gemini API key", destination: URL(string: "https://aistudio.google.com/apikey")!)
                        .font(.caption)
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
