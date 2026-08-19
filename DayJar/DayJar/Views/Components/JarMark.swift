import SwiftUI

struct JarMark: View {
    var size: CGFloat = 18
    var body: some View {
        Canvas { ctx, cs in
            let w = cs.width
            let h = cs.height
            let jar = Path(roundedRect: CGRect(x: 0, y: h * 0.08, width: w, height: h * 0.9),
                           cornerRadius: w * 0.28)
            ctx.fill(jar, with: .color(Theme.accent))
            let dotR = w * 0.11
            let cy = h * 0.55
            let gap = w * 0.2
            for i in [-1, 0, 1] {
                let cx = w / 2 + CGFloat(i) * gap
                let dot = Path(ellipseIn: CGRect(x: cx - dotR, y: cy - dotR, width: dotR * 2, height: dotR * 2))
                ctx.blendMode = .destinationOut
                ctx.fill(dot, with: .color(.black))
                ctx.blendMode = .normal
            }
        }
        .frame(width: size, height: size * 1.1)
        .compositingGroup()
    }
}

#Preview {
    HStack(spacing: 20) {
        JarMark(size: 24)
        JarMark(size: 48)
    }
    .padding()
    .background(Theme.base(.dark))
}
