import KlondikeEngine
import SwiftUI

struct BoardView: View {
    var game: Game

    var body: some View {
        GeometryReader { proxy in
            let layout = BoardLayout(size: proxy.size)
            // Every card is a sibling in one stack, so cards can later animate between piles.
            ZStack(alignment: .topLeading) {
                slots(layout)
                ForEach(layout.placements(for: game.board)) { placement in
                    CardView(card: placement.card, isFaceUp: placement.isFaceUp, castsShadow: placement.castsShadow)
                        .frame(width: layout.cardSize.width, height: layout.cardSize.height)
                        .offset(x: placement.origin.x, y: placement.origin.y)
                        .zIndex(placement.zIndex)
                }
            }
        }
    }

    private func slots(_ layout: BoardLayout) -> some View {
        ForEach(Pile.slots, id: \.self) { pile in
            let origin = layout.origin(of: pile)
            EmptySlot(symbol: pile == .stock ? stockSymbol : nil)
                .frame(width: layout.cardSize.width, height: layout.cardSize.height)
                .offset(x: origin.x, y: origin.y)
                .zIndex(-1)
        }
    }

    /// Shows whether an empty stock can be dealt again.
    private var stockSymbol: String {
        game.canRecycle || !game.board.stock.isEmpty ? "circle" : "xmark"
    }
}

private extension Pile {
    /// Piles that show an outline when empty.
    static let slots: [Pile] = [.stock] + (0..<4).map(Pile.foundation) + (0..<7).map(Pile.tableau)
}

/// The outline left on the table by an empty pile.
struct EmptySlot: View {
    var symbol: String?

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            RoundedRectangle(cornerRadius: width * CardView.cornerRatio)
                .fill(.black.opacity(0.08))
                .strokeBorder(.white.opacity(0.25), lineWidth: max(1, width * 0.015))
                .overlay {
                    if let symbol {
                        Image(systemName: symbol)
                            .font(.system(size: width * 0.42, weight: .bold))
                            .foregroundStyle(.white.opacity(0.3))
                    }
                }
        }
        .accessibilityHidden(true)
    }
}
