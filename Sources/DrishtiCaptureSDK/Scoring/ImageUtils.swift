import Foundation
import CoreVideo
import CoreGraphics

#if canImport(UIKit)
import UIKit
#endif

/// Swift port of sdk-core/src/utils/imageUtils.ts. Plain arithmetic over a
/// grayscale buffer - no Accelerate/vImage dependency, so it stays trivial
/// to diff against the TypeScript reference implementation.
enum ImageUtils {

    /// Converts a BGRA8 CVPixelBuffer (the common AVFoundation capture format)
    /// to a grayscale Float buffer using Rec. 601 luma weights.
    static func toGrayscale(pixelBuffer: CVPixelBuffer) -> (gray: [Float], width: Int, height: Int) {
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
        guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else {
            return ([], width, height)
        }
        let buffer = base.assumingMemoryBound(to: UInt8.self)

        var gray = [Float](repeating: 0, count: width * height)
        for y in 0..<height {
            let rowStart = y * bytesPerRow
            for x in 0..<width {
                let offset = rowStart + x * 4
                let b = Float(buffer[offset])
                let g = Float(buffer[offset + 1])
                let r = Float(buffer[offset + 2])
                gray[y * width + x] = 0.299 * r + 0.587 * g + 0.114 * b
            }
        }
        return (gray, width, height)
    }

    #if canImport(UIKit)
    /// Convenience for scoring a still UIImage (e.g. a captured photo or gallery pick).
    static func toGrayscale(image: UIImage) -> (gray: [Float], width: Int, height: Int)? {
        guard let cgImage = image.cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: &pixels, width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: width * 4, space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var gray = [Float](repeating: 0, count: width * height)
        for i in 0..<(width * height) {
            let o = i * 4
            let r = Float(pixels[o])
            let g = Float(pixels[o + 1])
            let b = Float(pixels[o + 2])
            gray[i] = 0.299 * r + 0.587 * g + 0.114 * b
        }
        return (gray, width, height)
    }
    #endif

    static func mean(_ values: [Float]) -> Double {
        guard !values.isEmpty else { return 0 }
        return values.reduce(0.0) { $0 + Double($1) } / Double(values.count)
    }

    static func stdDev(_ values: [Float], mean precomputedMean: Double? = nil) -> Double {
        guard !values.isEmpty else { return 0 }
        let m = precomputedMean ?? mean(values)
        let sumSq = values.reduce(0.0) { $0 + pow(Double($1) - m, 2) }
        return (sumSq / Double(values.count)).squareRoot()
    }

    static func overexposedRatio(_ gray: [Float], threshold: Float = 250) -> Double {
        guard !gray.isEmpty else { return 0 }
        let count = gray.filter { $0 >= threshold }.count
        return Double(count) / Double(gray.count)
    }

    /// Variance-of-Laplacian sharpness metric - higher means sharper/less blurry.
    static func laplacianVariance(_ gray: [Float], width: Int, height: Int) -> Double {
        guard width >= 3, height >= 3 else { return 0 }
        var responses = [Float]()
        responses.reserveCapacity((width - 2) * (height - 2))
        for y in 1..<(height - 1) {
            for x in 1..<(width - 1) {
                let center = gray[y * width + x]
                let up = gray[(y - 1) * width + x]
                let down = gray[(y + 1) * width + x]
                let left = gray[y * width + (x - 1)]
                let right = gray[y * width + (x + 1)]
                responses.append(up + down + left + right - 4 * center)
            }
        }
        let sd = stdDev(responses)
        return sd * sd
    }

    static func clamp(_ value: Double, _ lo: Double, _ hi: Double) -> Double {
        max(lo, min(hi, value))
    }

    static func mapRange(_ value: Double, _ inMin: Double, _ inMax: Double, _ outMin: Double, _ outMax: Double) -> Double {
        guard inMax != inMin else { return outMax }
        let t = clamp((value - inMin) / (inMax - inMin), 0, 1)
        return outMin + t * (outMax - outMin)
    }
}
