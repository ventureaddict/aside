import Foundation
import CoreGraphics

enum ScreenshotCaptureResult: Sendable {
    case captured
    case cancelled
    case failed(String)
}

protocol ScreenshotCapturing: Sendable {
    func capture(to url: URL) async -> ScreenshotCaptureResult
}

struct SystemScreenshotCapture: ScreenshotCapturing {
    func capture(to url: URL) async -> ScreenshotCaptureResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        process.arguments = ["-i", "-x", "-t", "png", url.path]
        let status: Int32 = await withCheckedContinuation { continuation in
            process.terminationHandler = { continuation.resume(returning: $0.terminationStatus) }
            do { try process.run() } catch { continuation.resume(returning: -1) }
        }
        if FileManager.default.fileExists(atPath: url.path) { return .captured }
        if status == -1 { return .failed("The macOS screenshot tool could not start. You can still import a screenshot.") }
        if status != 0 && !CGPreflightScreenCaptureAccess() {
            return .failed("Screen access is unavailable. Enable Aside in System Settings → Privacy & Security → Screen & System Audio Recording, or import a screenshot.")
        }
        return .cancelled
    }
}
