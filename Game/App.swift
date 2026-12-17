#if os(iOS)
import SwiftUI

@main
struct ChessApp: App {
    var body: some Scene {
        WindowGroup {
            Lobby().preferredColorScheme(.light)
        }
    }
}
#endif
