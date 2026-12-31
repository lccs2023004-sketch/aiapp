import SwiftUI

struct ContentView: View {
    @State private var messages: [ChatMessage] = [
        ChatMessage(role: .assistant, text: "嗨，我係小精明。今日想整啲咩？")
    ]
    @State private var draft = ""
    @State private var isSending = false
    @FocusState private var inputFocused: Bool

    private let client = try? ApiClient()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 10) {
                            ForEach(messages) { message in
                                MessageBubble(message: message)
                                    .id(message.id)
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: messages.count) { _, _ in
                        if let lastID = messages.last?.id {
                            withAnimation {
                                proxy.scrollTo(lastID, anchor: .bottom)
                            }
                        }
                    }
                }

                Divider()
                composer
            }
            .navigationTitle("小精明")
            .background(Color(.systemBackground))
        }
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("同小精明傾偈...", text: $draft, axis: .vertical)
                .lineLimit(1...5)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 20))
                .focused($inputFocused)

            Button {
                Task { await sendDraft() }
            } label: {
                Group {
                    if isSending {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Send")
                            .fontWeight(.semibold)
                    }
                }
                .frame(minWidth: 56, minHeight: 40)
                .padding(.horizontal, 12)
            }
            .buttonStyle(.borderedProminent)
            .clipShape(Capsule())
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSending)
        }
        .padding(12)
        .background(Color(.systemBackground))
    }

    private func sendDraft() async {
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isSending else { return }

        let userMessage = ChatMessage(role: .user, text: trimmed)
        let history = messages + [userMessage]
        messages = history
        draft = ""
        isSending = true
        defer { isSending = false }

        do {
            guard let client else { throw ApiClientError.invalidURL }
            let reply = try await client.send(messages: history)
            messages.append(ChatMessage(role: .assistant, text: reply))
        } catch {
            messages.append(ChatMessage(role: .assistant, text: "Error: \(error.localizedDescription)"))
        }
    }
}

private struct MessageBubble: View {
    let message: ChatMessage

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 48) }

            Text(message.text)
                .font(.body)
                .foregroundStyle(message.role == .user ? .white : .primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    message.role == .user
                        ? Color.accentColor
                        : Color(.secondarySystemBackground),
                    in: RoundedRectangle(cornerRadius: 16)
                )

            if message.role == .assistant { Spacer(minLength: 48) }
        }
    }
}
