import SwiftUI

struct CameraCaptureView: View {
    var onCapture: ((PendingPhoto) -> Void)? = nil
    var onAddSelected: (([UUID]) -> Void)? = nil

    @EnvironmentObject var store: MomentStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @StateObject private var controller = CameraController()

    @State private var lastCapturedId: UUID?
    @State private var flashOpacity: Double = 0
    @State private var showingGallery = false
    @State private var showingFilterLabel = false
    @State private var filterLabelTask: DispatchWorkItem?
    @State private var zoomExpanded = false
    @State private var countdown: Int? = nil

    var body: some View {
        ZStack {
            Theme.base(scheme).ignoresSafeArea()

            if zoomExpanded {
                Color.clear
                    .contentShape(Rectangle())
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.25)) { zoomExpanded = false }
                    }
            }

            GeometryReader { fullGeo in
                VStack(spacing: 0) {
                    preview
                        .frame(height: fullGeo.size.height * 0.62)
                    GeometryReader { geo in
                        HStack(spacing: 0) {
                            CameraToggles(controller: controller)
                                .frame(width: 56)
                            Color.clear
                            FilterWheel(selected: $controller.filter)
                                .frame(width: 120, height: geo.size.height * 0.5)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    zoomControl
                        .padding(.bottom, 8)
                    bottomBar
                        .padding(.bottom, 20)
                }
            }
            .ignoresSafeArea(edges: .top)

            VStack {
                HStack {
                    dismissButton
                    Spacer()
                }
                Spacer()
            }
            .padding(.leading, 16)
            .padding(.top, 4)
        }
        .onAppear { controller.start() }
        .onDisappear { controller.stop() }
        .onChange(of: controller.filter) { _, _ in
            filterLabelTask?.cancel()
            withAnimation(.easeOut(duration: 0.15)) { showingFilterLabel = true }
            let task = DispatchWorkItem {
                withAnimation(.easeIn(duration: 0.3)) { showingFilterLabel = false }
            }
            filterLabelTask = task
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9, execute: task)
        }
        .fullScreenCover(isPresented: $showingGallery) {
            PendingGalleryView(
                photos: store.todaysPendingPhotos(),
                onAddSelected: { ids in
                    if let onAddSelected {
                        onAddSelected(ids)
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                            dismiss()
                        }
                    }
                }
            )
        }
        .onChange(of: showingGallery) { _, isShowing in
            if isShowing { controller.stop() } else { controller.start() }
        }
    }

    private var zoomControl: some View {
        ZoomControl(
            zoom: Binding(get: { controller.zoom }, set: { controller.setZoom($0) }),
            isExpanded: $zoomExpanded,
            stops: controller.availableStops,
            minZoom: controller.minZoom,
            maxZoom: controller.maxZoom,
            apply: { controller.setZoom($0) }
        )
    }

    private var bottomBar: some View {
        HStack {
            GalleryButton(
                thumbnail: store.todaysPendingPhotos().last.flatMap { UIImage(data: $0.imageData) },
                count: store.todaysPendingPhotos().count,
                action: { showingGallery = true }
            )
            .frame(maxWidth: .infinity)

            CaptureButton(action: capture)

            flipButton
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, Space.gutter)
    }

    private var flipButton: some View {
        Button(action: { controller.switchCamera() }) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Theme.textSecondary(scheme))
                .frame(width: 52, height: 52)
                .background(Theme.surface2(scheme), in: Circle())
                .overlay(
                    Circle().stroke(Theme.hairline(scheme), lineWidth: Space.hairline)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(controller.position == .back ? "Switch to front camera" : "Switch to back camera")
    }

    private var dismissButton: some View {
        Button(action: { dismiss() }) {
            Image(systemName: "chevron.down")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.15), lineWidth: 0.5))
        }
        .buttonStyle(.plain)
    }

    private var preview: some View {
        ZStack {
            Rectangle()
                .fill(Theme.surface2(scheme))
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if controller.isSimulator {
                simulatorPlaceholder
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let img = controller.previewImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
            } else {
                ProgressView()
                    .tint(Theme.accent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            Color.white
                .opacity(flashOpacity)
                .allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 55, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 55, style: .continuous)
                .stroke(Color.black, lineWidth: 4)
        )
        .overlay {
            if controller.gridEnabled {
                GridOverlay()
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .bottom) {
            Text(controller.filter.label)
                .font(DJFont.control)
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(.black.opacity(0.55), in: Capsule())
                .padding(.bottom, 14)
                .opacity(showingFilterLabel ? 1 : 0)
                .allowsHitTesting(false)
        }
        .overlay {
            if let c = countdown {
                Text("\(c)")
                    .font(.system(size: 96, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.6), radius: 12, y: 2)
                    .transition(.opacity.combined(with: .scale))
                    .id(c)
            }
        }
    }

    private var simulatorPlaceholder: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x2A3948), Color(hex: 0x7FA5C4)],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            VStack(spacing: 8) {
                Image(systemName: "camera.viewfinder")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(.white.opacity(0.7))
                Text("Simulator preview")
                    .font(DJFont.meta)
                    .foregroundStyle(.white.opacity(0.7))
                Text(controller.filter.label)
                    .font(DJFont.control)
                    .foregroundStyle(.white)
            }
        }
    }

    private func capture() {
        if countdown != nil { return }
        let seconds = controller.timerMode.rawValue
        if seconds > 0 {
            runCountdown(from: seconds)
        } else {
            performShot()
        }
    }

    private func runCountdown(from seconds: Int) {
        countdown = seconds
        var remaining = seconds
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            remaining -= 1
            if remaining <= 0 {
                timer.invalidate()
                withAnimation(.easeOut(duration: 0.15)) { countdown = nil }
                performShot()
            } else {
                withAnimation(.easeInOut(duration: 0.15)) { countdown = remaining }
            }
        }
    }

    private func performShot() {
        Task {
            guard let data = await controller.performCapture() else { return }
            let photo = PendingPhoto(imageData: data, filter: controller.filter)
            store.addPendingPhoto(photo)
            lastCapturedId = photo.id
            withAnimation(.easeOut(duration: 0.08)) { flashOpacity = 0.6 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                withAnimation(.easeIn(duration: 0.25)) { flashOpacity = 0 }
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)

            if let onCapture {
                onCapture(photo)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                    dismiss()
                }
            }
        }
    }
}

struct CameraToggles: View {
    @ObservedObject var controller: CameraController

    var body: some View {
        VStack(spacing: 12) {
            toggle(
                icon: flashIcon,
                active: controller.flashMode == .on,
                action: { controller.cycleFlash() }
            )
            toggle(
                icon: timerIcon,
                active: controller.timerMode != .off,
                badge: controller.timerMode == .off ? nil : "\(controller.timerMode.rawValue)",
                action: { controller.cycleTimer() }
            )
            toggle(
                icon: "grid",
                active: controller.gridEnabled,
                action: { controller.toggleGrid() }
            )
        }
        .padding(.leading, 8)
    }

    private var flashIcon: String {
        controller.flashMode == .on ? "bolt.fill" : "bolt.slash"
    }

    private var timerIcon: String { "timer" }

    private func toggle(icon: String, active: Bool, badge: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .bottomTrailing) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(active ? Color.yellow : .white)
                    .frame(width: 36, height: 36)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay(Circle().stroke(.white.opacity(0.12), lineWidth: 0.5))
                if let badge {
                    Text(badge)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(3)
                        .background(Circle().fill(.yellow))
                        .offset(x: 3, y: 3)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

struct GridOverlay: View {
    var body: some View {
        GeometryReader { geo in
            Path { p in
                let w = geo.size.width
                let h = geo.size.height
                p.move(to: CGPoint(x: w / 3, y: 0));      p.addLine(to: CGPoint(x: w / 3, y: h))
                p.move(to: CGPoint(x: 2 * w / 3, y: 0));  p.addLine(to: CGPoint(x: 2 * w / 3, y: h))
                p.move(to: CGPoint(x: 0, y: h / 3));      p.addLine(to: CGPoint(x: w, y: h / 3))
                p.move(to: CGPoint(x: 0, y: 2 * h / 3));  p.addLine(to: CGPoint(x: w, y: 2 * h / 3))
            }
            .stroke(Color.white.opacity(0.35), lineWidth: 0.5)
        }
    }
}

struct GalleryButton: View {
    let thumbnail: UIImage?
    let count: Int
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.surface2(scheme))
                    .frame(width: 52, height: 52)
                    .overlay(
                        Group {
                            if let img = thumbnail {
                                Image(uiImage: img)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                Image(systemName: "photo.on.rectangle.angled")
                                    .font(.system(size: 20, weight: .regular))
                                    .foregroundStyle(Theme.textSecondary(scheme))
                            }
                        }
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Theme.hairline(scheme), lineWidth: Space.hairline)
                    )

                if count > 0 {
                    Text("\(count)")
                        .font(DJFont.meta)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .frame(minWidth: 20, minHeight: 20)
                        .background(Theme.accent, in: Capsule())
                        .offset(x: 8, y: -8)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(count == 0)
        .opacity(count == 0 ? 0.4 : 1)
        .accessibilityLabel("Today's photos")
    }
}

struct PendingGalleryView: View {
    let photos: [PendingPhoto]
    let onAddSelected: ([UUID]) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    @State private var selectedIds: Set<UUID> = []
    @State private var focusedId: UUID?

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.base(scheme).ignoresSafeArea()
                VStack(spacing: 12) {
                    ephemeralBanner
                        .padding(.horizontal, Space.gutter)
                        .padding(.top, 12)

                    if photos.isEmpty {
                        emptyState
                    } else {
                        bigPreview
                            .padding(.horizontal, Space.gutter)
                        thumbnailStrip
                            .padding(.bottom, 12)
                    }
                }
            }
            .navigationTitle("Today's Roll")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Theme.textSecondary(scheme))
                }
                ToolbarItem(placement: .confirmationAction) {
                    if !selectedIds.isEmpty {
                        Button {
                            let ordered = photos.map(\.id).filter { selectedIds.contains($0) }
                            onAddSelected(ordered)
                            dismiss()
                        } label: {
                            Text("Add (\(selectedIds.count))")
                                .font(DJFont.control)
                                .foregroundStyle(Theme.accent)
                        }
                    }
                }
            }
            .onAppear {
                if focusedId == nil { focusedId = photos.last?.id }
            }
        }
    }

    private var bigPreview: some View {
        ZStack {
            if let id = focusedId,
               let p = photos.first(where: { $0.id == id }),
               let img = UIImage(data: p.imageData) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
            } else {
                Rectangle().fill(Theme.surface2(scheme))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 55, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 55, style: .continuous)
                .stroke(Color.black, lineWidth: 4)
        )
        .overlay(alignment: .topTrailing) {
            if let id = focusedId {
                let selected = selectedIds.contains(id)
                Button(action: { toggle(id) }) {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 28))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(
                            selected ? Color.white : Color.white.opacity(0.95),
                            selected ? Theme.accent : Color.black.opacity(0.4)
                        )
                        .padding(16)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var thumbnailStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 8) {
                ForEach(photos) { p in
                    thumbnail(p)
                        .id(p.id)
                }
            }
            .scrollTargetLayout()
            .padding(.horizontal, Space.gutter)
        }
        .scrollTargetBehavior(.viewAligned)
        .scrollPosition(id: $focusedId, anchor: .center)
        .frame(height: 84)
    }

    private func thumbnail(_ p: PendingPhoto) -> some View {
        let isFocused = focusedId == p.id
        let isSelected = selectedIds.contains(p.id)
        return Button(action: {
            withAnimation(.easeInOut(duration: 0.2)) { focusedId = p.id }
        }) {
            ZStack(alignment: .topTrailing) {
                if let img = UIImage(data: p.imageData) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 72, height: 72)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Theme.surface2(scheme))
                        .frame(width: 72, height: 72)
                }
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 15))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, Theme.accent)
                        .padding(3)
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(isFocused ? Theme.accent : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private var ephemeralBanner: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "hourglass")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 28, height: 28)
                .background(Theme.accent.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text("Clears at midnight")
                    .font(DJFont.control)
                    .foregroundStyle(Theme.textPrimary(scheme))
                Text(subtitleText)
                    .font(DJFont.meta)
                    .foregroundStyle(Theme.textSecondary(scheme))
            }
            Spacer()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .fill(Theme.surface2(scheme))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                .stroke(Theme.hairline(scheme), lineWidth: Space.hairline)
        )
    }

    private var subtitleText: String {
        let remaining = timeUntilMidnight()
        return "These photos won't carry over — save them to a jar before \(remaining) from now."
    }

    private func timeUntilMidnight() -> String {
        let cal = Calendar.current
        let now = Date()
        guard let midnight = cal.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 0),
            matchingPolicy: .strict
        ) else { return "midnight" }
        let comps = cal.dateComponents([.hour, .minute], from: now, to: midnight)
        let h = comps.hour ?? 0
        let m = comps.minute ?? 0
        if h > 0 { return "\(h)h \(m)m" }
        return "\(m)m"
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Spacer()
            Image(systemName: "tray")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Theme.textMuted(scheme))
            Text("No photos yet today")
                .font(DJFont.control)
                .foregroundStyle(Theme.textSecondary(scheme))
            Text("Anything you snap will live here until midnight.")
                .font(DJFont.meta)
                .foregroundStyle(Theme.textMuted(scheme))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            Spacer()
        }
    }

    private func toggle(_ id: UUID) {
        if selectedIds.contains(id) { selectedIds.remove(id) } else { selectedIds.insert(id) }
    }
}

struct FilterWheel: View {
    @Binding var selected: PhotoFilter
    @Environment(\.colorScheme) private var scheme

    private let itemHeight: CGFloat = 22
    private let repetitions = 200

    private var filters: [PhotoFilter] { PhotoFilter.allCases }
    private var count: Int { filters.count }
    private var totalItems: Int { count * repetitions }
    private var baseRep: Int { repetitions / 2 }

    @State private var scrollIndex: Int?

    var body: some View {
        GeometryReader { geo in
            let padY = max(0, (geo.size.height - itemHeight) / 2)
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    ForEach(0..<totalItems, id: \.self) { i in
                        let f = filters[i % count]
                        tick(active: f == selected)
                            .frame(height: itemHeight)
                            .id(i)
                    }
                }
                .scrollTargetLayout()
                .padding(.vertical, padY)
            }
            .scrollTargetBehavior(
                CenterSnapBehavior(itemHeight: itemHeight, count: totalItems)
            )
            .scrollPosition(id: $scrollIndex, anchor: .center)
            .onAppear {
                if scrollIndex == nil {
                    scrollIndex = baseRep * count + (filters.firstIndex(of: selected) ?? 0)
                }
            }
            .onChange(of: scrollIndex) { _, new in
                guard let i = new else { return }
                let f = filters[((i % count) + count) % count]
                if f != selected { selected = f }
            }
            .onChange(of: selected) { _, new in
                let newIdx = filters.firstIndex(of: new) ?? 0
                let current = scrollIndex ?? (baseRep * count)
                let currentRep = current / count
                let candidates = [
                    (currentRep - 1) * count + newIdx,
                    currentRep * count + newIdx,
                    (currentRep + 1) * count + newIdx
                ].filter { $0 >= 0 && $0 < totalItems }
                if let best = candidates.min(by: { abs($0 - current) < abs($1 - current) }),
                   best != current {
                    scrollIndex = best
                }
            }
            .mask(
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0),
                        .init(color: .black, location: 0.2),
                        .init(color: .black, location: 0.8),
                        .init(color: .clear, location: 1)
                    ],
                    startPoint: .top, endPoint: .bottom
                )
            )
        }
    }

    private func tick(active: Bool) -> some View {
        HStack {
            Spacer(minLength: 0)
            Capsule()
                .fill(active ? Theme.accent : Theme.textMuted(scheme).opacity(0.55))
                .frame(width: active ? 22 : 12, height: 2)
                .padding(.trailing, 10)
        }
        .contentShape(Rectangle())
    }
}

struct CenterSnapBehavior: ScrollTargetBehavior {
    let itemHeight: CGFloat
    let count: Int

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        let raw = target.rect.origin.y / itemHeight
        let idx = raw.rounded()
        let clamped = max(0, min(CGFloat(count - 1), idx))
        target.rect.origin.y = clamped * itemHeight
    }
}

struct CaptureButton: View {
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme
    @State private var pressed = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .stroke(Theme.textSecondary(scheme), lineWidth: 3)
                    .frame(width: 72, height: 72)
                Circle()
                    .fill(Theme.accent)
                    .frame(width: 58, height: 58)
                    .scaleEffect(pressed ? 0.9 : 1)
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in withAnimation(.easeInOut(duration: 0.08)) { pressed = true } }
                .onEnded { _ in withAnimation(.easeInOut(duration: 0.12)) { pressed = false } }
        )
        .accessibilityLabel("Capture")
    }
}
