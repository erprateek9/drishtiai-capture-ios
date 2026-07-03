# DrishtiAI Capture SDK - iOS (Swift skeleton)

Swift Package providing an on-device port of the scoring logic in
`sdk-core`. Same rationale as `sdk-android`: Swift can't run the
TypeScript reference directly, so the math is ported 1:1.

## Structure

```
Sources/DrishtiCaptureSDK/
  DrishtiCaptureSDK.swift        # public facade - init(), analyzeFrame(), checkForUpdates()
  Models/QualityConfig.swift     # Codable mirror of storage/quality_config.json
  Models/QualityResult.swift     # score/decision/checks/guidance
  Scoring/ImageUtils.swift       # grayscale/mean/stddev/laplacian-variance math
  Scoring/ScoringEngine.swift    # weighted lenient scoring, ports sdk-core 1:1
  Camera/AVCaptureManager.swift  # AVCaptureVideoDataOutputSampleBufferDelegate placeholder
  Update/ConfigUpdateManager.swift  # fetches version.json/quality_config.json, applies updates
```

## Build

```bash
swift build
swift test
```

## Dependencies

Foundation, CoreVideo, CoreGraphics, AVFoundation, (optionally UIKit) - all
Apple system frameworks, zero third-party dependencies.

## Next steps to integrate into an app

1. Add this package as a local Swift Package dependency (`File > Add Package Dependencies… > Add Local…` in Xcode, or a `path:` reference in your app's `Package.swift`).
2. Construct `DrishtiCaptureSDK(backendBaseUrl:)` at app launch and call `checkForUpdates()`.
3. Wire `newCaptureManager { result in ... }` as your `AVCaptureVideoDataOutput`'s sample buffer delegate.
4. When a tiny Core ML/ONNX object-presence model is ready, wire it into `ScoringEngine`'s `objectPresence` check (placeholder currently always passes).
