import AgentCatCore
import AppKit

func argument(after flag: String) -> String? {
    CommandLine.arguments.firstIndex(of: flag).flatMap { $0 + 1 < CommandLine.arguments.count ? CommandLine.arguments[$0 + 1] : nil }
}

if let flag = CommandLine.arguments.firstIndex(of: "--snapshots"), flag + 1 < CommandLine.arguments.count {
    Snapshots.write(toFolder: CommandLine.arguments[flag + 1], acts: Act.all,
                    coat: CommandLine.arguments.contains("--tuxedo") ? .tuxedo
                        : CommandLine.arguments.contains("--calico") ? .calico : .orange,
                    dark: CommandLine.arguments.contains("--dark"),
                    emotion: argument(after: "--emotion").flatMap(Emotion.init))
    exit(0)
}

if let flag = CommandLine.arguments.firstIndex(of: "--gif"), flag + 1 < CommandLine.arguments.count {
    Snapshots.writeGIF(to: CommandLine.arguments[flag + 1])
    exit(0)
}

if let id = Bundle.main.bundleIdentifier,
   NSRunningApplication.runningApplications(withBundleIdentifier: id).contains(where: { $0 != .current }) {
    exit(0) // one cat is enough
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
