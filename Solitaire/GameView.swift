import KlondikeEngine
import SwiftUI

struct GameView: View {
    @State private var game = Game()

    var body: some View {
        BoardView(game: game)
            .background { Felt().ignoresSafeArea() }
            .frame(minWidth: 560, minHeight: 460)
    }
}

/// The green table.
struct Felt: View {
    var body: some View {
        Rectangle().fill(
            EllipticalGradient(
                colors: [Color(red: 0.07, green: 0.50, blue: 0.27), Color(red: 0.02, green: 0.33, blue: 0.17)],
                startRadiusFraction: 0,
                endRadiusFraction: 0.75
            )
        )
    }
}

#Preview {
    GameView()
}
