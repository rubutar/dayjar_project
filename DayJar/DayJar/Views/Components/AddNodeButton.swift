import SwiftUI

struct AddNodeButton: View {
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    private let diameter: CGFloat = 44

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(Theme.accent.opacity(pulse && !reduceMotion ? 0.12 : 0.28))
                    .frame(width: diameter * 1.6, height: diameter * 1.6)

                Circle()
                    .fill(Theme.accent)
                    .frame(width: diameter, height: diameter)
                    .shadow(color: Theme.accent.opacity(0.35), radius: 12, y: 4)

                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Theme.base(scheme))
            }
            .frame(width: 88, height: 88)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add moment")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}
