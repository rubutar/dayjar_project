---
name: dayjar-project-map
description: Orientation map for the DayJar iOS app (SwiftUI journaling app, "moments" on "threads" inside a jar). Use before reading, changing, or reviewing any code in this repo — to find where a feature lives, how state flows through MomentStore, which screen presents which, and the project's known gotchas (manual Xcode file registration, in-memory-only data, pending-photo lifetime).
---

# DayJar project map

DayJar is a single-target SwiftUI iOS app (iOS 17+, iPhone + iPad, bundle id
`com.dayjar.app`, no third-party packages). Users capture **moments** (text,
photos, voice, place) into **threads** and browse them on a jar-shaped
timeline at a Day / Month / Year **scale**.

## How to get oriented (do this in order)

1. **Refresh the file map** — run `bash .claude/skills/dayjar-project-map/scripts/project_map.sh`
   from the repo root. It lists every Swift file with line counts and the types it
   declares, so you can spot new or moved files this skill doesn't know about yet.
2. **Read the core in this order** (about 300 lines total, gives you the whole data model):
   `App/DayJarApp.swift` → `Model/Models.swift` → `Store/Store.swift` → `Store/SampleData.swift`.
3. **Pick the feature area** from the table below and read only those files.
4. **Check the details you need** in `references/`:
   - `references/architecture.md`: layers, state flow, the navigation graph, persistence
   - `references/file-map.md`: what every file does, grouped by feature
   - `references/gotchas.md`: traps to know before you edit or build

All source paths below are relative to `DayJar/DayJar/`.

## Folder layout

```
DayJar/
├── DayJar.xcodeproj/          # classic groups: new files must be added to project.pbxproj
└── DayJar/
    ├── App/                   # @main entry, Appearance enum
    ├── Model/                 # value types: Moment, JournalThread, Scale, PhotoFilter, PendingPhoto
    ├── Store/                 # MomentStore (single source of truth), audio record/play, sample seed
    ├── DesignSystem/          # Theme colors, Space/Radius tokens, DJFont
    ├── Views/
    │   ├── Home/              # main jar screen, thread canvas, dropdowns, search
    │   ├── Capture/           # CaptureSheet: compose a new moment
    │   ├── Camera/            # full-screen camera, filters, zoom, AVFoundation controller
    │   ├── Detail/            # MomentDetailView + UIKit rich-text editor
    │   ├── Settings/          # appearance picker
    │   └── Components/        # reusable pieces: MomentCard, NodeView, PeekView, buttons
    └── Resources/             # Assets.xcassets (AccentColor, cameraButton, AppIcon)
```

## Where features live

| You want to change…                    | Start here |
|----------------------------------------|------------|
| Data shape of a moment or thread       | `Model/Models.swift` |
| Filtering, thread switching, add/edit/delete | `Store/Store.swift` (`MomentStore`) |
| Main screen layout (lid + jar)         | `Views/Home/HomeView.swift` |
| Timeline drawing, node positions       | `Views/Home/ThreadCanvasView.swift` (`ThreadPath`, `MomentWheel`) |
| Creating a moment (text/voice/place/photos) | `Views/Capture/CaptureSheet.swift` |
| Camera, capture button, filter wheel   | `Views/Camera/CameraCaptureView.swift`, `CameraController.swift` |
| Photo look/filters                     | `Model/PhotoModels.swift` (`PhotoFilter.apply`) |
| Viewing or editing a moment            | `Views/Detail/MomentDetailView.swift`, `RichTextEditor.swift` |
| Voice recording / playback             | `Store/VoiceRecorder.swift`, `Store/AudioPlayer.swift` |
| Colors, spacing, fonts                 | `DesignSystem/*.swift` |
| Light/dark override                    | `App/DayJarApp.swift` (`Appearance`), `Views/Settings/SettingsView.swift` |
| Permissions text (camera/mic/location/photos) | `INFOPLIST_KEY_*` build settings in `project.pbxproj` |

## Conventions to follow

- One `MomentStore` is injected at the root with `.environmentObject`; views read
  it with `@EnvironmentObject var store: MomentStore`. Don't create a second store.
- Per-screen controllers (`VoiceRecorder`, `AudioPlayer`, `CameraController`,
  `RichTextController`) are `ObservableObject`s owned via `@StateObject`.
- Colors come from `Theme.xxx(scheme)` with `@Environment(\.colorScheme) var scheme`.
  Don't hard-code hex values in views; add a token to `Theme` instead.
- Use `Space`, `Radius`, `DJFont` tokens for spacing, corners, and type.
- Presentation is local `@State` booleans on the presenting view (`showX`) driving
  `.sheet` / `.fullScreenCover` / `.navigationDestination`.
- Files use `// MARK: -` sections. Previews use `#Preview`.

## Keeping this skill current

When you add, move, or remove a file or screen, update `references/file-map.md`
(and `architecture.md` if navigation or state flow changed) in the same commit.
