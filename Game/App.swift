#if os(iOS)
import SwiftUI

@main
struct ChessApp: App {
    @State private var match = Match()
    var body: some Scene {
        WindowGroup {
            TableView(game: match).preferredColorScheme(.light)
        }
    }
}
#endif
