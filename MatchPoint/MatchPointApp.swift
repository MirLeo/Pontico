import SwiftUI

@main
struct MatchPointApp: App {
    @StateObject private var scoreModel = ScoreModel()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                ScoreboardView(model: scoreModel)
            }
        }
    }
}
