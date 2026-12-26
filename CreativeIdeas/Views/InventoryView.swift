import SwiftUI

struct InventoryView: View {
    @Binding var items: [String]
    @State private var newItem: String = ""

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                TextField("Add item", text: $newItem)
                    .padding(10)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                Button {
                    let trimmed = newItem.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        items.append(trimmed)
                    }
                    newItem = ""
                } label: {
                    Image(systemName: "plus")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(Color.indigo)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(newItem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal)

            if items.isEmpty {
                Spacer()
                VStack(spacing: 10) {
                    Image(systemName: "shippingbox")
                        .font(.system(size: 40))
                        .foregroundStyle(.indigo.opacity(0.45))
                    Text("No items yet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            } else {
                List {
                    ForEach(items, id: \.self) { item in
                        HStack(spacing: 10) {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 6))
                                .foregroundStyle(.indigo)
                            Text(item)
                        }
                        .padding(.vertical, 2)
                    }
                    .onDelete { offsets in
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            items.remove(atOffsets: offsets)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .padding(.top, 8)
        .navigationTitle("מלאי")
    }
}
