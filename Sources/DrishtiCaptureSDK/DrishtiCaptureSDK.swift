import Foundation
import CoreVideo

#if canImport(UIKit)
import UIKit
#endif

private let deviceIdKey = "drishtiai.device_id"

/// Public entry point for iOS integrators. Keep this type's surface stable
/// - it is the one thing app code compiles against; everything it
/// delegates to (config thresholds, and eventually a tiny Core ML/ONNX
/// object-presence model) can change server-side without an App Store
/// release.
///
/// Usage:
///   let sdk = DrishtiCaptureSDK(backendBaseUrl: "https://api.example.com")
///   sdk.checkForUpdates()
///   let result = sdk.analyzeFrame(pixelBuffer)
///   let manager = sdk.newCaptureManager { result in ... }
public final class DrishtiCaptureSDK {
    private let updateManager: ConfigUpdateManager

    public init(
        backendBaseUrl: String,
        onConfigUpdated: ((QualityConfig) -> Void)? = nil,
        onModelAvailable: ((String, String) -> Void)? = nil
    ) {
        let deviceId: String
        if let existing = UserDefaults.standard.string(forKey: deviceIdKey) {
            deviceId = existing
        } else {
            deviceId = UUID().uuidString
            UserDefaults.standard.set(deviceId, forKey: deviceIdKey)
        }

        self.updateManager = ConfigUpdateManager(
            baseUrl: backendBaseUrl,
            deviceId: deviceId,
            onConfigUpdated: onConfigUpdated,
            onModelAvailable: onModelAvailable
        )
    }

    public func getConfig() -> QualityConfig { updateManager.getConfig() }

    /// Scores a live capture frame - safe to call from the capture output queue.
    public func analyzeFrame(_ pixelBuffer: CVPixelBuffer) -> QualityResult {
        ScoringEngine.score(pixelBuffer: pixelBuffer, config: getConfig())
    }

    #if canImport(UIKit)
    /// Scores a still photo (e.g. right after capture, or a gallery pick).
    public func analyzeImage(_ image: UIImage) -> QualityResult? {
        ScoringEngine.score(image: image, config: getConfig())
    }
    #endif

    /// Builds an AVFoundation frame delegate wired to this SDK's live config.
    public func newCaptureManager(onResult: @escaping (QualityResult) -> Void) -> AVCaptureManager {
        AVCaptureManager(configProvider: { [weak self] in self?.getConfig() ?? .default }, onResult: onResult)
    }

    /// Triggers an async version/config check against the backend. No-op (safely) if offline.
    public func checkForUpdates(completion: ((Bool) -> Void)? = nil) {
        updateManager.checkNow(completion: completion)
    }
}
