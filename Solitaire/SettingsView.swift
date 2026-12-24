import KlondikeEngine
import SwiftUI

struct SettingsView: View {
    @Bindable var model: GameModel

    var body: some View {
        Form {
            Section("Card Back") {
                CardBackPicker(selection: $model.cardBack)
            }
            Section {
                Picker("Draw", selection: $model.options.draw) {
                    Text("One card").tag(DrawMode.one)
                    Text("Three cards").tag(DrawMode.three)
                }
                Picker("Scoring", selection: $model.options.scoring) {
                    Text("Standard").tag(Scoring.standard)
                    Text("Vegas").tag(Scoring.vegas)
                    Text("None").tag(Scoring.none)
                }
                if model.options.scoring == .vegas {
                    Toggle(isOn: $model.keepsVegasTotal) {
                        Text("Keep a running total")
                        Text("Each game costs $52 and pays $5 for every card on the foundations.")
                    }
                }
                Toggle("Timed game", isOn: $model.options.isTimed)
            } header: {
                Text("Rules")
            } footer: {
                if model.hasPendingOptions {
                    HStack {
                        Text("Changes apply to your next game.")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("New Game", action: model.newGame)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// A row of card backs to choose from.
private struct CardBackPicker: View {
    @Binding var selection: CardBackStyle

    var body: some View {
        HStack(spacing: 10) {
            ForEach(CardBackStyle.allCases) { style in
                let isSelected = style == selection
                Button {
                    selection = style
                } label: {
                    CardView(card: Card(.ace, .spades), isFaceUp: false)
                        .environment(\.cardBackStyle, style)
                        .aspectRatio(BoardLayout.cardAspect, contentMode: .fit)
                        .padding(4)
                        .overlay {
                            RoundedRectangle(cornerRadius: 7)
                                .strokeBorder(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear), lineWidth: 2.5)
                        }
                }
                .buttonStyle(.plain)
                .help(style.name)
                .accessibilityLabel(style.name)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

#Preview {
    SettingsView(model: GameModel(game: Game()))
}
