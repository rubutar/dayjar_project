# DayJar gotchas

1. **New files must be registered in Xcode.** The project uses classic
   `PBXGroup`s, not synchronized folders. A `.swift` file created on disk is not
   compiled until it has a `PBXFileReference`, a `PBXBuildFile`, an entry in its
   group, and an entry in the target's Sources build phase in
   `DayJar.xcodeproj/project.pbxproj`. `scripts/project_map.sh` flags mismatches.
   Prefer adding new types to an existing file when that's reasonable.

2. **No persistence.** Moments and threads live only in memory, and every launch
   reseeds `SampleData`. Don't assume edits survive a relaunch.

3. **Photos on saved moments expire.** `Moment.photoNames` holds `PendingPhoto`
   UUID strings, and the image bytes live only in `store.pendingPhotos`.
   `cleanupStalePhotos()` deletes photos not captured today, so photos on older
   moments stop resolving. Sample moments use names like `"photo.1"` that never
   resolve to an image (they render as placeholders).

4. **Simulator has no camera.** `CameraController` branches on
   `#if targetEnvironment(simulator)` and returns `SyntheticCapture` demo images.
   Test real capture, zoom, and torch on a device.

5. **Building needs macOS + Xcode.** This repo can't be compiled on Linux; when
   working in a Linux container, review changes by reading the code and say that
   you couldn't build. On a Mac:
   `xcodebuild -project DayJar/DayJar.xcodeproj -scheme DayJar -destination 'platform=iOS Simulator,name=iPhone 15' build`.
   There is no test target yet.

6. **Main-actor store.** `MomentStore` is `@MainActor`; mutate it from the main
   thread (camera/audio delegate callbacks must hop back to main).

7. **Rich text is a markdown subset.** Only `**bold**` and `_italic_` round-trip
   through `RichTextMarkdown`; other markdown is stripped or kept as plain text.

8. **Sheet chaining uses a delay.** Camera → CaptureSheet waits 0.35s after the
   full-screen cover dismisses before presenting the sheet. Keep that in mind if
   presentation glitches appear.

9. **`xcuserdata/` is committed** (user `rudi`). Avoid editing it; it's personal
   Xcode UI state.
