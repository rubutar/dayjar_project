import SwiftUI

struct JarBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            let rect = CGRect(origin: .zero, size: geo.size).insetBy(dx: Space.canvasInset, dy: Space.canvasInset)
            RoundedRectangle(cornerRadius: Radius.jar, style: .continuous)
                .path(in: rect)
                .stroke(Theme.jarOutline(scheme), lineWidth: 1)
                .overlay(
                    RoundedRectangle(cornerRadius: Radius.jar, style: .continuous)
                        .path(in: rect)
                        .stroke(Theme.jarOutline(scheme).opacity(0.35), lineWidth: 6)
                        .blur(radius: 8)
                )
        }
        .allowsHitTesting(false)
    }
}
