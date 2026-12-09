import Foundation

/// Identifies which side of a paired session a device is playing. The host is always displayed
/// as "You" (home) on its own watch, and the joiner is always "You" (home) on its own watch too —
/// `PairMatchEngine` maps `scorer == myRole` to decide which side is which, per device.
enum PairRole: String, Codable {
    case host
    case joiner
}
