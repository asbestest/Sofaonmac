import AppKit

let args = CommandLine.arguments
if let i = args.firstIndex(of: "--snapshot") {
    MainActor.assumeIsolated { Snapshot.run(outputDir: args.count > i + 1 ? args[i + 1] : ".") }
    exit(0)
}
if let i = args.firstIndex(of: "--icon") {
    AppIcon.render(to: args.count > i + 1 ? args[i + 1] : "icon.png")
    exit(0)
}
if let i = args.firstIndex(of: "--cutout"), args.count > i + 2 {
    let lift = args.firstIndex(of: "--lift").flatMap { args.count > $0 + 1 ? Float(args[$0 + 1]) : nil } ?? 0
    exit(Cutout.run(input: args[i + 1], output: args[i + 2], lift: lift) ? 0 : 1)
}

// Only one Sofaonmac at a time: two would both watch the sofa folder, each take the other's new files
// for strays and overwrite sofa.json, so where things came from would be lost. Opening it again just
// brings up the settings of the one that's already running.
if let own = Bundle.main.bundleIdentifier,
   let other = NSRunningApplication.runningApplications(withBundleIdentifier: own)
       .first(where: { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated }) {
    log.info("Already running, handing over")
    if let url = other.bundleURL { NSWorkspace.shared.open(url) }
    exit(0)
}

EarlierSettings.takeOver()
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
