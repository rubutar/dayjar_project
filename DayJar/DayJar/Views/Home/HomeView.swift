import SwiftUI

struct HomeView: View {
    @EnvironmentObject var store: MomentStore
    @Environment(\.colorScheme) private var scheme

    @State private var showCapture = false
    @State private var showCamera = false
    @State private var showThreadDropdown = false
    @State private var showScaleDropdown = false
    @State private var showSettings = false
    @State private var showSearch = false
    @State private var selectedMoment: Moment?
    @State private var preselectedPhotoIds: [UUID] = []

    private let jarCornerRadius: CGFloat = 55

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundGradient
                    .ignoresSafeArea()

                VStack(spacing: 14) {
                    lidSection
                    jarSection
                        .ignoresSafeArea(edges: [.horizontal, .bottom])
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showCapture, onDismiss: { preselectedPhotoIds = [] }) {
                CaptureSheet(mode: .camera, preSelectedPhotoIds: preselectedPhotoIds)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraCaptureView(
                    onAddSelected: { ids in
                        preselectedPhotoIds = ids
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            showCapture = true
                        }
                    }
                )
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .navigationDestination(isPresented: $showSearch) {
                SearchView()
            }
            .navigationDestination(item: $selectedMoment) { moment in
                MomentDetailView(moment: moment)
            }
        }
    }

    // MARK: - Background

    private var backgroundGradient: some View {
        ZStack {
            Theme.base(scheme)
            LinearGradient(
                colors: [
                    Theme.accent.opacity(scheme == .dark ? 0.28 : 0.22),
                    Theme.accent.opacity(scheme == .dark ? 0.10 : 0.08),
                    Theme.base(scheme).opacity(0)
                ],
                startPoint: .top,
                endPoint: .center
            )
        }
    }

    // MARK: - Lid

    private var lidSection: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(yearString)
                        .font(.system(size: 34, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary(scheme))
                    Text(subtitleDateString)
                        .font(DJFont.meta)
                        .foregroundStyle(Theme.textSecondary(scheme))
                }
                Spacer()
                HStack(spacing: 6) {
                    lidIconButton(system: "magnifyingglass",
                                  label: "Search") { showSearch = true }
                    lidIconButton(system: "gearshape",
                                  label: "Settings") { showSettings = true }
                }
            }
            segmentedDropdowns
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }

    private func lidIconButton(system: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.textPrimary(scheme))
                .frame(width: 40, height: 40)
                .background(.ultraThinMaterial, in: Circle())
                .overlay(
                    Circle().stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.35), Color.white.opacity(0.05)],
                            startPoint: .top, endPoint: .bottom
                        ),
                        lineWidth: 0.6
                    )
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private var segmentedDropdowns: some View {
        HStack(spacing: 0) {
            Button(action: { showThreadDropdown.toggle() }) {
                HStack(spacing: 6) {
                    Text(store.currentThread?.name ?? "Thread")
                        .font(DJFont.control)
                        .foregroundStyle(Theme.textPrimary(scheme))
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.textMuted(scheme))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showThreadDropdown, arrowEdge: .top) {
                ThreadDropdown(isPresented: $showThreadDropdown)
                    .presentationCompactAdaptation(.popover)
            }

            Rectangle()
                .fill(Theme.hairline(scheme))
                .frame(width: 0.5, height: 22)

            Button(action: { showScaleDropdown.toggle() }) {
                HStack(spacing: 6) {
                    Text(store.scale.label)
                        .font(DJFont.control)
                        .foregroundStyle(Theme.textPrimary(scheme))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.textMuted(scheme))
                }
                .frame(width: 110)
                .frame(height: 40)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showScaleDropdown, arrowEdge: .top) {
                ScaleDropdown(isPresented: $showScaleDropdown)
                    .presentationCompactAdaptation(.popover)
            }
        }
        .background(
            Capsule(style: .continuous).fill(.ultraThinMaterial)
        )
        .overlay(
            Capsule(style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.35), Color.white.opacity(0.06)],
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: 0.6
                )
        )
    }

    // MARK: - Jar

    private var jarSection: some View {
        ZStack {
            jarBackground

            if store.momentsForCurrentScale().isEmpty {
                emptyState
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ThreadCanvasView(
                    moments: store.momentsForCurrentScale(),
                    onTapMoment: { selectedMoment = $0 },
                    onTapAdd: { showCapture = true }
                )
            }

            FloatingCameraButton(
                pendingCount: store.todaysPendingPhotos().count,
                action: { showCamera = true }
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .padding(.trailing, 20)
            .padding(.bottom, 22)
        }
        .clipShape(RoundedRectangle(cornerRadius: jarCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: jarCornerRadius, style: .continuous)
                .stroke(Color.black, lineWidth: 4)
                .mask(
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black.opacity(0.4), location: 0.12),
                            .init(color: .black, location: 0.28)
                        ],
                        startPoint: .top, endPoint: .bottom
                    )
                )
        )
    }

    private var jarBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Theme.surface1(scheme).opacity(scheme == .dark ? 0.85 : 0.95),
                    Theme.surface2(scheme).opacity(scheme == .dark ? 0.75 : 0.90)
                ],
                startPoint: .top, endPoint: .bottom
            )

            LinearGradient(
                colors: [
                    Color.white.opacity(scheme == .dark ? 0.10 : 0.35),
                    Color.white.opacity(0)
                ],
                startPoint: .top, endPoint: .center
            )
            .blendMode(.plusLighter)
            .opacity(0.6)
        }
        .background(.ultraThinMaterial)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            AddNodeButton(action: { showCapture = true })
            Text("Drop the first thing in")
                .font(DJFont.meta)
                .foregroundStyle(Theme.textMuted(scheme))
            Spacer()
        }
    }

    // MARK: - Date helpers

    private var yearString: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy"
        return f.string(from: store.referenceDate)
    }

    private var subtitleDateString: String {
        let f = DateFormatter()
        switch store.scale {
        case .day:   f.dateFormat = "EEEE, d MMMM"
        case .month: f.dateFormat = "MMMM"
        case .year:  return "The year so far"
        }
        return f.string(from: store.referenceDate)
    }
}

#Preview {
    HomeView()
        .environmentObject(MomentStore.sample())
        .preferredColorScheme(.dark)
}
