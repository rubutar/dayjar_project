import SwiftUI

struct ScaleDropdown: View {
    @EnvironmentObject var store: MomentStore
    @Binding var isPresented: Bool
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Scale.allCases) { scale in
                Button {
                    withAnimation(.easeInOut(duration: 0.45)) {
                        store.scale = scale
                    }
                    isPresented = false
                } label: {
                    HStack {
                        Text(scale.label)
                            .font(DJFont.body)
                            .foregroundStyle(Theme.textPrimary(scheme))
                        Spacer()
                        if scale == store.scale {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    .padding(.horizontal, Space.gutter)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.plain)
                if scale != Scale.allCases.last {
                    Divider().background(Theme.hairline(scheme))
                }
            }
        }
        .frame(minWidth: 180)
        .background(Theme.surface1(scheme))
    }
}
