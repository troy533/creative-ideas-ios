import SwiftUI

struct InventoryView: View {
    @Binding var items: [String]
    @State private var newItem: String = ""

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                TextField("Add item", text: $newItem)
                    .textFieldStyle(.roundedBorder)
                Button("Add") {
                    let trimmed = newItem.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    items.append(trimmed)
                    newItem = ""
                }
                .buttonStyle(.borderedProminent)
                .disabled(newItem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal)

            if items.isEmpty {
                Spacer()
                Text("No items yet")
                    .foregroundColor(.secondary)
                Spacer()
            } else {
                List {
                    ForEach(items, id: \.self) { item in
                        Text(item)
                    }
                    .onDelete { offsets in
                        items.remove(atOffsets: offsets)
                    }
                }
            }
        }
        .navigationTitle("מלאי")
    }
}
