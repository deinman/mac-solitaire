import KlondikeEngine
import SwiftUI

struct GameView: View {
    var model: GameModel
    @Environment(\.appearsActive) private var appearsActive
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isShowingCascade = false
    @State private var isShowingWin = false

    var body: some View {
        BoardView(model: model)
            .environment(\.cardBackStyle, model.cardBack)
            .overlay {
                if isShowingCascade {
                    WinCascade(board: model.game.board) { isShowingWin = true }
                }
            }
            .background { Felt().ignoresSafeArea() }
            .frame(minWidth: 560, minHeight: 460)
            .navigationSubtitle(status)
            .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
            // The table is always dark green, so window text needs to be light.
            .preferredColorScheme(.dark)
            .task(id: appearsActive) { await runClock() }
            .task(id: model.game.isWon) { await celebrate() }
            .alert("You won!", isPresented: $isShowingWin) {
                Button("New Game", action: model.newGame)
                Button("Close", role: .cancel) {}
            } message: {
                Text(status)
            }
    }

    /// Plays the win animation, which leads to the dialog, or clears both for a new game.
    private func celebrate() async {
        isShowingCascade = false
        isShowingWin = false
        guard model.game.isWon else { return }
        // Let the last card land first.
        do { try await Task.sleep(for: .seconds(0.6)) } catch { return }
        if reduceMotion {
            isShowingWin = true
        } else {
            isShowingCascade = true
        }
    }

    /// Ticks once a second, pausing while another app is in front.
    private func runClock() async {
        guard appearsActive else { return }
        while true {
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
            model.tick()
        }
    }

    private var status: String {
        let game = model.game
        var parts: [String] = []
        switch game.options.scoring {
        case .standard: parts.append("Score: \(game.score)")
        case .vegas: parts.append("Score: \(game.score.formatted(.currency(code: "USD").precision(.fractionLength(0))))")
        case .none: break
        }
        if game.options.isTimed {
            let time = Duration.seconds(game.elapsedSeconds)
            parts.append("Time: \(time.formatted(.time(pattern: .minuteSecond)))")
        }
        return parts.joined(separator: "  ·  ")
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
    GameView(model: GameModel(game: Game()))
}
