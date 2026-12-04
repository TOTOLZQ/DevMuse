import SwiftUI
import UIKit

struct SnippetEditorRoute: Identifiable {
    let id = UUID()
    let snippet: Snippet
    let isNew: Bool
}

struct SnippetListView: View {
    @EnvironmentObject private var store: MuseStore
    @State private var query = ""
    @State private var activeLanguage: String?
    @State private var editorRoute: SnippetEditorRoute?
    @State private var appeared = false

    private var languages: [String] {
        Array(Set(store.snippets.map { $0.language })).sorted()
    }

    private var filtered: [Snippet] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.snippets.filter { snippet in
            let matchesLanguage = activeLanguage == nil || snippet.language == activeLanguage
            guard matchesLanguage else { return false }
            guard !trimmed.isEmpty else { return true }
            return snippet.title.localizedCaseInsensitiveContains(trimmed)
                || snippet.code.localizedCaseInsensitiveContains(trimmed)
                || snippet.language.localizedCaseInsensitiveContains(trimmed)
                || snippet.tags.joined(separator: " ").localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                header

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Button {
                            UISelectionFeedbackGenerator().selectionChanged()
                            withAnimation(MuseSpring.snappy) { activeLanguage = nil }
                        } label: {
                            MuseChip(text: "全部", selected: activeLanguage == nil)
                        }
                        .buttonStyle(PressableButtonStyle())

                        ForEach(languages, id: \.self) { language in
                            Button {
                                UISelectionFeedbackGenerator().selectionChanged()
                                withAnimation(MuseSpring.snappy) { activeLanguage = language }
                            } label: {
                                MuseChip(text: language, selected: activeLanguage == language)
                            }
                            .buttonStyle(PressableButtonStyle())
                        }
                    }
                    .padding(.vertical, 2)
                }
                .museReveal(index: 1, appeared: appeared)

                if filtered.isEmpty {
                    emptyState
                        .museReveal(index: 2, appeared: appeared)
                } else {
                    ForEach(filtered) { snippet in
                        let index = filtered.firstIndex(where: { $0.id == snippet.id }) ?? 0
                        NavigationLink {
                            SnippetDetailView(snippetID: snippet.id)
                        } label: {
                            SnippetRow(snippet: snippet)
                        }
                        .buttonStyle(PressableButtonStyle(scale: 0.975))
                        .museReveal(index: index + 1, appeared: appeared)
                        .contextMenu {
                            Button {
                                editorRoute = SnippetEditorRoute(snippet: snippet, isNew: false)
                            } label: {
                                Label("编辑", systemImage: "pencil")
                            }
                            Button {
                                UIPasteboard.general.string = snippet.code
                            } label: {
                                Label("复制代码", systemImage: "doc.on.doc")
                            }
                            Button(role: .destructive) {
                                store.deleteSnippet(snippet.id)
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background(MuseAuroraBackground())
        .scrollDismissesKeyboard(.interactively)
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            withAnimation(MuseSpring.hero) { appeared = true }
        }
        .sheet(item: $editorRoute) { route in
            SnippetEditorSheet(
                snippet: route.snippet,
                isNew: route.isNew,
                onSave: { snippet in
                    if route.isNew {
                        store.addSnippet(snippet)
                    } else {
                        store.updateSnippet(snippet)
                    }
                },
                onDelete: {
                    if !route.isNew {
                        store.deleteSnippet(route.snippet.id)
                    }
                }
            )
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("代码库")
                    .font(MuseFont.mono(10, .semibold))
                    .tracking(2.4)
                    .foregroundColor(MuseTheme.inkFaint)
                Spacer()
                Button {
                    editorRoute = SnippetEditorRoute(
                        snippet: Snippet(title: "", language: "Swift", code: "", tags: []),
                        isNew: true
                    )
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(MuseTheme.paper)
                        .frame(width: 34, height: 34)
                        .background(Circle().fill(MuseTheme.ink))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("新建片段")
            }

            Text("代码库")
                .font(MuseFont.serif(30, .semibold))
                .foregroundColor(MuseTheme.ink)

            Text("反复要用的代码，一触即达。")
                .font(MuseFont.sans(13))
                .foregroundColor(MuseTheme.inkSoft)

            MuseSearchField(text: $query, placeholder: "搜索标题、代码或标签")
                .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .museReveal(index: 0, appeared: appeared)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(query.isEmpty ? "还没有保存内容" : "没有匹配结果")
                .font(MuseFont.serif(20, .semibold))
                .foregroundColor(MuseTheme.ink)
            Text(query.isEmpty ? "把你反复敲的命令存下来。" : "换个关键词或清除筛选。")
                .font(MuseFont.sans(13))
                .foregroundColor(MuseTheme.inkSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .museCard(padding: 18)
    }
}

struct SnippetRow: View {
    let snippet: Snippet

    private var languageColor: Color {
        switch snippet.language.lowercased() {
        case "swift": return MuseTheme.rust
        case "shell", "bash", "sh": return MuseTheme.olive
        case "json": return MuseTheme.gold
        default: return MuseTheme.slate
        }
    }

    private var preview: String {
        snippet.code
            .split(separator: "\n", omittingEmptySubsequences: false)
            .prefix(3)
            .joined(separator: "\n")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(languageColor)
                        .frame(width: 5, height: 5)
                    Text(snippet.language.uppercased())
                        .font(MuseFont.mono(9, .semibold))
                        .tracking(1.2)
                }
                .foregroundColor(languageColor)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    Capsule().fill(languageColor.opacity(0.12))
                )
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(MuseTheme.inkFaint)
            }

            Text(snippet.title.isEmpty ? "未命名片段" : snippet.title)
                .font(MuseFont.serif(19, .semibold))
                .foregroundColor(MuseTheme.ink)
                .multilineTextAlignment(.leading)
                .lineLimit(2)

            if !snippet.code.isEmpty {
                Text(preview)
                    .font(MuseFont.mono(11))
                    .foregroundColor(MuseTheme.inkSoft)
                    .multilineTextAlignment(.leading)
                    .lineLimit(3)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(MuseTheme.paperDeep.opacity(0.55))
                    )
            }

            if !snippet.tags.isEmpty {
                HStack(spacing: 6) {
                    ForEach(snippet.tags, id: \.self) { tag in
                        Text("#\(tag)")
                            .font(MuseFont.mono(9))
                            .foregroundColor(MuseTheme.inkFaint)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .museCard(padding: 16)
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 2)
                .fill(languageColor)
                .frame(width: 3)
                .padding(.vertical, 18)
                .opacity(0.75)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(snippet.title)，\(snippet.language) 片段")
    }
}
