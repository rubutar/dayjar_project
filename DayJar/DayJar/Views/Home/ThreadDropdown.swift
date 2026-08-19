import SwiftUI

struct ThreadDropdown: View {
    @EnvironmentObject var store: MomentStore
    @Binding var isPresented: Bool
    @Environment(\.colorScheme) private var scheme
    @State private var showNewThread = false
    @State private var newName = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(store.threads) { thread in
                Button {
                    store.switchThread(thread.id)
                    isPresented = false
                } label: {
                    HStack {
                        Text(thread.name)
                            .font(DJFont.body)
                            .foregroundStyle(Theme.textPrimary(scheme))
                        Spacer()
                        Text("\(store.count(for: thread))")
                            .font(DJFont.meta)
                            .foregroundStyle(Theme.textMuted(scheme))
                        if thread.id == store.currentThreadId {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    .padding(.horizontal, Space.gutter)
                    .padding(.vertical, 12)
                }
                .buttonStyle(.plain)
                Divider().background(Theme.hairline(scheme))
            }

            Button {
                showNewThread = true
            } label: {
                HStack {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .medium))
                    Text("New thread…").font(DJFont.body)
                    Spacer()
                }
                .foregroundStyle(Theme.accent)
                .padding(.horizontal, Space.gutter)
                .padding(.vertical, 12)
            }
            .buttonStyle(.plain)
        }
        .frame(minWidth: 240)
        .background(Theme.surface1(scheme))
        .sheet(isPresented: $showNewThread) {
            newThreadSheet
                .presentationDetents([.height(180)])
        }
    }

    private var newThreadSheet: some View {
        VStack(spacing: 16) {
            Text("New thread")
                .font(DJFont.title)
                .foregroundStyle(Theme.textPrimary(scheme))
            TextField("Name", text: $newName)
                .textFieldStyle(.roundedBorder)
            HStack {
                Button("Cancel") { showNewThread = false }
                Spacer()
                Button("Create") {
                    let trimmed = newName.trimmingCharacters(in: .whitespaces)
                    guard !trimmed.isEmpty else { return }
                    store.addThread(named: trimmed)
                    newName = ""
                    showNewThread = false
                    isPresented = false
                }
                .foregroundStyle(Theme.accent)
            }
        }
        .padding()
    }
}
