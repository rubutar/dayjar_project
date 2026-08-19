import SwiftUI

struct ThreadCanvasView: View {
    let moments: [Moment]
    let onTapMoment: (Moment) -> Void
    let onTapAdd: () -> Void
    @EnvironmentObject var store: MomentStore
    @Environment(\.colorScheme) private var scheme

    private let minSpacing: CGFloat = 44
    private let highlightRatio: CGFloat = 0.72
    private let pastTailLength: CGFloat = 140

    @State private var selectedIndex: Int = -1
    @State private var dragAnchor: CGFloat? = nil

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            let highlightY = height * highlightRatio
            let topPadding = highlightY
            let bottomPadding = height - highlightY
            let positions = layout(width: width, topPadding: topPadding)
            let totalHeight = (positions.last?.point.y ?? topPadding) + bottomPadding

            let lastIdx = max(0, positions.count - 1)
            let effectiveIdx = selectedIndex < 0 ? lastIdx : min(lastIdx, selectedIndex)
            let selY = positions.indices.contains(effectiveIdx) ? positions[effectiveIdx].point.y : highlightY
            let liveOffset = selY - highlightY
            let selectedId = positions.indices.contains(effectiveIdx) ? positions[effectiveIdx].moment.id : nil

            ZStack(alignment: .topLeading) {
                Color.clear
                    .contentShape(Rectangle())

                ZStack(alignment: .top) {
                    ThreadPath(
                        positions: positions.map { $0.point },
                        nowPoint: nowPoint(after: positions, width: width),
                        pastPoint: pastPoint(before: positions, width: width)
                    )
                    .stroke(Theme.accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .frame(width: width, height: totalHeight)
                    .drawingGroup()

                    ForEach(Array(positions.enumerated()), id: \.element.moment.id) { idx, item in
                        peekAndNode(
                            for: item,
                            width: width,
                            isSelected: item.moment.id == selectedId,
                            onSelect: { selectedIndex = idx },
                            onExpand: { onTapMoment(item.moment) }
                        )
                        .position(item.point)
                    }

                    AddNodeButton(action: onTapAdd)
                        .position(nowPoint(after: positions, width: width))
                }
                .frame(width: width, height: totalHeight, alignment: .top)
                .offset(y: -liveOffset)
                .animation(.interactiveSpring(response: 0.28, dampingFraction: 0.86), value: liveOffset)

                if !positions.isEmpty {
                    MomentWheel(
                        count: positions.count,
                        selectedIndex: effectiveIdx
                    )
                    .frame(width: 40, height: 220)
                    .position(x: width - 22, y: highlightY)
                }

            }
            .frame(width: width, height: height, alignment: .topLeading)
            .clipped()
            .simultaneousGesture(
                DragGesture(minimumDistance: 8)
                    .onChanged { value in
                        if dragAnchor == nil { dragAnchor = CGFloat(effectiveIdx) }
                        let anchor = dragAnchor ?? CGFloat(effectiveIdx)
                        let stepped = anchor - value.translation.height / MomentWheel.itemHeight
                        let clamped = max(0, min(CGFloat(positions.count - 1), stepped))
                        let rounded = Int(clamped.rounded())
                        if selectedIndex != rounded { selectedIndex = rounded }
                    }
                    .onEnded { value in
                        let anchor = dragAnchor ?? CGFloat(effectiveIdx)
                        let projected = anchor - value.predictedEndTranslation.height / MomentWheel.itemHeight
                        let clamped = max(0, min(CGFloat(positions.count - 1), projected))
                        dragAnchor = nil
                        selectedIndex = Int(clamped.rounded())
                    }
            )
            .onChange(of: moments.count) { _, newCount in
                selectedIndex = max(0, newCount - 1)
            }
        }
    }

    private func nowPoint(after positions: [Positioned], width: CGFloat) -> CGPoint {
        let lastY = positions.last?.point.y ?? 0
        return CGPoint(x: width / 2, y: lastY + 100)
    }

    private func pastPoint(before positions: [Positioned], width: CGFloat) -> CGPoint? {
        guard let first = positions.first else { return nil }
        return CGPoint(x: width / 2, y: max(0, first.point.y - pastTailLength))
    }

    private func peekAndNode(for item: Positioned, width: CGFloat, isSelected: Bool, onSelect: @escaping () -> Void, onExpand: @escaping () -> Void) -> some View {
        let side: PeekView.Side = item.point.x < width / 2 ? .trailing : .leading
        return HStack(spacing: 0) {
            if side == .leading {
                PeekView(moment: item.moment, isDim: !isSelected, side: .leading, onTap: onSelect, onExpand: isSelected ? onExpand : nil)
                    .frame(maxWidth: 260)
                Spacer(minLength: 0)
            } else {
                Spacer(minLength: 0)
                PeekView(moment: item.moment, isDim: !isSelected, side: .trailing, onTap: onSelect, onExpand: isSelected ? onExpand : nil)
                    .frame(maxWidth: 260)
            }
        }
        .frame(width: width)
    }

    private func layout(width: CGFloat, topPadding: CGFloat) -> [Positioned] {
        let usable = width - 40
        let amplitude = usable * 0.42
        let centerX = width / 2
        let waveLength: CGFloat = 320

        return moments.enumerated().map { (i, m) in
            let y = topPadding + CGFloat(i) * minSpacing * 1.6
            let phase = (y / waveLength) * .pi * 2
            let x = centerX + sin(phase) * amplitude
            return Positioned(moment: m, point: CGPoint(x: x, y: y))
        }
    }

    struct Positioned {
        let moment: Moment
        let point: CGPoint
    }
}

struct ThreadPath: Shape {
    let positions: [CGPoint]
    let nowPoint: CGPoint
    let pastPoint: CGPoint?

    func path(in rect: CGRect) -> Path {
        var p = Path()
        var all = positions + [nowPoint]
        if let past = pastPoint { all.insert(past, at: 0) }
        guard let first = all.first else { return p }
        p.move(to: first)
        for i in 1..<all.count {
            let prev = all[i - 1]
            let curr = all[i]
            let midY = (prev.y + curr.y) / 2
            let c1 = CGPoint(x: prev.x, y: midY)
            let c2 = CGPoint(x: curr.x, y: midY)
            p.addCurve(to: curr, control1: c1, control2: c2)
        }
        return p
    }
}

struct MomentWheel: View {
    let count: Int
    let selectedIndex: Int
    @Environment(\.colorScheme) private var scheme

    static let itemHeight: CGFloat = 22

    var body: some View {
        GeometryReader { geo in
            let centerY = geo.size.height / 2
            let offset = centerY - (CGFloat(selectedIndex) + 0.5) * Self.itemHeight
            ZStack(alignment: .top) {
                Color.clear
                VStack(spacing: 0) {
                    ForEach(0..<count, id: \.self) { i in
                        tick(active: i == selectedIndex)
                            .frame(height: Self.itemHeight)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .top)
                .offset(y: offset)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black, location: 0.22),
                        .init(color: .black, location: 0.78),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top, endPoint: .bottom
                )
            )
            .animation(.interactiveSpring(response: 0.28, dampingFraction: 0.86), value: selectedIndex)
        }
        .allowsHitTesting(false)
    }

    private func tick(active: Bool) -> some View {
        HStack {
            Spacer(minLength: 0)
            Capsule()
                .fill(active ? Theme.accent : Theme.textMuted(scheme).opacity(0.55))
                .frame(width: active ? 22 : 12, height: 2)
                .padding(.trailing, 10)
        }
    }
}

