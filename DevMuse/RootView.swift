import SwiftUI
import UIKit

struct RootTab: Identifiable {
    let id: Int
    let title: String
    let symbol: String
}

struct RootView: View {
    @EnvironmentObject private var store: MuseStore
    @StateObject private var sandbox = SandboxShell()
    @State private var selection = 0
    @State private var visited: Set<Int> = [0]
    @Namespace private var tabSpace

    private let tabs: [RootTab] = [
        RootTab(id: 0, title: "助手", symbol: "sparkles"),
        RootTab(id: 1, title: "画布", symbol: "square.grid.2x2"),
        RootTab(id: 2, title: "沙盒", symbol: "terminal"),
        RootTab(id: 3, title: "代码库", symbol: "curlybraces"),
        RootTab(id: 4, title: "提示词", symbol: "text.quote"),
        RootTab(id: 5, title: "设置", symbol: "slider.horizontal.3")
    ]

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                if visited.contains(0) {
                    NavigationStack { AgentView() }
                        .opacity(selection == 0 ? 1 : 0)
                        .allowsHitTesting(selection == 0)
                        .environment(\.museTabActive, selection == 0)
                        .accessibilityHidden(selection != 0)
                }
                if visited.contains(1) {
                    NavigationStack { CanvasBoardView() }
                        .opacity(selection == 1 ? 1 : 0)
                        .allowsHitTesting(selection == 1)
                        .environment(\.museTabActive, selection == 1)
                        .accessibilityHidden(selection != 1)
                }
                if visited.contains(2) {
                    NavigationStack { SandboxView(shell: sandbox) }
                        .opacity(selection == 2 ? 1 : 0)
                        .allowsHitTesting(selection == 2)
                        .environment(\.museTabActive, selection == 2)
                        .accessibilityHidden(selection != 2)
                }
                if visited.contains(3) {
                    NavigationStack { SnippetListView() }
                        .opacity(selection == 3 ? 1 : 0)
                        .allowsHitTesting(selection == 3)
                        .environment(\.museTabActive, selection == 3)
                        .accessibilityHidden(selection != 3)
                }
                if visited.contains(4) {
                    NavigationStack { PromptLabView() }
                        .opacity(selection == 4 ? 1 : 0)
                        .allowsHitTesting(selection == 4)
                        .environment(\.museTabActive, selection == 4)
                        .accessibilityHidden(selection != 4)
                }
                if visited.contains(5) {
                    NavigationStack { SettingsView() }
                        .opacity(selection == 5 ? 1 : 0)
                        .allowsHitTesting(selection == 5)
                        .environment(\.museTabActive, selection == 5)
                        .accessibilityHidden(selection != 5)
                }
            }
            .animation(MuseSpring.snappy, value: selection)

            tabBar
        }
        .background(MuseTheme.paper.ignoresSafeArea())
    }

    private var tabBar: some View {
        HStack(spacing: 2) {
            ForEach(tabs) { tab in
                Button {
                    guard selection != tab.id else { return }
                    UISelectionFeedbackGenerator().selectionChanged()
                    withAnimation(MuseSpring.snappy) {
                        selection = tab.id
                        visited.insert(tab.id)
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 16, weight: selection == tab.id ? .semibold : .regular))
                            .scaleEffect(selection == tab.id ? 1.12 : 1)
                            .rotationEffect(.degrees(selection == tab.id ? -4 : 0))
                        Text(tab.title)
                            .font(MuseFont.mono(8.5, .medium))
                            .tracking(0.2)
                    }
                    .foregroundColor(selection == tab.id ? MuseTheme.rust : MuseTheme.inkFaint)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background {
                        if selection == tab.id {
                            Capsule()
                                .fill(MuseTheme.rust.opacity(0.11))
                                .matchedGeometryEffect(id: "active-tab", in: tabSpace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.title)
                .accessibilityAddTraits(selection == tab.id ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .background {
            MuseTheme.surface
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(MuseTheme.hairline)
                        .frame(height: 1)
                }
                .ignoresSafeArea(edges: .bottom)
        }
    }
}

struct RootView_Previews: PreviewProvider {
    static var previews: some View {
        RootView()
            .environmentObject(MuseStore())
    }
}
