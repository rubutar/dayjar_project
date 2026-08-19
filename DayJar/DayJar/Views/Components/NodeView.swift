import SwiftUI

struct NodeView: View {
    let volume: Int
    let isNow: Bool
    let isDim: Bool
    @Environment(\.colorScheme) private var scheme
    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var diameter: CGFloat {
        if isNow { return 10 }
        return max(4, min(9, 4 + CGFloat(volume) * 0.9))
    }

    var body: some View {
        ZStack {
            if isNow {
                Circle()
                    .fill(Theme.accent.opacity(pulse && !reduceMotion ? 0.15 : 0.35))
                    .frame(width: diameter * 2.4, height: diameter * 2.4)
            }
            Circle()
                .fill(Theme.accent.opacity(isDim ? 0.3 : 1))
                .frame(width: diameter, height: diameter)
        }
        .frame(width: 44, height: 44, alignment: .center)
        .contentShape(Circle())
        .onAppear {
            guard isNow, !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
