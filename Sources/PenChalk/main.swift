import AppKit

if let index = CommandLine.arguments.firstIndex(of: "--selftest") {
    let outputDirectory = CommandLine.arguments.dropFirst(index + 1).first ?? NSTemporaryDirectory()
    exit(SelfTest.run(outputDirectory: outputDirectory))
}

let application = NSApplication.shared
let appDelegate = AppDelegate()
application.delegate = appDelegate
application.setActivationPolicy(.accessory)
application.run()
