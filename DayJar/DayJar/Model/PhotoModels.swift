import Foundation
import CoreImage
import CoreImage.CIFilterBuiltins

enum PhotoFilter: String, CaseIterable, Identifiable {
    case tender, nostalgia, melancholy, elated, serene, longing, hopeful, solemn, intimate, reverie
    var id: String { rawValue }

    var label: String {
        switch self {
        case .tender:     return "Tender"
        case .nostalgia:  return "Nostalgia"
        case .melancholy: return "Melancholy"
        case .elated:     return "Elated"
        case .serene:     return "Serene"
        case .longing:    return "Longing"
        case .hopeful:    return "Hopeful"
        case .solemn:     return "Solemn"
        case .intimate:   return "Intimate"
        case .reverie:    return "Reverie"
        }
    }

    func apply(to image: CIImage) -> CIImage {
        switch self {
        case .tender:
            var img = warm(image, temperature: 6800)
            img = shadowsHighlights(img, shadows: 0.55, highlights: -0.15)
            img = colorControls(img, saturation: 0.95, contrast: 0.95)
            img = bloom(img, radius: 1.8, intensity: 0.35)
            return img

        case .nostalgia:
            var img = fade(image)
            img = warm(img, temperature: 6600)
            img = colorControls(img, saturation: 0.85, contrast: 0.92)
            return img

        case .melancholy:
            var img = warm(image, temperature: 4700)
            img = colorControls(img, saturation: 0.7, contrast: 0.98)
            img = shadowsHighlights(img, shadows: 0.35, highlights: -0.1)
            return img

        case .elated:
            var img = warm(image, temperature: 6900)
            img = colorControls(img, saturation: 1.25, contrast: 1.1)
            img = bloom(img, radius: 2.2, intensity: 0.6)
            return img

        case .serene:
            var img = warm(image, temperature: 5000)
            img = fade(img)
            img = gaussianBlur(img, radius: 1.2)
            img = colorControls(img, saturation: 0.9, contrast: 0.95)
            return img

        case .longing:
            var img = warm(image, temperature: 5200)
            img = splitToneTealOrange(img)
            img = colorControls(img, saturation: 0.9, contrast: 1.08)
            img = vignette(img, radius: 1.4, intensity: 0.8)
            return img

        case .hopeful:
            var img = warm(image, temperature: 6700)
            img = exposure(img, ev: 0.35)
            img = shadowsHighlights(img, shadows: 0.6, highlights: -0.05)
            img = colorControls(img, saturation: 0.95, contrast: 0.92)
            return img

        case .solemn:
            var img = noir(image)
            img = warm(img, temperature: 4800)
            img = colorControls(img, saturation: 0.15, contrast: 1.12)
            return img

        case .intimate:
            var img = instant(image)
            img = vignette(img, radius: 1.6, intensity: 1.2)
            return img

        case .reverie:
            var img = bloom(image, radius: 3.5, intensity: 1.1)
            img = gaussianBlur(img, radius: 1.5)
            img = colorControls(img, saturation: 1.05, contrast: 0.95)
            return img
        }
    }

    // MARK: - Filter helpers

    private func warm(_ image: CIImage, temperature: CGFloat) -> CIImage {
        let f = CIFilter.temperatureAndTint()
        f.inputImage = image
        f.neutral = CIVector(x: temperature, y: 0)
        f.targetNeutral = CIVector(x: 6500, y: 0)
        return f.outputImage ?? image
    }

    private func colorControls(_ image: CIImage, saturation: CGFloat = 1, brightness: CGFloat = 0, contrast: CGFloat = 1) -> CIImage {
        let f = CIFilter.colorControls()
        f.inputImage = image
        f.saturation = Float(saturation)
        f.brightness = Float(brightness)
        f.contrast = Float(contrast)
        return f.outputImage ?? image
    }

    private func shadowsHighlights(_ image: CIImage, shadows: CGFloat, highlights: CGFloat) -> CIImage {
        let f = CIFilter.highlightShadowAdjust()
        f.inputImage = image
        f.shadowAmount = Float(shadows)
        f.highlightAmount = Float(highlights)
        return f.outputImage ?? image
    }

    private func exposure(_ image: CIImage, ev: CGFloat) -> CIImage {
        let f = CIFilter.exposureAdjust()
        f.inputImage = image
        f.ev = Float(ev)
        return f.outputImage ?? image
    }

    private func gaussianBlur(_ image: CIImage, radius: CGFloat) -> CIImage {
        let f = CIFilter.gaussianBlur()
        f.inputImage = image.clampedToExtent()
        f.radius = Float(radius)
        return (f.outputImage ?? image).cropped(to: image.extent)
    }

    private func bloom(_ image: CIImage, radius: CGFloat, intensity: CGFloat) -> CIImage {
        let f = CIFilter.bloom()
        f.inputImage = image
        f.radius = Float(radius)
        f.intensity = Float(intensity)
        return (f.outputImage ?? image).cropped(to: image.extent)
    }

    private func vignette(_ image: CIImage, radius: CGFloat, intensity: CGFloat) -> CIImage {
        let f = CIFilter.vignette()
        f.inputImage = image
        f.radius = Float(radius)
        f.intensity = Float(intensity)
        return f.outputImage ?? image
    }

    private func fade(_ image: CIImage) -> CIImage {
        let f = CIFilter.photoEffectFade()
        f.inputImage = image
        return f.outputImage ?? image
    }

    private func instant(_ image: CIImage) -> CIImage {
        let f = CIFilter.photoEffectInstant()
        f.inputImage = image
        return f.outputImage ?? image
    }

    private func noir(_ image: CIImage) -> CIImage {
        let f = CIFilter.photoEffectNoir()
        f.inputImage = image
        return f.outputImage ?? image
    }

    // Teal shadows / orange highlights via per-channel tone curves.
    private func splitToneTealOrange(_ image: CIImage) -> CIImage {
        let red = CIFilter.toneCurve()
        red.inputImage = image
        red.point0 = CGPoint(x: 0, y: 0.02)
        red.point1 = CGPoint(x: 0.25, y: 0.22)
        red.point2 = CGPoint(x: 0.5, y: 0.55)
        red.point3 = CGPoint(x: 0.75, y: 0.82)
        red.point4 = CGPoint(x: 1, y: 1)
        let r = red.outputImage ?? image

        let blue = CIFilter.toneCurve()
        blue.inputImage = r
        blue.point0 = CGPoint(x: 0, y: 0.08)
        blue.point1 = CGPoint(x: 0.25, y: 0.32)
        blue.point2 = CGPoint(x: 0.5, y: 0.5)
        blue.point3 = CGPoint(x: 0.75, y: 0.68)
        blue.point4 = CGPoint(x: 1, y: 0.9)
        return blue.outputImage ?? r
    }
}

struct PendingPhoto: Identifiable, Hashable {
    let id: UUID
    let imageData: Data
    let capturedAt: Date
    let filter: PhotoFilter

    init(id: UUID = UUID(), imageData: Data, capturedAt: Date = Date(), filter: PhotoFilter = .tender) {
        self.id = id
        self.imageData = imageData
        self.capturedAt = capturedAt
        self.filter = filter
    }
}
