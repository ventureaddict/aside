import CoreGraphics

@MainActor protocol ScreenCaptureAuthorizing {
    func hasAccess() -> Bool
    func requestAccess() -> Bool
}

struct SystemScreenCaptureAccess: ScreenCaptureAuthorizing {
    func hasAccess() -> Bool { CGPreflightScreenCaptureAccess() }
    func requestAccess() -> Bool {
        if CGPreflightScreenCaptureAccess() { return true }
        return CGRequestScreenCaptureAccess()
    }
}
