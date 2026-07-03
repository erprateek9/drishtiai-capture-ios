import Foundation
import CoreVideo

#if canImport(UIKit)
import UIKit
#endif

/// Swift port of sdk-core/src/scoring/scoringEngine.ts. Behaviour is kept
/// in lockstep with the TypeScript reference implementation and the
/// Kotlin port in sdk-android: same lenient decay bands, weights, and
/// black-frame hard gate. Mirror any threshold/weight tuning across all
/// three.
public enum ScoringEngine {

    private static let brightnessBand = 50.0
    private static let blurBandRatio = 0.6
    private static let overexposureBand = 0.3
    private static let contrastBandRatio = 0.8

    private static let weights: [String: Double] = [
        "brightness": 0.25,
        "blur": 0.30,
        "contrast": 0.15,
        "overexposure": 0.15,
        "objectPresence": 0.10,
        "stability": 0.05
    ]

    private static func scoreAboveThreshold(_ value: Double, _ threshold: Double, _ band: Double, floor: Double = 15) -> Double {
        value >= threshold ? 100 : ImageUtils.mapRange(value, max(0, threshold - band), threshold, floor, 100)
    }

    private static func scoreBelowThreshold(_ value: Double, _ threshold: Double, _ band: Double, floor: Double = 0) -> Double {
        value <= threshold ? 100 : ImageUtils.mapRange(value, threshold, threshold + band, 100, floor)
    }

    private static func scoreWithinRange(_ value: Double, _ lo: Double, _ hi: Double, _ band: Double, floor: Double = 10) -> Double {
        if value >= lo && value <= hi { return 100 }
        return value < lo
            ? ImageUtils.mapRange(value, lo - band, lo, floor, 100)
            : ImageUtils.mapRange(value, hi, hi + band, 100, floor)
    }

    private static func clampScore(_ score: Double) -> Int {
        Int(ImageUtils.clamp(score, 0, 100).rounded())
    }

    private static func score(gray: [Float], width: Int, height: Int, config: QualityConfig) -> QualityResult {
        let meanBrightness = ImageUtils.mean(gray)

        let blackFramePassed = meanBrightness >= config.blackFrameBrightnessThreshold
        let blackFrame = CheckResult(
            name: "blackFrame", score: blackFramePassed ? 100 : 0, passed: blackFramePassed,
            value: meanBrightness,
            message: blackFramePassed ? nil : "Camera view is almost completely black. Check if the lens is covered."
        )

        let brightnessPassed = meanBrightness >= config.minBrightness && meanBrightness <= config.maxBrightness
        let brightness = CheckResult(
            name: "brightness",
            score: clampScore(scoreWithinRange(meanBrightness, config.minBrightness, config.maxBrightness, brightnessBand)),
            passed: brightnessPassed, value: meanBrightness,
            message: brightnessPassed ? nil : (
                meanBrightness < config.minBrightness
                    ? "Image is too dark. Move to a well-lit area or turn on more light."
                    : "Image is too bright. Reduce direct light or glare on the package."
            )
        )

        let lapVar = ImageUtils.laplacianVariance(gray, width: width, height: height)
        let blurPassed = lapVar >= config.blurThreshold
        let blur = CheckResult(
            name: "blur",
            score: clampScore(scoreAboveThreshold(lapVar, config.blurThreshold, config.blurThreshold * blurBandRatio)),
            passed: blurPassed, value: lapVar,
            message: blurPassed ? nil : "Image looks blurry. Hold the camera steady and let it focus before capturing."
        )

        let overexposedRatio = ImageUtils.overexposedRatio(gray)
        let overexposedPassed = overexposedRatio <= config.overexposedPixelRatioThreshold
        let overexposure = CheckResult(
            name: "overexposure",
            score: clampScore(scoreBelowThreshold(overexposedRatio, config.overexposedPixelRatioThreshold, overexposureBand)),
            passed: overexposedPassed, value: overexposedRatio,
            message: overexposedPassed ? nil : "Too much glare or blown-out highlights. Avoid direct flash/light reflecting off the package."
        )

        let stdDev = ImageUtils.stdDev(gray, mean: meanBrightness)
        let contrastPassed = stdDev >= config.minContrast
        let contrast = CheckResult(
            name: "contrast",
            score: clampScore(scoreAboveThreshold(stdDev, config.minContrast, config.minContrast * contrastBandRatio)),
            passed: contrastPassed, value: stdDev,
            message: contrastPassed ? nil : "Image looks flat/washed out. Try a plainer background with more contrast against the package."
        )

        // Placeholders - see sdk-core/src/scoring/objectPresence.ts and stability.ts for rationale.
        let objectPresence = CheckResult(name: "objectPresence", score: 100, passed: true)
        let stability = CheckResult(name: "stability", score: 100, passed: true)

        let weighted = [brightness, blur, overexposure, contrast, objectPresence, stability]
        var weightedScore = 0.0
        var weightSum = 0.0
        for check in weighted {
            let w = weights[check.name] ?? 0
            weightedScore += Double(check.score) * w
            weightSum += w
        }
        var finalScore = weightSum > 0 ? weightedScore / weightSum : 0
        if !blackFramePassed { finalScore = min(finalScore, 5) }

        let finalScoreInt = clampScore(finalScore)
        let decision: Decision
        if finalScoreInt >= config.minQualityScoreAutoCapture {
            decision = .autoCapture
        } else if finalScoreInt >= config.minQualityScoreManualAllow {
            decision = .manualAllow
        } else {
            decision = .block
        }

        let checks = [blackFrame, brightness, blur, overexposure, contrast, objectPresence, stability]
        let guidance = checks
            .filter { $0.message != nil }
            .sorted { $0.score < $1.score }
            .compactMap { $0.message }

        return QualityResult(
            score: finalScoreInt, decision: decision, checks: checks, guidance: guidance,
            configVersion: config.configVersion, timestamp: Date()
        )
    }

    /// Scores a live capture frame.
    public static func score(pixelBuffer: CVPixelBuffer, config: QualityConfig) -> QualityResult {
        let (gray, width, height) = ImageUtils.toGrayscale(pixelBuffer: pixelBuffer)
        return score(gray: gray, width: width, height: height, config: config)
    }

    #if canImport(UIKit)
    /// Scores a still photo (e.g. after capture, or a gallery-picked image).
    public static func score(image: UIImage, config: QualityConfig) -> QualityResult? {
        guard let (gray, width, height) = ImageUtils.toGrayscale(image: image) else { return nil }
        return score(gray: gray, width: width, height: height, config: config)
    }
    #endif
}
