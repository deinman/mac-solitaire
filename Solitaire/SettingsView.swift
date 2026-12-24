import KlondikeEngine
import SwiftUI

struct SettingsView: View {
    @Bindable var model: GameModel

    var body: some View {
        Form {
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
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
    }
}

#Preview {
    SettingsView(model: GameModel(game: Game()))
}
