import SwiftUI
import UIKit

struct CanvasParticle: Identifiable {
    let id = UUID()
    let x: CGFloat
    let y: CGFloat
    let dx: CGFloat
    let dy: CGFloat
    let color: Color
    let size: CGFloat
}

struct ParticleField: View {
    let particles: [CanvasParticle]
    @State private var progress: CGFloat = 0

    var body: some View {
        ZStack {
            ForEach(particles) { particle in
                Circle()
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size)
                    .opacity(Double(1 - progress))
                    .scaleEffect(1 - progress * 0.5)
                    .position(
                        x: particle.x + particle.dx * progress,
                        y: particle.y + particle.dy * progress + 130 * progress * progress
                    )
            }
        }
        .onChange(of: particles.count) { count in
            guard count > 0 else { return }
            progress = 0
            withAnimation(.easeOut(duration: 0.85)) {
                progress = 1
            }
        }
    }
}

struct CardEditorRoute: Identifiable {
    let id = UUID()
    let card: NoteCard
    let isNew: Bool
}

struct CanvasBoardView: View {
    @EnvironmentObject private var store: MuseStore
    @State private var zoom: CGFloat = 1
    @State private var anchorZoom: CGFloat = 1
    @State private var pan: CGSize = .zero
    @State private var anchorPan: CGSize = .zero
    @State private var draggingID: UUID?
    @State private var dragTranslation: CGSize = .zero
    @State private var editorRoute: CardEditorRoute?
    @State private var appeared = false
    @State private var particles: [CanvasParticle] = []

    private let cardWidth: CGFloat = 208

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                MuseAuroraBackground()

                DotGrid()
                    .opacity(0.7)

                Color.clear
                    .contentShape(Rectangle())
                    .gesture(panGesture)
                    .simultaneousGesture(zoomGesture(in: proxy.size))
                    .onTapGesture(count: 2) {
                        resetView()
                    }

                ForEach(store.cards) { card in
                    cardNode(card)
                }

                ParticleField(particles: particles)
                    .allowsHitTesting(false)

                if store.cards.isEmpty {
                    emptyState
                }
            }
            .clipped()
            .onAppear {
                withAnimation(MuseSpring.soft) { appeared = true }
            }
            .overlay(alignment: .bottomTrailing) {
                MusePrimaryButton(title: "新建笔记", symbol: "plus") {
                    addCard(in: proxy.size)
                }
                .padding(.trailing, 20)
                .padding(.bottom, 20)
            }
            .overlay(alignment: .bottomLeading) {
                zoomPill(in: proxy.size)
                    .padding(.leading, 20)
                    .padding(.bottom, 20)
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            topBar
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $editorRoute) { route in
            CardEditorSheet(
                card: route.card,
                isNew: route.isNew,
                onSave: { card in
                    if route.isNew {
                        store.addCard(card)
                    } else {
                        store.updateCard(card)
                    }
                },
                onDelete: {
                    if !route.isNew {
                        store.deleteCard(route.card.id)
                    }
                }
            )
        }
    }

    private var topBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text("画布")
                    .font(MuseFont.mono(10, .semibold))
                    .tracking(2.4)
                    .foregroundColor(MuseTheme.inkFaint)
                Spacer()
                Text("\(store.cards.count) 条笔记")
                    .font(MuseFont.mono(10, .medium))
                    .tracking(1.2)
                    .foregroundColor(MuseTheme.inkFaint)
            }
            Text("思考画布")
                .font(MuseFont.serif(27, .semibold))
                .foregroundColor(MuseTheme.ink)
            MuseHairline()
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MuseTheme.paper)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Text("空白画布")
                .font(MuseFont.serif(23, .semibold))
                .foregroundColor(MuseTheme.ink)
            Text("点新建笔记，放下第一个想法。")
                .font(MuseFont.sans(13))
                .foregroundColor(MuseTheme.inkSoft)
        }
        .padding(24)
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
    }

    private func zoomPill(in size: CGSize) -> some View {
        HStack(spacing: 10) {
            Button {
                changeZoom(by: 0.85, in: size)
            } label: {
                Image(systemName: "minus")
                    .font(.system(size: 11, weight: .semibold))
            }
            .accessibilityLabel("缩小")

            Text("\(Int(zoom * 100))%")
                .font(MuseFont.mono(10, .medium))
                .frame(width: 38)

            Button {
                changeZoom(by: 1.18, in: size)
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .semibold))
            }
            .accessibilityLabel("放大")

            Rectangle()
                .fill(MuseTheme.hairline)
                .frame(width: 1, height: 16)

            Button {
                resetView()
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 11, weight: .semibold))
            }
            .accessibilityLabel("重置视图")
        }
        .foregroundColor(MuseTheme.inkSoft)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(MuseTheme.hairline, lineWidth: 1)
        )
        .shadow(color: MuseTheme.shadow, radius: 12, x: 0, y: 5)
    }

    private func cardNode(_ card: NoteCard) -> some View {
        let isDragging = draggingID == card.id
        let index = store.cards.firstIndex(where: { $0.id == card.id }) ?? 0
        return NoteCardView(card: card, isDragging: isDragging, width: cardWidth)
            .scaleEffect(zoom * (isDragging ? 1.06 : 1))
            .position(
                x: CGFloat(card.x) * zoom + pan.width,
                y: CGFloat(card.y) * zoom + pan.height
            )
            .offset(
                x: isDragging ? dragTranslation.width : 0,
                y: isDragging ? dragTranslation.height : 0
            )
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 24)
            .blur(radius: appeared ? 0 : 6)
            .animation(
                MuseSpring.hero.delay(Double(index) * 0.055),
                value: appeared
            )
            .animation(MuseSpring.bouncy, value: isDragging)
            .gesture(cardGesture(card))
            .onTapGesture {
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                editorRoute = CardEditorRoute(card: card, isNew: false)
            }
            .contextMenu {
                Button {
                    editorRoute = CardEditorRoute(card: card, isNew: false)
                } label: {
                    Label("编辑", systemImage: "pencil")
                }
                Button(role: .destructive) {
                    burst(at: CGPoint(
                        x: CGFloat(card.x) * zoom + pan.width,
                        y: CGFloat(card.y) * zoom + pan.height
                    ), tint: card.kind.tint)
                    withAnimation(MuseSpring.snappy) {
                        store.deleteCard(card.id)
                    }
                } label: {
                    Label("删除", systemImage: "trash")
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(card.kind.label)：\(card.title)")
    }

    private var panGesture: some Gesture {
        DragGesture(minimumDistance: 5)
            .onChanged { value in
                pan = CGSize(
                    width: anchorPan.width + value.translation.width,
                    height: anchorPan.height + value.translation.height
                )
            }
            .onEnded { value in
                let predicted = value.predictedEndTranslation
                let target = CGSize(
                    width: anchorPan.width + predicted.width,
                    height: anchorPan.height + predicted.height
                )
                withAnimation(.spring(response: 0.55, dampingFraction: 0.86)) {
                    pan = target
                }
                anchorPan = target
            }
    }

    private func zoomGesture(in size: CGSize) -> some Gesture {
        MagnificationGesture()
            .onChanged { value in
                let next = min(max(anchorZoom * value, 0.4), 2.2)
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let ratio = next / anchorZoom
                pan = CGSize(
                    width: center.x - (center.x - anchorPan.width) * ratio,
                    height: center.y - (center.y - anchorPan.height) * ratio
                )
                zoom = next
            }
            .onEnded { _ in
                anchorZoom = zoom
                anchorPan = pan
            }
    }

    private func cardGesture(_ card: NoteCard) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                if draggingID != card.id {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                }
                draggingID = card.id
                dragTranslation = value.translation
            }
            .onEnded { value in
                store.moveCard(
                    card.id,
                    dx: Double(value.translation.width / zoom),
                    dy: Double(value.translation.height / zoom)
                )
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                withAnimation(MuseSpring.bouncy) {
                    draggingID = nil
                    dragTranslation = .zero
                }
            }
    }

    private func changeZoom(by factor: CGFloat, in size: CGSize) {
        let next = min(max(zoom * factor, 0.4), 2.2)
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let ratio = next / zoom
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(MuseSpring.soft) {
            pan = CGSize(
                width: center.x - (center.x - pan.width) * ratio,
                height: center.y - (center.y - pan.height) * ratio
            )
            zoom = next
        }
        anchorZoom = next
        anchorPan = pan
    }

    private func resetView() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(MuseSpring.bouncy) {
            zoom = 1
            pan = .zero
            anchorZoom = 1
            anchorPan = .zero
        }
    }

    private func burst(at point: CGPoint, tint: Color) {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        let colors: [Color] = [tint, MuseTheme.gold, MuseTheme.rust, MuseTheme.olive]
        var newParticles: [CanvasParticle] = []
        for index in 0..<16 {
            let angle = Double(index) / 16 * Double.pi * 2 + Double.random(in: -0.2...0.2)
            let speed = CGFloat.random(in: 40...110)
            newParticles.append(CanvasParticle(
                x: point.x,
                y: point.y,
                dx: cos(angle) * speed,
                dy: sin(angle) * speed - 30,
                color: colors[index % colors.count],
                size: CGFloat.random(in: 4...8)
            ))
        }
        particles.append(contentsOf: newParticles)
        let ids = Set(newParticles.map { $0.id })
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            particles.removeAll { ids.contains($0.id) }
        }
    }

    private func addCard(in size: CGSize) {
        let worldX = (size.width / 2 - pan.width) / zoom
        let worldY = (size.height / 2 - pan.height) / zoom
        let card = NoteCard(
            title: "",
            body: "",
            kind: .idea,
            x: Double(worldX),
            y: Double(worldY)
        )
        editorRoute = CardEditorRoute(card: card, isNew: true)
    }
}

struct NoteCardView: View {
    let card: NoteCard
    let isDragging: Bool
    let width: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: card.kind.symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .scaleEffect(isDragging ? 1.2 : 1)
                Text(card.kind.label)
                    .font(MuseFont.mono(9, .semibold))
                    .tracking(1.2)
                Spacer(minLength: 0)
                Circle()
                    .fill(card.kind.tint)
                    .frame(width: 6, height: 6)
                    .opacity(isDragging ? 1 : 0.45)
            }
            .foregroundColor(card.kind.tint)

            Text(card.title.isEmpty ? "未命名" : card.title)
                .font(MuseFont.serif(19, .semibold))
                .foregroundColor(MuseTheme.ink)
                .multilineTextAlignment(.leading)
                .lineLimit(3)

            if !card.body.isEmpty {
                Text(card.body)
                    .font(MuseFont.sans(12))
                    .foregroundColor(MuseTheme.inkSoft)
                    .multilineTextAlignment(.leading)
                    .lineLimit(6)
            }

            HStack(spacing: 5) {
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [card.kind.tint.opacity(0.7), card.kind.tint.opacity(0.05)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 28, height: 2)
                Text(card.createdAt.formatted(date: .abbreviated, time: .omitted))
                    .font(MuseFont.mono(9))
                    .foregroundColor(MuseTheme.inkFaint)
                Spacer(minLength: 0)
                Image(systemName: "hand.draw")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(MuseTheme.inkFaint.opacity(isDragging ? 0 : 0.7))
            }
        }
        .padding(16)
        .frame(width: width, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(MuseTheme.surface)
                .overlay {
                    LinearGradient(
                        colors: [card.kind.tint.opacity(isDragging ? 0.10 : 0.035), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    isDragging ? card.kind.tint.opacity(0.65) : MuseTheme.hairline,
                    lineWidth: isDragging ? 1.5 : 1
                )
        )
        .shadow(
            color: isDragging ? card.kind.tint.opacity(0.22) : MuseTheme.shadow,
            radius: isDragging ? 22 : 9,
            x: 0,
            y: isDragging ? 12 : 4
        )
        .rotationEffect(.degrees(isDragging ? -1.2 : 0))
    }
}
