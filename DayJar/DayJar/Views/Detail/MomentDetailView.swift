import SwiftUI
import UIKit

struct MomentDetailView: View {
    let moment: Moment
    @EnvironmentObject var store: MomentStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var showDeleteConfirm = false

    @State private var isEditing = false
    @State private var draftText: String = ""
    @FocusState private var textFocused: Bool
    @StateObject private var audio = AudioPlayer()

    private let bodyInset: CGFloat = 28
    private let photoInset: CGFloat = 16

    private var currentMoment: Moment {
        store.moments.first(where: { $0.id == moment.id }) ?? moment
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 34) {
                    dateHeader

                    ForEach(orderedBlocks, id: \.id) { block in
                        switch block.kind {
                        case .text(let t):     textBlock(t)
                        case .photos(let ids): photosBlock(ids: ids)
                        case .voice(let d):    voiceBlock(duration: d)
                        case .location(let l): locationBlock(l)
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding(.top, 8)
                .padding(.bottom, isEditing ? 140 : 80)
            }

            if isEditing {
                formattingToolbar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.2), value: isEditing)
        .background(Theme.base(scheme).ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .toolbar {
            if isEditing {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { cancelEdit() }
                        .foregroundStyle(Theme.textSecondary(scheme))
                }
                ToolbarItem(placement: .principal) {
                    Text("Edit")
                        .font(.system(size: 12, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(Theme.textMuted(scheme))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { saveEdit() }
                        .fontWeight(.semibold)
                        .foregroundStyle(Theme.accent)
                }
            } else {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Theme.textPrimary(scheme))
                    }
                }
                ToolbarItem(placement: .principal) {
                    Text("Journal")
                        .font(.system(size: 12, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(Theme.textMuted(scheme))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Edit", systemImage: "pencil") { beginEdit() }
                        Button("Share", systemImage: "square.and.arrow.up") {}
                        Divider()
                        Button("Delete", systemImage: "trash", role: .destructive) {
                            showDeleteConfirm = true
                        }
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(Theme.textPrimary(scheme))
                    }
                }
            }
        }
        .confirmationDialog("Delete this moment?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Delete", role: .destructive) {
                store.delete(moment)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: - Edit lifecycle

    private func beginEdit() {
        draftText = currentMoment.text ?? ""
        isEditing = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            textFocused = true
        }
    }

    private func cancelEdit() {
        textFocused = false
        isEditing = false
    }

    private func saveEdit() {
        var updated = currentMoment
        updated.text = draftText.isEmpty ? nil : draftText
        store.update(updated)
        textFocused = false
        isEditing = false
    }

    private func wrapSelection(_ marker: String) {
        draftText += marker
    }

    private func insertBullet() {
        if !draftText.hasSuffix("\n") && !draftText.isEmpty { draftText += "\n" }
        draftText += "• "
    }

    // MARK: - Toolbar

    private var formattingToolbar: some View {
        HStack(spacing: 4) {
            toolbarButton(system: "bold") { wrapSelection("**") }
            toolbarButton(system: "italic") { wrapSelection("_") }
            toolbarButton(system: "underline") { wrapSelection("__") }
            Rectangle()
                .fill(Theme.hairline(scheme))
                .frame(width: Space.hairline, height: 22)
                .padding(.horizontal, 6)
            toolbarButton(system: "list.bullet") { insertBullet() }
            Spacer()
            Button {
                textFocused = false
            } label: {
                Image(systemName: "keyboard.chevron.compact.down")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.textSecondary(scheme))
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
        .background(
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    Rectangle()
                        .fill(Theme.hairline(scheme))
                        .frame(height: Space.hairline),
                    alignment: .top
                )
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func toolbarButton(system: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Theme.textPrimary(scheme))
                .frame(width: 36, height: 36)
                .background(Theme.surface1(scheme), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Header

    private var dateHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(dateHeaderString)
                .font(.system(size: 12, weight: .semibold))
                .tracking(2.2)
                .foregroundStyle(Theme.textMuted(scheme))
            Text(subtitleString)
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(Theme.textSecondary(scheme))
        }
        .padding(.horizontal, bodyInset)
    }

    // MARK: - Blocks

    @ViewBuilder
    private func textBlock(_ text: String) -> some View {
        if isEditing {
            TextEditor(text: $draftText)
                .font(.system(size: 18, weight: .regular, design: .serif))
                .lineSpacing(9)
                .foregroundStyle(Theme.textPrimary(scheme))
                .scrollContentBackground(.hidden)
                .background(Color.clear)
                .frame(minHeight: 180)
                .focused($textFocused)
                .padding(.horizontal, bodyInset - 4)
        } else {
            Text(attributedBody(from: text))
                .font(.system(size: 18, weight: .regular, design: .serif))
                .lineSpacing(9)
                .foregroundStyle(Theme.textPrimary(scheme))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, bodyInset)
        }
    }

    private func attributedBody(from text: String) -> AttributedString {
        let opts = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace
        )
        return (try? AttributedString(markdown: text, options: opts)) ?? AttributedString(text)
    }

    private func photosBlock(ids: [String]) -> some View {
        VStack(spacing: 14) {
            ForEach(ids, id: \.self) { name in
                photoView(name: name)
            }
        }
    }

    @ViewBuilder
    private func photoView(name: String) -> some View {
        if let img = image(for: name) {
            Image(uiImage: img)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .padding(.horizontal, photoInset)
        } else {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Theme.surface2(scheme))
                .frame(height: 320)
                .overlay(
                    Image(systemName: "photo")
                        .font(.system(size: 36))
                        .foregroundStyle(Theme.textMuted(scheme))
                )
                .padding(.horizontal, photoInset)
        }
    }

    private func voiceBlock(duration: TimeInterval) -> some View {
        let hasFile = voiceURL(for: currentMoment) != nil
        let effectiveDuration = audio.duration > 0 ? audio.duration : duration
        let progress: Double = effectiveDuration > 0 ? min(1, audio.currentTime / effectiveDuration) : 0
        let remaining = max(0, effectiveDuration - audio.currentTime)

        return HStack(spacing: 14) {
            Button {
                togglePlayback()
            } label: {
                Image(systemName: audio.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .frame(width: 40, height: 40)
                    .background(Theme.accent, in: Circle())
                    .opacity(hasFile ? 1 : 0.4)
            }
            .buttonStyle(.plain)
            .disabled(!hasFile)

            VStack(alignment: .leading, spacing: 6) {
                Text("VOICE NOTE")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.6)
                    .foregroundStyle(Theme.textMuted(scheme))
                waveformBar(progress: progress)
            }

            Text(durationString(audio.isPlaying || audio.currentTime > 0 ? remaining : duration))
                .font(.system(size: 12, weight: .regular).monospacedDigit())
                .foregroundStyle(Theme.textSecondary(scheme))
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(Theme.surface1(scheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .stroke(Theme.hairline(scheme), lineWidth: Space.hairline)
        )
        .padding(.horizontal, bodyInset)
        .onAppear {
            if let url = voiceURL(for: currentMoment) { audio.load(url: url) }
        }
        .onDisappear { audio.stop() }
    }

    private func waveformBar(progress: Double) -> some View {
        let barCount = 40
        return HStack(spacing: 2) {
            ForEach(0..<barCount, id: \.self) { i in
                let seed: [CGFloat] = [4, 8, 12, 6, 10, 14, 5, 9, 13, 7, 11, 15, 6, 4, 10]
                let played = Double(i) / Double(barCount) < progress
                Capsule()
                    .fill(Theme.accent.opacity(played ? 0.9 : 0.3))
                    .frame(width: 2, height: seed[i % seed.count])
            }
        }
    }

    private func voiceURL(for moment: Moment) -> URL? {
        guard let name = moment.voiceFileName else { return nil }
        let url = MomentStore.voiceURL(for: name)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    private func togglePlayback() {
        if audio.duration == 0, let url = voiceURL(for: currentMoment) {
            audio.load(url: url)
        }
        audio.toggle()
    }

    private func locationBlock(_ loc: String) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Rectangle()
                .fill(Theme.hairline(scheme))
                .frame(height: Space.hairline)
                .padding(.horizontal, bodyInset)

            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 20, alignment: .center)
                VStack(alignment: .leading, spacing: 3) {
                    Text(loc)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Theme.textPrimary(scheme))
                    Text("Where this memory happened")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textMuted(scheme))
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, bodyInset)
        }
    }

    // MARK: - Composition

    private var orderedBlocks: [JournalBlockItem] {
        let m = currentMoment
        var out: [JournalBlockItem] = []
        if isEditing || (m.text.map { !$0.isEmpty } ?? false) {
            out.append(.init(kind: .text(m.text ?? "")))
        }
        if !m.photoNames.isEmpty {
            out.append(.init(kind: .photos(m.photoNames)))
        }
        if let d = m.voiceDuration {
            out.append(.init(kind: .voice(d)))
        }
        if let l = m.location, !l.isEmpty {
            out.append(.init(kind: .location(l)))
        }
        return out
    }

    // MARK: - Helpers

    private func image(for name: String) -> UIImage? {
        guard let uuid = UUID(uuidString: name),
              let photo = store.pendingPhotos.first(where: { $0.id == uuid }) else { return nil }
        return UIImage(data: photo.imageData)
    }

    private var dateHeaderString: String {
        let f = DateFormatter()
        f.dateFormat = "MMMM d, yyyy"
        return f.string(from: currentMoment.createdAt).uppercased()
    }

    private var subtitleString: String {
        let f = DateFormatter()
        f.dateFormat = "EEEE · h:mm a"
        return f.string(from: currentMoment.createdAt)
    }

    private func durationString(_ d: TimeInterval) -> String {
        let s = Int(d)
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

private struct JournalBlockItem: Identifiable {
    let id: String
    let kind: Kind

    init(kind: Kind) {
        self.kind = kind
        switch kind {
        case .text:     self.id = "text"
        case .photos:   self.id = "photos"
        case .voice:    self.id = "voice"
        case .location: self.id = "location"
        }
    }

    enum Kind {
        case text(String)
        case photos([String])
        case voice(TimeInterval)
        case location(String)
    }
}
