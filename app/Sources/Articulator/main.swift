import AppKit

@MainActor
final class App: NSObject, NSApplicationDelegate {
    private var currentEditor: Editor?
    let verifying = CommandLine.arguments.contains("--verify")
    let measuring = CommandLine.arguments.contains("--benchmark")

    func applicationDidFinishLaunching(_ notification: Notification) {
        if measuring && ProcessInfo.processInfo.environment["ARTICULATOR_TEST_LIBRARY"].flatMap(UUID.init(uuidString:)) == nil {
            print("Benchmark requires an isolated test library.")
            exit(1)
        }
        let editor: Editor
        do {
            editor = try Editor(library: Library.launch())
            currentEditor = editor
        } catch {
            if verifying || measuring { print(error); exit(1) }
            let alert = NSAlert(error: error)
            alert.messageText = "Couldn’t open your notes"
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        if !verifying && !measuring && !NSApp.isActive {
            editor.setPrivacy(true, reduceMotion: true)
        }
        editor.window.makeKeyAndOrderFront(nil)
        if measuring {
            Task { @MainActor in
                do { try await benchmark(editor) } catch { print(error); exit(1) }
                NSApp.terminate(nil)
            }
        } else if verifying {
            Task { @MainActor in
                if CommandLine.arguments.contains("--capture") {
                    NSApp.activate(ignoringOtherApps: true)
                    try? await Task.sleep(for: .milliseconds(300))
                }
                await verify(editor)
                NSApp.terminate(nil)
            }
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func applicationWillResignActive(_ notification: Notification) {
        currentEditor?.setPrivacy(true)
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        currentEditor?.setPrivacy(false)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard !verifying, let editor = currentEditor else { return .terminateNow }
        return editor.flush() ? .terminateNow : .terminateCancel
    }
}

let application = NSApplication.shared
application.setActivationPolicy(.regular)
let delegate = App()
application.delegate = delegate
application.run()
