import SwiftUI

struct SearchView: View {
    @EnvironmentObject var store: MomentStore
    @Environment(\.colorScheme) private var scheme
    @State private var query = ""

    var body: some View {
        ZStack {
            Theme.base(scheme).ignoresSafeArea()
            JarBackground()
            VStack(spacing: 0) {
                TextField("Search this thread", text: $query)
                    .font(DJFont.body)
                    .padding(.horizontal, Space.gutter)
                    .padding(.vertical, 10)
                    .background(Theme.surface1(scheme), in: RoundedRectangle(cornerRadius: Radius.control))
                    .padding(.horizontal, Space.gutter)
                    .padding(.top, 8)

                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(store.momentsInCurrentThread()) { m in
                            let matches = query.isEmpty || (m.text?.localizedCaseInsensitiveContains(query) ?? false)
                            momentRow(m)
                                .opacity(matches ? 1 : 0.3)
                        }
                    }
                    .padding(Space.gutter)
                }
            }
        }
        .navigationTitle("Search")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func momentRow(_ m: Moment) -> some View {
        HStack(alignment: .top, spacing: 12) {
            NodeView(volume: m.volume, isNow: false, isDim: false)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 4) {
                if let t = m.text, !t.isEmpty {
                    Text(t).font(DJFont.body).lineLimit(3)
                        .foregroundStyle(Theme.textPrimary(scheme))
                }
                Text(m.createdAt, style: .time)
                    .font(DJFont.meta)
                    .foregroundStyle(Theme.textMuted(scheme))
            }
            Spacer()
        }
        .padding(Space.gutter)
        .background(Theme.surface1(scheme), in: RoundedRectangle(cornerRadius: Radius.card))
    }
}
