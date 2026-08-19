import SwiftUI

struct CaptureSheet: View {
    enum Mode: String, CaseIterable, Identifiable {
        case camera, mic, maps
        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .camera: return "camera"
            case .mic:    return "mic"
            case .maps:   return "mappin.and.ellipse"
            }
        }
        var label: String {
            switch self {
            case .camera: return "Camera"
            case .mic:    return "Voice"
            case .maps:   return "Place"
            }
        }
    }

    let initialMode: Mode

    @EnvironmentObject var store: MomentStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @FocusState private var focused: Bool

    @State private var text = ""
    @State private var selectedPhotoIds: [UUID] = []
    @State private var voiceDuration: TimeInterval?
    @State private var voiceFileName: String?
    @State private var location: String?
    @State private var mode: Mode
    @State private var showCamera = false
    @State private var showGallery = false
    @State private var showDiscardConfirm = false
    @StateObject private var recorder = VoiceRecorder()

    init(mode: Mode = .camera, preSelectedPhotoIds: [UUID] = []) {
        self.initialMode = mode
        self._mode = State(initialValue: mode)
        self._selectedPhotoIds = State(initialValue: preSelectedPhotoIds)
    }

    private var selectedPhotos: [PendingPhoto] {
        let byId = Dictionary(uniqueKeysWithValues: store.todaysPendingPhotos().map { ($0.id, $0) })
        return selectedPhotoIds.compactMap { byId[$0] }
    }

    private var hasContent: Bool {
        !text.isEmpty || !selectedPhotoIds.isEmpty || voiceDuration != nil
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            if !selectedPhotos.isEmpty || voiceDuration != nil {
                selectedSection
                Divider().background(Theme.hairline(scheme)).opacity(0.6)
            }

            captionField

            modeSection
                .frame(maxHeight: .infinity)

            bottomBar
        }
        .background(Theme.surface1(scheme))
        .confirmationDialog("Discard this moment?", isPresented: $showDiscardConfirm, titleVisibility: .visible) {
            Button("Discard", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraCaptureView(
                onCapture: { photo in
                    if !selectedPhotoIds.contains(photo.id) {
                        selectedPhotoIds.append(photo.id)
                    }
                },
                onAddSelected: { ids in
                    for id in ids where !selectedPhotoIds.contains(id) {
                        selectedPhotoIds.append(id)
                    }
                }
            )
        }
        .sheet(isPresented: $showGallery) {
            PendingGalleryView(
                photos: store.todaysPendingPhotos(),
                onAddSelected: { ids in
                    for id in ids where !selectedPhotoIds.contains(id) {
                        selectedPhotoIds.append(id)
                    }
                }
            )
        }
    }

    private var header: some View {
        HStack {
            Button("Cancel") {
                if hasContent { showDiscardConfirm = true } else { dismiss() }
            }
            .font(DJFont.control)
            .foregroundStyle(Theme.textSecondary(scheme))
            Spacer()
        }
        .padding(.horizontal, Space.gutter)
        .padding(.top, 12)
        .padding(.bottom, 4)
    }

    private var bottomBar: some View {
        HStack(spacing: 10) {
            ForEach(Mode.allCases) { m in
                modeCircle(m)
            }
            Spacer(minLength: 0)
            addPill
        }
        .padding(.horizontal, Space.gutter)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }

    private func modeCircle(_ m: Mode) -> some View {
        let selected = mode == m
        let disabled = m == .maps
        return Button(action: {
            guard !disabled else { return }
            mode = m
            if m == .mic { focused = false }
        }) {
            Image(systemName: m.symbol)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(
                    disabled ? Theme.textMuted(scheme).opacity(0.5)
                    : selected ? .white
                    : Theme.textPrimary(scheme)
                )
                .frame(width: 48, height: 48)
                .background(
                    Circle()
                        .fill(selected ? Theme.accent : Color.clear)
                )
                .background(.regularMaterial, in: Circle())
                .overlay(
                    Circle().stroke(Theme.hairline(scheme), lineWidth: Space.hairline)
                )
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .accessibilityLabel(m.label)
    }

    private var addPill: some View {
        Button(action: {
            saveMoment()
            dismiss()
        }) {
            HStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .semibold))
                Text("Add to thread")
                    .font(DJFont.control)
            }
            .foregroundStyle(hasContent ? Color.white : Theme.textMuted(scheme))
            .padding(.horizontal, 16)
            .frame(height: 48)
            .background(
                Capsule().fill(hasContent ? Theme.accent : Color.clear)
            )
            .background(.regularMaterial, in: Capsule())
            .overlay(
                Capsule().stroke(Theme.hairline(scheme), lineWidth: Space.hairline)
            )
        }
        .buttonStyle(.plain)
        .disabled(!hasContent)
        .accessibilityLabel("Add to thread")
    }

    private var selectedSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(selectedPhotos) { p in
                    selectedThumb(p)
                }
                if let dur = voiceDuration {
                    voiceChip(dur)
                }
            }
            .padding(.horizontal, Space.gutter)
            .padding(.vertical, 12)
        }
        .frame(height: 84)
    }

    private var cameraTile: some View {
        Button(action: { showCamera = true }) {
            VStack(spacing: 4) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.accent)
            }
            .frame(width: 60, height: 60)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.accent.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.accent.opacity(0.55),
                                  style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open camera")
    }

    private func selectedThumb(_ p: PendingPhoto) -> some View {
        ZStack(alignment: .topTrailing) {
            if let img = UIImage(data: p.imageData) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 60, height: 60)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.surface2(scheme))
                    .frame(width: 60, height: 60)
            }
            Button(action: { selectedPhotoIds.removeAll { $0 == p.id } }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.55))
                    .padding(3)
            }
            .buttonStyle(.plain)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Theme.hairline(scheme), lineWidth: Space.hairline)
        )
    }

    private func voiceChip(_ dur: TimeInterval) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "waveform")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.accent)
            Text("\(Int(dur))s")
                .font(DJFont.meta)
                .foregroundStyle(Theme.textPrimary(scheme))
            Button(action: {
                if let name = voiceFileName {
                    try? FileManager.default.removeItem(at: MomentStore.voiceURL(for: name))
                }
                voiceFileName = nil
                voiceDuration = nil
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Theme.textMuted(scheme))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .frame(height: 60)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Theme.surface2(scheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Theme.hairline(scheme), lineWidth: Space.hairline)
        )
    }

    private var captionField: some View {
        TextField("What's happening?", text: $text, axis: .vertical)
            .font(DJFont.body)
            .foregroundStyle(Theme.textPrimary(scheme))
            .focused($focused)
            .lineLimit(1...4)
            .padding(.horizontal, Space.gutter)
            .padding(.vertical, 12)
    }

    @ViewBuilder
    private var modeSection: some View {
        switch mode {
        case .camera: cameraModeSection
        case .mic:    micModeSection
        case .maps:   mapsModeSection
        }
    }

    private var cameraModeSection: some View {
        let photos = store.todaysPendingPhotos()
        return VStack(spacing: 0) {
            if !photos.isEmpty {
                HStack {
                    Text("Today's Pictures")
                        .font(DJFont.control)
                        .foregroundStyle(Theme.textPrimary(scheme))
                    Text("\(photos.count)")
                        .font(DJFont.meta)
                        .foregroundStyle(Theme.textMuted(scheme))
                    Spacer()
                }
                .padding(.horizontal, Space.gutter)
                .padding(.top, 8)
                .padding(.bottom, 4)

                ScrollView {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 60, maximum: 60), spacing: 8, alignment: .leading)],
                        spacing: 8
                    ) {
                        ForEach(photos) { p in
                            gridPhoto(p)
                        }
                        galleryTile
                    }
                    .padding(.horizontal, Space.gutter)
                    .padding(.vertical, 6)
                }
            } else {
                Spacer(minLength: 0)
            }

            shutterRow
        }
    }

    private var shutterRow: some View {
        HStack {
            Spacer()
            Button(action: { showCamera = true }) {
                ZStack {
                    Circle()
                        .stroke(Theme.textSecondary(scheme), lineWidth: 2.5)
                        .frame(width: 52, height: 52)
                    Circle()
                        .fill(Theme.accent)
                        .frame(width: 40, height: 40)
                    Image(systemName: "camera.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Take a photo")
            Spacer()
        }
        .padding(.vertical, 8)
    }

    private var galleryTile: some View {
        Button(action: { showGallery = true }) {
            VStack(spacing: 2) {
                Image(systemName: "square.grid.2x2")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.accent)
                Text("Gallery")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Theme.accent)
            }
            .frame(width: 60, height: 60)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.accent.opacity(0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Theme.accent.opacity(0.55),
                                  style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open gallery")
    }

    private func gridPhoto(_ p: PendingPhoto) -> some View {
        let isSelected = selectedPhotoIds.contains(p.id)
        return Button(action: { toggle(p) }) {
            ZStack(alignment: .topTrailing) {
                if let img = UIImage(data: p.imageData) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 60, height: 60)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.surface2(scheme))
                        .frame(width: 60, height: 60)
                }

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 12))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(
                        isSelected ? Color.white : Color.white.opacity(0.9),
                        isSelected ? Theme.accent : Color.black.opacity(0.35)
                    )
                    .padding(3)
            }
            .frame(width: 60, height: 60)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? Theme.accent : Theme.hairline(scheme),
                            lineWidth: isSelected ? 2 : Space.hairline)
            )
        }
        .buttonStyle(.plain)
    }

    private var micModeSection: some View {
        VStack {
            Spacer()
            micButton
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 8)
        .alert("Microphone access needed",
               isPresented: $recorder.permissionDenied) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Enable microphone access in Settings to record voice moments.")
        }
    }

    private var micButton: some View {
        Button(action: {
            recorder.toggle { finished in
                if let d = finished, d > 0 {
                    voiceDuration = d
                    if let src = recorder.lastRecordingURL,
                       let name = MomentStore.storeVoiceNote(from: src) {
                        voiceFileName = name
                    }
                }
            }
        }) {
            ZStack {
                Circle()
                    .stroke(Theme.textSecondary(scheme), lineWidth: 2.5)
                    .frame(width: 52, height: 52)
                if recorder.isRecording {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.red)
                        .frame(width: 20, height: 20)
                } else {
                    Circle()
                        .fill(Theme.accent)
                        .frame(width: 40, height: 40)
                    Image(systemName: "mic.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                }
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(recorder.isRecording ? "Stop recording" : "Record voice")
    }

    private var mapsModeSection: some View {
        VStack(spacing: 10) {
            Spacer()
            Image(systemName: "map")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(Theme.textMuted(scheme))
            Text("Places · coming soon")
                .font(DJFont.control)
                .foregroundStyle(Theme.textSecondary(scheme))
            Text("You'll be able to tag a location here.")
                .font(DJFont.meta)
                .foregroundStyle(Theme.textMuted(scheme))
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .opacity(0.7)
    }

    private func toggle(_ p: PendingPhoto) {
        if let idx = selectedPhotoIds.firstIndex(of: p.id) {
            selectedPhotoIds.remove(at: idx)
        } else {
            selectedPhotoIds.append(p.id)
        }
    }

    private func saveMoment() {
        guard let threadId = store.currentThread?.id else { return }
        let names = selectedPhotoIds.map { $0.uuidString }
        let m = Moment(
            threadId: threadId,
            text: text.isEmpty ? nil : text,
            photoNames: names,
            voiceDuration: voiceDuration,
            voiceFileName: voiceFileName,
            location: location,
            mood: nil
        )
        store.add(m)
    }
}

