import Foundation

#if canImport(WidgetKit)
import WidgetKit
#endif

enum SharedScoreStore {
    static let appGroupID = "group.com.mirleo.Pontico"
    static let snapshotKey = "Pontico.widget.snapshot"
    static let widgetKind = "MatchScoreWidget"

    static func save(_ snapshot: MatchSnapshot) {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let data = try? JSONEncoder().encode(snapshot)
        else { return }

        defaults.set(data, forKey: snapshotKey)

        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
        #endif
    }

    static func load() -> MatchSnapshot? {
        guard let defaults = UserDefaults(suiteName: appGroupID),
              let data = defaults.data(forKey: snapshotKey),
              let snapshot = try? JSONDecoder().decode(MatchSnapshot.self, from: data)
        else { return nil }

        return snapshot
    }

    static func clear() {
        save(.empty)
    }
}
