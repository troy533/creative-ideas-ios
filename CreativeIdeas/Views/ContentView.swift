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
            LinearGradient(
                colors: [Color(.systemBackground), Color.indigo.opacity(0.07)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            NavigationStack {
                ScrollView {
                    VStack(spacing: 20) {
                        VStack(spacing: 6) {
                            Text("Creative Ideas")
                                .font(.system(size: 34, weight: .bold, design: .rounded))
                            Text("Turn a photo or a thought into 5 buildable ideas")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 4)

                        VStack(spacing: 14) {
                            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                ZStack {
                                    if let photoData, let uiImage = UIImage(data: photoData) {
                                        Image(uiImage: uiImage)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(height: 190)
                                            .clipped()
                                            .overlay(alignment: .topTrailing) {
                                                Button {
                                                    selectedPhoto = nil
                                                    photoData = nil
                                                } label: {
                                                    Image(systemName: "xmark.circle.fill")
                                                        .font(.title2)
                                                        .foregroundStyle(.white)
                                                        .shadow(color: .black.opacity(0.3), radius: 2)
                                                }
                                                .padding(8)
                                            }
                                    } else {
                                        VStack(spacing: 10) {
                                            Image(systemName: "photo.on.rectangle.angled")
                                                .font(.system(size: 40))
                                                .foregroundStyle(.indigo)
                                            Text("Tap to add a photo")
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                        }
                                        .frame(height: 150)
                                        .frame(maxWidth: .infinity)
                                    }
                                }
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .onChange(of: selectedPhoto) { newValue in
                                Task {
                                    if let data = try? await newValue?.loadTransferable(type: Data.self) {
                                        photoData = data
                                    }
                                }
                            }

                            TextField("Or describe what you saw...", text: $inputText, axis: .vertical)
                                .lineLimit(3...6)
                                .padding(12)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                            Button {
                                currentTask = Task { await generate() }
                            } label: {
                                HStack(spacing: 8) {
                                    if isLoading {
                                        ProgressView().tint(.white)
                                    } else {
                                        Image(systemName: "sparkles")
                                    }
                                    Text(isLoading ? "Generating..." : "Get creative ideas")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.indigo)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .disabled(isLoading || (inputText.isEmpty && photoData == nil))

                            if isLoading {
                                Button {
                                    currentTask?.cancel()
                                    currentTask = nil
                                    isLoading = false
                                } label: {
                                    Label("Cancel", systemImage: "xmark")
                                }
                                .buttonStyle(.bordered)
                                .tint(.secondary)
                            }
                        }
                        .padding(16)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .shadow(color: .black.opacity(0.06), radius: 12, y: 4)

                        if let errorMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                Text(errorMessage)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.orange.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        if ideas.isEmpty && !isLoading {
                            VStack(spacing: 10) {
                                Image(systemName: "lightbulb")
                                    .font(.system(size: 44))
                                    .foregroundStyle(.indigo.opacity(0.45))
                                Text("Your ideas will appear here")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 24)
                        }

                        ForEach(ideas) { idea in
                            IdeaCard(idea: idea)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                    .animation(.spring(response: 0.4, dampingFraction: 0.85), value: ideas)
                }
                .navigationTitle("")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { showInventory = true }
                        } label: {
                            Image(systemName: "shippingbox.fill")
                                .foregroundStyle(.indigo)
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showSettings = true } label: {
                            Image(systemName: "gearshape.fill")
                                .foregroundStyle(.indigo)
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
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { showInventory = false }
                    }

                HStack(spacing: 0) {
                    Spacer()
                    NavigationStack {
                        InventoryView(items: $inventory)
                            .toolbar {
                                ToolbarItem(placement: .topBarTrailing) {
                                    Button("Done") {
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { showInventory = false }
                                    }
                                }
                            }
                    }
                    .frame(width: 320)
                    .background(Color(.systemBackground))
                    .ignoresSafeArea(edges: .vertical)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: .black.opacity(0.2), radius: 20, x: -4)
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: showInventory)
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

struct IdeaCard: View {
    let idea: Idea

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(idea.title)
                .font(.headline)
                .foregroundStyle(.primary)
            Text(idea.detail)
                .font(.body)
                .foregroundStyle(.secondary)
            if !idea.usefulness.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                    Text("Useful for: \(idea.usefulness)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 2)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.04), radius: 8, y: 2)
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
                        .foregroundStyle(.secondary)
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
