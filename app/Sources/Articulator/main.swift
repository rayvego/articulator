import AppKit

@MainActor
final class App: NSObject, NSApplicationDelegate {
    let editor = Editor()
    let verifying = CommandLine.arguments.contains("--verify")

    func applicationDidFinishLaunching(_ notification: Notification) {
        editor.window.makeKeyAndOrderFront(nil)
        if verifying {
            DispatchQueue.main.async {
                verify(self.editor)
                NSApp.terminate(nil)
            }
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if verifying || !editor.window.isVisible { return .terminateNow }
        return editor.windowShouldClose(editor.window) ? .terminateNow : .terminateCancel
    }
}

let application = NSApplication.shared
application.setActivationPolicy(.regular)
let delegate = App()
application.delegate = delegate
application.run()
