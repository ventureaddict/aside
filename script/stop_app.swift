import AppKit
import Foundation

// Ask the app to quit so its delegate can save the current thought or refuse
// while a screenshot is in progress. Never force-kill a user's active draft.
for identifier in ["com.jonbell.aside", "com.jonbell.unfiltered"] {
    for application in NSRunningApplication.runningApplications(withBundleIdentifier: identifier) {
        guard application.terminate() else {
            fputs("Aside could not quit safely. Finish the capture or save your thought, then run again.\n", stderr)
            exit(1)
        }
        let deadline = Date().addingTimeInterval(5)
        while !application.isTerminated && Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
        guard application.isTerminated else {
            fputs("Aside is still running. Finish the capture or save your thought before rebuilding.\n", stderr)
            exit(1)
        }
    }
}
