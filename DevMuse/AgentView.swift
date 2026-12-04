import SwiftUI
import UIKit

struct AgentView: View {
    @EnvironmentObject private var store: MuseStore
    @State private var input = ""
    @State private var isThinking = false
    @State private var task: Task<Void, Never>?
    @State private var appeared = false
    @State private var pulse = false
    @FocusState private var focused: Bool

    private let quickPrompts: [(String, String)] = [
        ("帮我审查这段代码", "chevron.left.forwardslash.chevron.right"),
        ("重构这段代码", "wand.and.stars"),
        ("规划测试用例", "checklist"),
        ("写一条提交信息", "arrow.up.doc"),
        ("列出发版检查清单", "shippingbox")
    ]

    var body: some View {
        VStack(spacing: 0) {
            topBar

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(store.messages) { message in
                            bubble(message)
                                .id(message.id)
                                .transition(
                                    .asymmetric(
                                        insertion: .scale(scale: 0.94, anchor: message.role == .user ? .trailing : .leading)
                                            .combined(with: .move(edge: message.role == .user ? .trailing : .leading))
                                            .combined(with: .opacity),
                                        removal: .scale(scale: 0.9).combined(with: .opacity)
                                    )
                                )
                        }

                        if isThinking {
                            thinkingBubble
                                .id("thinking")
                                .transition(.move(edge: .leading).combined(with: .opacity))
                        }

                        Color.clear
                            .frame(height: 1)
                            .id("bottom")
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 8)
                }
                .onChange(of: store.messages.count) { _ in scrollToBottom(proxy) }
                .onChange(of: isThinking) { _ in scrollToBottom(proxy) }
                .scrollDismissesKeyboard(.interactively)
            }

            if store.messages.count <= 1 {
                quickRow
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            inputBar
        }
        .background(MuseAuroraBackground())
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            withAnimation(MuseSpring.hero) { appeared = true }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .onDisappear { task?.cancel() }
    }

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("助手")
                    .font(MuseFont.mono(10, .semibold))
                    .tracking(2.4)
                    .foregroundColor(MuseTheme.inkFaint)
                HStack(spacing: 4) {
                    Circle()
                        .fill(MuseTheme.olive)
                        .frame(width: 5, height: 5)
                        .scaleEffect(pulse ? 1.25 : 0.85)
                        .opacity(pulse ? 1 : 0.55)
                    Text("本地在线")
                        .font(MuseFont.mono(8.5, .medium))
                        .tracking(0.8)
                        .foregroundColor(MuseTheme.olive)
                }
                Spacer()
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(MuseSpring.bouncy) {
                        store.clearConversation()
                    }
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(MuseTheme.inkSoft)
                }
                .pressable()
                .accessibilityLabel("清空对话")
            }
            HStack(alignment: .firstTextBaseline) {
                Text("开发助手")
                    .font(MuseFont.serif(27, .semibold))
                    .foregroundColor(MuseTheme.ink)
                Spacer()
                Text("MUSE / 01")
                    .font(MuseFont.mono(8.5, .semibold))
                    .tracking(1.6)
                    .foregroundColor(MuseTheme.inkFaint)
            }
            MuseHairline()
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : -10)
    }

    private var thinkingBubble: some View {
        HStack {
            assistantAvatar
            VStack(alignment: .leading, spacing: 6) {
                Text("思考中")
                    .font(MuseFont.mono(9, .semibold))
                    .tracking(1.2)
                    .foregroundColor(MuseTheme.inkFaint)
                TypingIndicator()
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(MuseTheme.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(MuseTheme.hairline, lineWidth: 1)
            )
            Spacer(minLength: 60)
        }
        .padding(.trailing, 40)
    }

    private var quickRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(quickPrompts.indices, id: \.self) { index in
                    let prompt = quickPrompts[index]
                    Button {
                        send(prompt.0)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: prompt.1)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(MuseTheme.rust)
                            Text(prompt.0)
                                .font(MuseFont.sans(13, .medium))
                                .foregroundColor(MuseTheme.inkSoft)
                        }
                        .padding(.horizontal, 13)
                        .padding(.vertical, 9)
                        .background(
                            Capsule()
                                .fill(MuseTheme.surface)
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(MuseTheme.hairline, lineWidth: 1)
                        )
                    }
                    .pressable()
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)
                    .animation(MuseSpring.hero.delay(0.12 + Double(index) * 0.06), value: appeared)
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 8)
    }

    private var inputBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(focused ? MuseTheme.rust : MuseTheme.inkFaint)
                .scaleEffect(focused ? 1.15 : 1)
                .animation(MuseSpring.snappy, value: focused)

            TextField("问问你的代码", text: $input)
                .font(MuseFont.sans(15))
                .foregroundColor(MuseTheme.ink)
                .focused($focused)
                .textInputAutocapitalization(.never)
                .submitLabel(.send)
                .onSubmit { send(input) }

            if !input.isEmpty {
                Button {
                    input = ""
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(MuseTheme.inkFaint)
                }
                .buttonStyle(.plain)
                .transition(.scale.combined(with: .opacity))
                .accessibilityLabel("清空输入")
            }

            Button {
                send(input)
            } label: {
                ZStack {
                    Circle()
                        .fill(input.trimmingCharacters(in: .whitespaces).isEmpty
                              ? MuseTheme.hairline
                              : MuseTheme.rust)
                        .frame(width: 36, height: 36)
                        .shadow(
                            color: input.trimmingCharacters(in: .whitespaces).isEmpty
                                ? .clear
                                : MuseTheme.rust.opacity(0.35),
                            radius: 8, x: 0, y: 4
                        )
                    Image(systemName: isThinking ? "ellipsis" : "arrow.up")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(input.trimmingCharacters(in: .whitespaces).isEmpty
                            ? MuseTheme.inkFaint
                            : MuseTheme.paper)
                        .scaleEffect(isThinking ? 1.15 : 1)
                        .animation(
                            .easeInOut(duration: 0.55).repeatForever(autoreverses: true),
                            value: isThinking
                        )
                }
                .scaleEffect(focused && !input.isEmpty ? 1.04 : 1)
                .animation(MuseSpring.bouncy, value: input.isEmpty)
            }
            .pressable(scale: 0.88)
            .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty || isThinking)
            .accessibilityLabel("发送")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(MuseTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(focused ? MuseTheme.rust.opacity(0.55) : MuseTheme.hairline, lineWidth: focused ? 1.5 : 1)
        )
        .shadow(color: focused ? MuseTheme.rust.opacity(0.10) : .clear, radius: 14, x: 0, y: 4)
        .animation(MuseSpring.snappy, value: focused)
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }

    private var assistantAvatar: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [MuseTheme.rust.opacity(0.20), MuseTheme.gold.opacity(0.14)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 28, height: 28)
                .overlay(
                    Circle().strokeBorder(MuseTheme.rust.opacity(0.22), lineWidth: 1)
                )
            Image(systemName: "sparkles")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(MuseTheme.rust)
                .scaleEffect(pulse ? 1.14 : 0.94)
        }
    }

    private func bubble(_ message: AgentMessage) -> some View {
        HStack {
            if message.role == .assistant {
                assistantAvatar
                VStack(alignment: .leading, spacing: 6) {
                    assistantContent(message)
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(MuseTheme.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(MuseTheme.hairline, lineWidth: 1)
                )
                .shadow(color: MuseTheme.shadow, radius: 8, x: 0, y: 3)
                .contextMenu {
                    Button {
                        UIPasteboard.general.string = message.content
                    } label: {
                        Label("复制", systemImage: "doc.on.doc")
                    }
                }
                Spacer(minLength: 40)
            } else {
                Spacer(minLength: 40)
                Text(message.content)
                    .font(MuseFont.sans(15))
                    .foregroundColor(MuseTheme.paper)
                    .padding(14)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [MuseTheme.rust, MuseTheme.rust.opacity(0.86)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    )
                    .shadow(color: MuseTheme.rust.opacity(0.22), radius: 8, x: 0, y: 4)
                    .contextMenu {
                        Button {
                            UIPasteboard.general.string = message.content
                        } label: {
                            Label("复制", systemImage: "doc.on.doc")
                        }
                    }
            }
        }
    }

    @ViewBuilder
    private func assistantContent(_ message: AgentMessage) -> some View {
        let shouldStream = shouldStreamMessage(message)
        if shouldStream {
            StreamingText(full: message.content)
                .font(MuseFont.sans(15))
                .foregroundColor(MuseTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
            cursor
        } else {
            Text(message.content)
                .font(MuseFont.sans(15))
                .foregroundColor(MuseTheme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func shouldStreamMessage(_ message: AgentMessage) -> Bool {
        guard message.role == .assistant,
              let last = store.messages.last,
              last.id == message.id else { return false }
        return store.messages.count > 1
    }

    private var cursor: some View {
        Capsule()
            .fill(MuseTheme.rust)
            .frame(width: 7, height: 14)
            .opacity(0.8)
    }

    private func send(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isThinking else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        store.addUserMessage(trimmed)
        input = ""
        isThinking = true
        task?.cancel()
        task = Task {
            try? await Task.sleep(nanoseconds: 900_000_000)
            if Task.isCancelled { return }
            let reply = store.response(for: trimmed)
            await MainActor.run {
                store.appendAssistantMessage(reply)
                isThinking = false
            }
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(MuseSpring.soft) {
            proxy.scrollTo("bottom", anchor: .bottom)
        }
    }
}

struct AgentView_Previews: PreviewProvider {
    static var previews: some View {
        AgentView()
            .environmentObject(MuseStore())
    }
}
