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
    @State private var showInventory = false
    @State private var inventory: [String] = []
    @State private var currentTask: Task<Void, Never>?
    @AppStorage("gemini_api_key") private var apiKey: String = ""
    @AppStorage("gemini_model") private var selectedModel: String = "gemini-3.8-flash"

    private let ai = AIService()

    var body: some View {
        ZStack {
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
                            currentTask = Task { await generate() }
                        } label: {
                            if isLoading {
                                ProgressView()
                            } else {
                                Text("Get creative ideas")
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(isLoading || (inputText.isEmpty && photoData == nil))

                        if isLoading {
                            Button("Cancel") {
                                currentTask?.cancel()
                                currentTask = nil
                                isLoading = false
                            }
                            .buttonStyle(.bordered)
                        }

                        if let errorMessage {
                            Text(errorMessage).foregroundColor(.red).font(.caption)
                        }

                        ForEach(ideas) { idea in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(idea.title).font(.headline)
                                Text(idea.detail).font(.body)
                                if !idea.usefulness.isEmpty {
                                    Text("Useful for: \(idea.usefulness)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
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
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            withAnimation { showInventory = true }
                        } label: {
                            Image(systemName: "shippingbox")
                        }
                    }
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

            if showInventory {
                Color.black.opacity(0.35)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation { showInventory = false }
                    }

                HStack(spacing: 0) {
                    Spacer()
                    NavigationStack {
                        InventoryView(items: $inventory)
                            .toolbar {
                                ToolbarItem(placement: .topBarTrailing) {
                                    Button("Done") {
                                        withAnimation { showInventory = false }
                                    }
                                }
                            }
                    }
                    .frame(width: 320)
                    .background(Color(.systemBackground))
                    .ignoresSafeArea(edges: .vertical)
                }
                .transition(.move(edge: .trailing))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: showInventory)
        .onAppear { loadInventory() }
        .onChange(of: inventory) { _ in saveInventory() }
    }

    private func loadInventory() {
        if let data = UserDefaults.standard.data(forKey: "inventory_items"),
           let decoded = try? JSONDecoder().decode([String].self, from: data) {
            inventory = decoded
        }
    }

    private func saveInventory() {
        if let data = try? JSONEncoder().encode(inventory) {
            UserDefaults.standard.set(data, forKey: "inventory_items")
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
            let result = try await ai.generateIdeas(for: prompt, inventory: inventory, apiKey: apiKey, model: selectedModel)
            if Task.isCancelled { return }
            ideas = result
        } catch {
            if Task.isCancelled { return }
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
