# DayJar file map

Paths are relative to `DayJar/DayJar/`. Line counts are approximate; rerun
`scripts/project_map.sh` for current numbers.

## App
- `App/DayJarApp.swift` (40): `@main`; creates the store, injects it, applies
  appearance + tint, and calls `cleanupStalePhotos()` on launch and when the
  scene becomes active. Also defines `Appearance` (system/light/dark).

## Model
- `Model/Models.swift` (71): `Scale`, `Moment`, `JournalThread`.
- `Model/PhotoModels.swift` (200): `PhotoFilter` (Core Image recipes + private
  helpers like `warm`, `bloom`, `vignette`, teal/orange split tone) and `PendingPhoto`.

## Store
- `Store/Store.swift` (123): `MomentStore`: state, filtering by scale, CRUD,
  voice-file helpers, pending-photo helpers, `dateLine()` header text.
- `Store/SampleData.swift` (42): seeds 3 threads and 9 moments relative to "now".
- `Store/VoiceRecorder.swift` (100): AVAudioRecorder wrapper (record/stop, duration).
- `Store/AudioPlayer.swift` (90): AVAudioPlayer wrapper with progress for the detail view.

## DesignSystem
- `DesignSystem/Theme.swift` (54): scheme-aware colors (`base`, `surface1/2`,
  `textPrimary/Secondary/Muted`, `hairline`, `jarOutline`, `destructive`),
  `Theme.accent` from the asset catalog, `Color(hex:)`.
- `DesignSystem/Spacing.swift` (15): `Space` (unit 4, gutter 16, …), `Radius`.
- `DesignSystem/Typography.swift` (9): `DJFont` (title, body, peek, meta, control).

## Views/Home
- `HomeView.swift` (282): root screen; "lid" header (thread/scale/date, search,
  settings) and "jar" body; owns every top-level sheet and navigation destination.
- `ThreadCanvasView.swift` (219): lays moments out along a curved `ThreadPath`;
  `MomentWheel` component; selection + expand callbacks.
- `ThreadDropdown.swift` (84): thread picker with counts + "new thread" sheet.
- `ScaleDropdown.swift` (40): Day/Month/Year picker.
- `SearchView.swift` (55): text search across moments.
- `JarBackground.swift` (21): jar-shaped background.

## Views/Capture
- `CaptureSheet.swift` (519): compose a moment. Modes camera / mic ("Voice") /
  maps ("Place"); selected photo thumbnails, voice chip, today's photo grid,
  discard confirmation, `saveMoment()`.

## Views/Camera
- `CameraCaptureView.swift` (732): full-screen camera UI. Also contains
  `CameraToggles`, `GridOverlay`, `GalleryButton`, `PendingGalleryView`,
  `FilterWheel` (+ `CenterSnapBehavior`), `CaptureButton`.
- `CameraController.swift` (311): AVCaptureSession, live filtered preview via
  video data output, photo capture, zoom. On the simulator it uses
  `SyntheticCapture` to produce gradient demo images.
- `ZoomControl.swift` (151): zoom-level control.

## Views/Detail
- `MomentDetailView.swift` (432): read and edit one moment, rendered as blocks
  (text / photos / voice / location); edit toolbar (bold, italic, bullet); delete.
- `RichTextEditor.swift` (239): `UIViewRepresentable` UITextView,
  `RichTextController`, `RichTextMarkdown` (markdown ⇄ NSAttributedString
  round-trip for bold/italic), `EditorFonts`.

## Views/Settings
- `SettingsView.swift` (68): appearance picker.

## Views/Components
- `MomentCard.swift` (116): card for a moment in lists/search.
- `PeekView.swift` (167): small preview bubble next to a canvas node.
- `NodeView.swift` (36): dot on the thread line.
- `AddNodeButton.swift` (39), `FloatingCameraButton.swift` (39), `JarMark.swift` (35).

## Resources and project
- `Resources/Assets.xcassets`: `AccentColor`, `cameraButton`, `AppIcon`.
- `../DayJar.xcodeproj/project.pbxproj`: single app target `DayJar`; iOS 17.0;
  Swift 5; generated Info.plist with camera/mic/location/photo-library usage strings.
