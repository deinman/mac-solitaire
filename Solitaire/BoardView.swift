import KlondikeEngine
import SwiftUI

struct BoardView: View {
    var model: GameModel
    @State private var drag: CardDrag?
    /// Resets itself even if the system cancels a drag without ending it.
    @GestureState private var isDragging = false

    private var game: Game { model.game }

    var body: some View {
        GeometryReader { proxy in
            let layout = BoardLayout(size: proxy.size)
            // Every card is a sibling in one stack, so cards can animate between piles.
            ZStack(alignment: .topLeading) {
                slots(layout)
                ForEach(layout.placements(for: game.board)) { placement in
                    card(placement, layout: layout)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            .contentShape(.rect)
            .gesture(dragGesture(layout))
            .simultaneousGesture(SpatialTapGesture().onEnded { click(at: $0.location, layout: layout) })
            .simultaneousGesture(
                SpatialTapGesture(count: 2).onEnded { doubleClick(at: $0.location, layout: layout) }
            )
            .onChange(of: isDragging) {
                if !isDragging { returnDraggedCards() }
            }
        }
    }

    private func card(_ placement: CardPlacement, layout: BoardLayout) -> some View {
        let dragged = drag.flatMap { $0.cards.contains(placement.card) ? $0 : nil }
        let translation = dragged?.translation ?? .zero
        let isInFlight = model.flightOrder[placement.id] != nil
        return FlippingCard(
            card: placement.card,
            angle: placement.isFaceUp ? 0 : 180,
            castsShadow: placement.castsShadow || isInFlight
        )
        .frame(width: layout.cardSize.width, height: layout.cardSize.height)
        .offset(x: placement.origin.x + translation.width, y: placement.origin.y + translation.height)
        .zIndex(placement.zIndex + zLayer(isDragged: dragged != nil, flight: model.flightOrder[placement.id]))
    }

    /// Resting cards are at the bottom, then cards in flight in the order they moved, then dragged cards.
    private func zLayer(isDragged: Bool, flight: Int?) -> Double {
        if isDragged { return .greatestFiniteMagnitude.squareRoot() }
        return Double(flight ?? 0) * 100
    }

    // MARK: Clicks

    private func click(at point: CGPoint, layout: BoardLayout) {
        if layout.isStock(at: point) { model.perform(.draw) }
    }

    private func doubleClick(at point: CGPoint, layout: BoardLayout) {
        guard let placement = layout.card(at: point, on: game.board),
              placement.isFaceUp, placement.runLength == 1,
              let move = game.foundationMove(from: placement.pile)
        else { return }
        model.perform(move)
    }

    // MARK: Dragging

    private func dragGesture(_ layout: BoardLayout) -> some Gesture {
        DragGesture(minimumDistance: 3)
            .updating($isDragging) { _, isDragging, _ in isDragging = true }
            .onChanged { value in
                if drag == nil { drag = beginDrag(at: value.startLocation, layout: layout) }
                drag?.translation = value.translation
            }
            .onEnded { value in
                drag?.translation = value.translation
                drop(layout)
            }
    }

    private func beginDrag(at point: CGPoint, layout: BoardLayout) -> CardDrag? {
        guard !game.isWon,
              let placement = layout.card(at: point, on: game.board),
              let cards = game.board.movableCards(from: placement.pile, count: placement.runLength),
              cards.first == placement.card
        else { return nil }
        return CardDrag(source: placement.pile, cards: cards, frame: layout.frame(of: placement))
    }

    private func drop(_ layout: BoardLayout) {
        guard let drag else { return }
        let count = drag.cards.count
        // The board can change mid-drag, for example with ⌘Z.
        guard game.board.movableCards(from: drag.source, count: count) == drag.cards,
              let target = layout.dropTarget(
                  for: drag.frame.offsetBy(dx: drag.translation.width, dy: drag.translation.height),
                  from: drag.source, count: count, in: game
              )
        else {
            returnDraggedCards()
            return
        }
        model.perform(.cards(from: drag.source, count: count, to: target)) { self.drag = nil }
    }

    private func returnDraggedCards() {
        guard let drag else { return }
        model.settle(drag.cards) { self.drag = nil }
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

/// Cards being moved with the pointer.
private struct CardDrag {
    var source: Pile
    var cards: [Card]
    /// Where the first card was when picked up.
    var frame: CGRect
    var translation: CGSize = .zero
}

private extension Pile {
    /// Piles that show an outline when empty.
    static let slots: [Pile] = [.stock] + dropTargets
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
