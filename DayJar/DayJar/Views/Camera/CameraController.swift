import Foundation
import AVFoundation
import CoreImage
import UIKit
import Combine

@MainActor
final class CameraController: NSObject, ObservableObject {
    @Published var previewImage: UIImage?
    @Published var isAuthorized = false
    @Published var isSimulator: Bool = {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }()
    @Published var filter: PhotoFilter = .tender
    @Published var position: AVCaptureDevice.Position = .back

    @Published var zoom: CGFloat = 1
    @Published var minZoom: CGFloat = 1
    @Published var maxZoom: CGFloat = 5
    @Published var availableStops: [CGFloat] = [1, 2]

    enum FlashMode { case off, on }
    enum TimerMode: Int, CaseIterable { case off = 0, three = 3, ten = 10 }

    @Published var flashMode: FlashMode = .off
    @Published var timerMode: TimerMode = .off
    @Published var gridEnabled: Bool = false

    private let session = AVCaptureSession()
    private let videoQueue = DispatchQueue(label: "dayjar.camera.video")
    private let context = CIContext(options: [.useSoftwareRenderer: false])
    private var videoOutput: AVCaptureVideoDataOutput?
    private let photoOutput = AVCapturePhotoOutput()
    private var photoDelegate: PhotoCaptureDelegate?
    private var currentInput: AVCaptureDeviceInput?
    private var lastCIImage: CIImage?
    private var zoomMultiplier: CGFloat = 1  // displayed * multiplier = videoZoomFactor

    override init() {
        super.init()
    }

    func start() {
        #if targetEnvironment(simulator)
        return
        #else
        Task { await requestAndConfigure() }
        #endif
    }

    func stop() {
        videoQueue.async { [weak self] in
            self?.session.stopRunning()
        }
    }

    private func requestAndConfigure() async {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            isAuthorized = true
        case .notDetermined:
            isAuthorized = await AVCaptureDevice.requestAccess(for: .video)
        default:
            isAuthorized = false
        }
        guard isAuthorized else { return }
        configure()
    }

    private func bestDevice(for position: AVCaptureDevice.Position) -> AVCaptureDevice? {
        if let d = AVCaptureDevice.default(.builtInTripleCamera, for: .video, position: position) { return d }
        if let d = AVCaptureDevice.default(.builtInDualWideCamera, for: .video, position: position) { return d }
        if let d = AVCaptureDevice.default(.builtInDualCamera, for: .video, position: position) { return d }
        return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
    }

    private func configure() {
        videoQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            self.session.sessionPreset = .photo

            guard let device = self.bestDevice(for: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input) else {
                self.session.commitConfiguration()
                return
            }
            self.session.addInput(input)
            self.currentInput = input

            let out = AVCaptureVideoDataOutput()
            out.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            out.setSampleBufferDelegate(self, queue: self.videoQueue)
            if self.session.canAddOutput(out) {
                self.session.addOutput(out)
                self.videoOutput = out
            }

            if self.session.canAddOutput(self.photoOutput) {
                self.session.addOutput(self.photoOutput)
                self.photoOutput.maxPhotoQualityPrioritization = .quality
                if #available(iOS 16.0, *) {
                    self.photoOutput.maxPhotoDimensions = device.activeFormat.supportedMaxPhotoDimensions.last ?? .init(width: 4032, height: 3024)
                }
            }

            self.session.commitConfiguration()
            self.applyZoomCapabilities(for: device)
            self.session.startRunning()
        }
    }

    func switchCamera() {
        #if targetEnvironment(simulator)
        position = position == .back ? .front : .back
        return
        #else
        let target: AVCaptureDevice.Position = position == .back ? .front : .back
        videoQueue.async { [weak self] in
            guard let self else { return }
            self.session.beginConfiguration()
            if let cur = self.currentInput { self.session.removeInput(cur) }
            guard let device = self.bestDevice(for: target),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input) else {
                self.session.commitConfiguration()
                return
            }
            self.session.addInput(input)
            self.currentInput = input
            self.session.commitConfiguration()
            self.applyZoomCapabilities(for: device)
            Task { @MainActor in self.position = target }
        }
        #endif
    }

    private func applyZoomCapabilities(for device: AVCaptureDevice) {
        let hasUltraWide = device.constituentDevices.contains { $0.deviceType == .builtInUltraWideCamera }
        let multiplier: CGFloat = hasUltraWide ? 2 : 1

        let stops: [CGFloat] = hasUltraWide ? [0.5, 1, 2] : [1, 2]
        let displayMin = CGFloat(device.minAvailableVideoZoomFactor) / multiplier
        let displayMax = min(CGFloat(device.maxAvailableVideoZoomFactor) / multiplier, 15)

        Task { @MainActor in
            self.zoomMultiplier = multiplier
            self.availableStops = stops
            self.minZoom = displayMin
            self.maxZoom = displayMax
            self.setZoom(max(1, displayMin))
        }
    }

    func setZoom(_ displayed: CGFloat) {
        let clamped = max(minZoom, min(maxZoom, displayed))
        zoom = clamped
        #if !targetEnvironment(simulator)
        let factor = clamped * zoomMultiplier
        videoQueue.async { [weak self] in
            guard let self, let device = self.currentInput?.device else { return }
            do {
                try device.lockForConfiguration()
                device.videoZoomFactor = max(device.minAvailableVideoZoomFactor,
                                             min(device.maxAvailableVideoZoomFactor, factor))
                device.unlockForConfiguration()
            } catch {}
        }
        #endif
    }

    /// Captures the current filtered preview frame as a JPEG.
    func capture() -> Data? {
        #if targetEnvironment(simulator)
        return SyntheticCapture.make(filter: filter)
        #else
        guard let ci = lastCIImage else { return nil }
        let filtered = filter.apply(to: ci)
        guard let cg = context.createCGImage(filtered, from: filtered.extent) else { return nil }
        return UIImage(cgImage: cg).jpegData(compressionQuality: 0.85)
        #endif
    }

    /// Captures a full-resolution photo via AVCapturePhotoOutput, applies the current filter,
    /// and returns JPEG data. Falls back to preview-frame capture in the simulator.
    func performCapture() async -> Data? {
        #if targetEnvironment(simulator)
        return SyntheticCapture.make(filter: filter)
        #else
        let settings = AVCapturePhotoSettings()
        settings.flashMode = flashMode == .on ? .on : .off
        settings.photoQualityPrioritization = .quality
        if #available(iOS 16.0, *) {
            settings.maxPhotoDimensions = photoOutput.maxPhotoDimensions
        }

        let currentPosition = position
        let currentFilter = filter
        let ctx = context

        return await withCheckedContinuation { (cont: CheckedContinuation<Data?, Never>) in
            let delegate = PhotoCaptureDelegate { photo in
                guard let raw = photo.fileDataRepresentation(),
                      let uiImage = UIImage(data: raw),
                      let cg = uiImage.cgImage else {
                    cont.resume(returning: nil); return
                }
                let orientation: CGImagePropertyOrientation = currentPosition == .front ? .leftMirrored : .right
                let ci = CIImage(cgImage: cg).oriented(orientation)
                let filtered = currentFilter.apply(to: ci)
                guard let outCG = ctx.createCGImage(filtered, from: filtered.extent) else {
                    cont.resume(returning: nil); return
                }
                cont.resume(returning: UIImage(cgImage: outCG).jpegData(compressionQuality: 0.95))
            }
            self.photoDelegate = delegate
            self.photoOutput.capturePhoto(with: settings, delegate: delegate)
        }
        #endif
    }

    func cycleFlash() {
        flashMode = flashMode == .off ? .on : .off
    }

    func cycleTimer() {
        switch timerMode {
        case .off: timerMode = .three
        case .three: timerMode = .ten
        case .ten: timerMode = .off
        }
    }

    func toggleGrid() {
        gridEnabled.toggle()
    }
}

extension CameraController: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(_ output: AVCaptureOutput,
                                    didOutput sampleBuffer: CMSampleBuffer,
                                    from connection: AVCaptureConnection) {
        guard let pb = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let ci = CIImage(cvPixelBuffer: pb)
        Task { @MainActor in
            let orientation: CGImagePropertyOrientation = self.position == .front ? .leftMirrored : .right
            let raw = ci.oriented(orientation)
            self.lastCIImage = raw
            let out = self.filter.apply(to: raw)
            if let cg = self.context.createCGImage(out, from: out.extent) {
                self.previewImage = UIImage(cgImage: cg)
            }
        }
    }
}

private final class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate {
    private let completion: (AVCapturePhoto) -> Void

    init(completion: @escaping (AVCapturePhoto) -> Void) {
        self.completion = completion
    }

    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        completion(photo)
    }
}

enum SyntheticCapture {
    static func make(filter: PhotoFilter) -> Data? {
        let size = CGSize(width: 900, height: 1200)
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image { ctx in
            let colors: [UIColor] = [
                UIColor(red: 0.25, green: 0.31, blue: 0.4, alpha: 1),
                UIColor(red: 0.5, green: 0.65, blue: 0.77, alpha: 1),
            ]
            let cs = CGColorSpaceCreateDeviceRGB()
            let cgColors = colors.map(\.cgColor) as CFArray
            let grad = CGGradient(colorsSpace: cs, colors: cgColors, locations: [0, 1])!
            ctx.cgContext.drawLinearGradient(grad,
                                             start: .zero,
                                             end: CGPoint(x: size.width, y: size.height),
                                             options: [])
            let label = "\(filter.label) · demo"
            let attrs: [NSAttributedString.Key: Any] = [
                .foregroundColor: UIColor.white.withAlphaComponent(0.85),
                .font: UIFont.systemFont(ofSize: 42, weight: .medium)
            ]
            let ns = label as NSString
            let s = ns.size(withAttributes: attrs)
            ns.draw(at: CGPoint(x: (size.width - s.width) / 2, y: (size.height - s.height) / 2),
                    withAttributes: attrs)
        }
        guard let ci = CIImage(image: img) else { return img.jpegData(compressionQuality: 0.85) }
        let filtered = filter.apply(to: ci)
        let ctx = CIContext()
        if let cg = ctx.createCGImage(filtered, from: filtered.extent) {
            return UIImage(cgImage: cg).jpegData(compressionQuality: 0.85)
        }
        return img.jpegData(compressionQuality: 0.85)
    }
}
