import Foundation

/// Short numeric join codes. Digits-only so the Watch number pad can be used instead of
/// scribble / A–Z entry. Stored as a string so leading zeros stay part of the code.
enum PairSessionCode {
    /// Four digits: 10,000 values. Finished sessions are deleted, so the live set stays small.
    /// The remaining risk is guessing a code while a match is still open, or an orphaned row
    /// if delete fails (network drop, force-quit before reset).
    static let length = 4

    static func generate() -> String {
        (0..<length).map { _ in String(Int.random(in: 0...9)) }.joined()
    }

    /// Keeps digits only so spaces, dashes, or leftover letters from an old attempt don't break lookup.
    static func normalize(_ raw: String) -> String {
        String(raw.filter(\.isNumber))
    }
}
