import SwiftUI

struct ZoomControl: View {
    @Binding var zoom: CGFloat
    @Binding var isExpanded: Bool
    let stops: [CGFloat]         // e.g. [0.5, 1, 2] or [1, 2]
    let minZoom: CGFloat
    let maxZoom: CGFloat
    let apply: (CGFloat) -> Void  // pushes zoom to the camera

    @State private var dragAnchor: CGFloat?
    @State private var collapseTask: DispatchWorkItem?

    private let ptsPerUnit: CGFloat = 90

    var body: some View {
        Group {
            if isExpanded {
                dial
                    .frame(height: 70)
            } else {
                pill
            }
        }
        .frame(maxWidth: .infinity)
        .simultaneousGesture(dragGesture)
    }

    // MARK: - Pill

    private var pill: some View {
        let owner = ownerStop(for: zoom, in: stops)
        return HStack(spacing: 4) {
            ForEach(stops, id: \.self) { s in
                let selected = s == owner
                Button(action: { tap(s) }) {
                    Text(labelFor(stop: s, live: zoom, selected: selected))
                        .font(.system(size: selected ? 13 : 11, weight: .semibold))
                        .foregroundStyle(selected ? Color.yellow : .white)
                        .frame(minWidth: selected ? 44 : 30, minHeight: 30)
                        .padding(.horizontal, selected ? 4 : 0)
                        .background(
                            Capsule().fill(selected ? Color.black.opacity(0.45) : Color.clear)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.12), lineWidth: 0.5))
    }

    private func ownerStop(for z: CGFloat, in stops: [CGFloat]) -> CGFloat {
        stops.last(where: { $0 <= z + 0.001 }) ?? (stops.first ?? 1)
    }

    private func labelFor(stop: CGFloat, live: CGFloat, selected: Bool) -> String {
        if selected {
            return liveString(live)
        } else {
            return String(format: "%g", stop)
        }
    }

    private func liveString(_ z: CGFloat) -> String {
        let rounded = (z * 100).rounded() / 100
        return String(format: "%g×", rounded)
    }

    private func tap(_ stop: CGFloat) {
        apply(stop)
    }

    // MARK: - Dial

    private var dial: some View {
        GeometryReader { geo in
            let center = geo.size.width / 2
            ZStack(alignment: .top) {
                Canvas { ctx, size in
                    let visibleUnits = size.width / ptsPerUnit
                    let startZ = zoom - visibleUnits / 2 - 0.2
                    let endZ = zoom + visibleUnits / 2 + 0.2
                    var z = floor(startZ * 10) / 10
                    while z <= endZ {
                        if z >= minZoom - 0.001 && z <= maxZoom + 0.001 {
                            let x = center + (z - zoom) * ptsPerUnit
                            let isStop = stops.contains(where: { abs($0 - z) < 0.05 })
                            let isMajor = isStop || abs(z - z.rounded()) < 0.05
                            let tickHeight: CGFloat = isMajor ? 16 : 8
                            let color: Color = isMajor ? .white : .white.opacity(0.5)

                            var path = Path()
                            path.move(to: CGPoint(x: x, y: 22))
                            path.addLine(to: CGPoint(x: x, y: 22 + tickHeight))
                            ctx.stroke(path, with: .color(color), lineWidth: isMajor ? 1.5 : 1)

                            if isStop {
                                let isOwner = ownerStop(for: zoom, in: stops) == z
                                let text = Text(String(format: "%g", z))
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(isOwner ? .yellow : .white)
                                ctx.draw(text, at: CGPoint(x: x, y: 54))
                            }
                        }
                        z += 0.1
                    }
                }
                Image(systemName: "arrowtriangle.down.fill")
                    .foregroundStyle(.yellow)
                    .font(.system(size: 9))
                    .position(x: center, y: 6)

                Text(liveString(zoom))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.yellow)
                    .position(x: center, y: 14)
            }
        }
    }

    // MARK: - Drag

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                if dragAnchor == nil { dragAnchor = zoom }
                if !isExpanded {
                    withAnimation(.easeInOut(duration: 0.15)) { isExpanded = true }
                }
                let delta = -value.translation.width / ptsPerUnit
                let z = max(minZoom, min(maxZoom, (dragAnchor ?? zoom) + delta))
                apply(z)
                collapseTask?.cancel()
            }
            .onEnded { _ in
                dragAnchor = nil
                scheduleCollapse()
            }
    }

    private func scheduleCollapse() {
        collapseTask?.cancel()
        let task = DispatchWorkItem {
            withAnimation(.easeInOut(duration: 0.25)) { isExpanded = false }
        }
        collapseTask = task
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4, execute: task)
    }
}
