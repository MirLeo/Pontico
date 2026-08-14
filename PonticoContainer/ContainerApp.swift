import SwiftUI

/// Do-nothing iOS app. This target exists solely because App Store Connect has no
/// standalone "watchOS" platform — a watch-only app must ship as a tiny iOS "container"
/// with the real watch app embedded inside it (see `Info.plist`: `ITSWatchOnlyContainer`
/// + `LSApplicationLaunchProhibited`). iOS never installs or launches this executable.
@main
struct ContainerApp: App {
    var body: some Scene {
        WindowGroup {
            EmptyView()
        }
    }
}
