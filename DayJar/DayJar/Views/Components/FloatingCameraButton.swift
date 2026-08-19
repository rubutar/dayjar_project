import SwiftUI

struct FloatingCameraButton: View {
    let pendingCount: Int
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                ZStack {
//                    Circle()
//                        .fill(Theme.accent)
//                        .frame(width: 60, height: 60)
//                        .shadow(color: Theme.accent.opacity(0.45), radius: 18, y: 8)
//                        .shadow(color: .black.opacity(0.25), radius: 12, y: 4)
                    Image("cameraButton")
                        .resizable()
                        .frame(width: 60, height: 60)
                        .cornerRadius(10)
                }

                if pendingCount > 0 {
                    Text("\(pendingCount)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.base(scheme))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Theme.textPrimary(scheme), in: Capsule())
                        .offset(x: 4, y: -2)
                }
            }
            .frame(width: 68, height: 68)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open camera")
    }
}
