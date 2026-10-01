# DayJar architecture

## Layers

```
DayJarApp (@main)
  └─ @StateObject MomentStore.sample()   ← single source of truth, seeded with SampleData
       └─ .environmentObject(store) → HomeView and everything below it
Model      plain value structs/enums (Moment, JournalThread, Scale, PhotoFilter, PendingPhoto)
Store      MomentStore (@MainActor ObservableObject) + VoiceRecorder, AudioPlayer
Views      SwiftUI screens; read/write the store via @EnvironmentObject
DesignSystem  Theme / Space / Radius / DJFont tokens
```

There is no networking, no persistence layer, no dependency-injection
container, and no view models beyond the store and a few per-screen controllers.

## Domain model

- **JournalThread**: a named collection (`"2026"`, `"Kopi season"`); has `order`.
- **Moment**: belongs to one thread (`threadId`). Optional `text` (inline
  markdown: `**bold**`, `_italic_`), `photoNames: [String]`, `voiceDuration` +
  `voiceFileName`, `location`, `mood`. `volume` is a rough "size" used for display.
- **Scale**: `.day / .month / .year`. Together with `referenceDate` it filters
  what the home canvas shows (`momentsForCurrentScale()`).
- **PendingPhoto**: a captured photo (JPEG `Data` + `PhotoFilter`) waiting in
  today's camera roll before it's attached to a moment.
- **PhotoFilter**: 10 mood-named Core Image recipes (`tender`, `nostalgia`, …).

## MomentStore state (`Store/Store.swift`)

| Property | Meaning |
|----------|---------|
| `threads`, `currentThreadId` | all threads + the selected one (`currentThread` falls back to the first) |
| `moments` | every moment across threads |
| `pendingPhotos` | today's captured photos; `cleanupStalePhotos()` drops older ones |
| `scale`, `referenceDate` | home timeline zoom level + anchor date |

Mutations: `add`, `update`, `delete`, `addThread(named:)`, `switchThread`,
`addPendingPhoto`, `removePendingPhoto`. Voice files are copied into
`Documents/VoiceNotes/<uuid>.m4a` via `MomentStore.storeVoiceNote(from:)`.

## Navigation graph

```
HomeView (NavigationStack, nav bar hidden)
├─ ThreadDropdown ──sheet──▶ new-thread form
├─ ScaleDropdown (inline overlay)
├─ ThreadCanvasView ─tap node─▶ navigationDestination(item:) ▶ MomentDetailView
│                                                  └─ edit mode uses RichTextEditor (UIKit)
├─ search ──navigationDestination──▶ SearchView
├─ settings ──sheet──▶ SettingsView (Appearance via @AppStorage("appearance"))
├─ add ──sheet (.medium/.large)──▶ CaptureSheet(mode:, preSelectedPhotoIds:)
│        ├─ fullScreenCover ▶ CameraCaptureView
│        └─ sheet ▶ pending-photo gallery
└─ FloatingCameraButton ──fullScreenCover──▶ CameraCaptureView(onAddSelected:)
         ├─ fullScreenCover ▶ PendingGalleryView
         └─ onAddSelected(ids) → Home waits 0.35s → opens CaptureSheet with those photos
```

## Capture → save flow

1. Camera (`CameraController`, AVFoundation) captures a frame, applies the
   selected `PhotoFilter`, and stores it with `store.addPendingPhoto`.
2. User picks pending photos and/or records voice (`VoiceRecorder`) / types text
   in `CaptureSheet`.
3. `CaptureSheet.saveMoment()` builds a `Moment` whose `photoNames` are the
   **pending photo UUID strings**, then calls `store.add`.
4. `MomentDetailView.image(for:)` resolves a photo name back through
   `store.pendingPhotos`.

## Persistence

Only these survive an app relaunch:
- `@AppStorage("appearance")`
- voice note files in `Documents/VoiceNotes/`

Threads, moments, and pending photos are in memory only; every launch reseeds
from `SampleData`.
