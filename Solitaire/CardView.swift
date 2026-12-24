import KlondikeEngine
import SwiftUI

/// One playing card, drawn to fill its frame.
struct CardView: View {
    /// Corner radius as a fraction of card width.
    static let cornerRatio: CGFloat = 0.065

    var card: Card
    var isFaceUp: Bool
    var castsShadow = true

    var body: some View {
        Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            let outline = Path(roundedRect: bounds, cornerRadius: size.width * Self.cornerRatio)
            context.fill(outline, with: .color(CardPalette.paper))
            if isFaceUp {
                CardFace(card: card, size: size).draw(in: context)
            } else {
                CardBack(size: size).draw(in: context)
            }
            let edge = Path(
                roundedRect: bounds.insetBy(dx: 0.25, dy: 0.25),
                cornerRadius: size.width * Self.cornerRatio
            )
            context.stroke(edge, with: .color(.black.opacity(0.45)), lineWidth: 0.5)
        }
        .shadow(color: .black.opacity(castsShadow ? 0.28 : 0), radius: 1.5, y: 0.5)
        .accessibilityElement()
        .accessibilityLabel(isFaceUp ? card.name : String(localized: "Face-down card"))
    }
}

enum CardPalette {
    static let paper = Color(red: 0.995, green: 0.99, blue: 0.975)
    static let ink = Color(red: 0.10, green: 0.10, blue: 0.13)
    static let red = Color(red: 0.80, green: 0.08, blue: 0.13)
    static let blue = Color(red: 0.13, green: 0.27, blue: 0.56)
    static let gold = Color(red: 0.96, green: 0.73, blue: 0.22)
    static let skin = Color(red: 0.99, green: 0.89, blue: 0.79)
}

extension Card {
    var name: String { "\(rank.name) of \(suit.name)" }
}

extension Suit {
    var name: String {
        switch self {
        case .clubs: "Clubs"
        case .diamonds: "Diamonds"
        case .hearts: "Hearts"
        case .spades: "Spades"
        }
    }

    var color: Color { isRed ? CardPalette.red : CardPalette.ink }
}

extension Rank {
    var name: String {
        switch self {
        case .ace: "Ace"
        case .two: "Two"
        case .three: "Three"
        case .four: "Four"
        case .five: "Five"
        case .six: "Six"
        case .seven: "Seven"
        case .eight: "Eight"
        case .nine: "Nine"
        case .ten: "Ten"
        case .jack: "Jack"
        case .queen: "Queen"
        case .king: "King"
        }
    }

    /// The character printed in the card's corner.
    var symbol: String {
        switch self {
        case .ace: "A"
        case .jack: "J"
        case .queen: "Q"
        case .king: "K"
        default: String(rawValue)
        }
    }
}

#Preview("Full deck") {
    Grid(horizontalSpacing: 8, verticalSpacing: 8) {
        ForEach(Suit.allCases, id: \.self) { suit in
            GridRow {
                ForEach(Rank.allCases, id: \.self) { rank in
                    CardView(card: Card(rank, suit), isFaceUp: true)
                        .frame(width: 100, height: 100 / BoardLayout.cardAspect)
                }
            }
        }
    }
    .padding()
    .background(Felt())
}
