import Cocoa

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
ProcessInfo.processInfo.processName = "Copycat"
let delegate = AppDelegate()
app.delegate = delegate
app.run()
