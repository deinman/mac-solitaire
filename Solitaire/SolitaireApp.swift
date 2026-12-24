import SwiftUI

@main
struct SolitaireApp: App {
    var body: some Scene {
        Window("Solitaire", id: "game") {
            GameView()
        }
        .defaultSize(width: 960, height: 760)
    }
}
