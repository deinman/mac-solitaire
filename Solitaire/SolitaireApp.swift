import SwiftUI

@main
struct SolitaireApp: App {
    @State private var model = GameModel()
    @State private var updater = Updater()

    var body: some Scene {
        Window("Solitaire", id: "game") {
            GameView(model: model)
                // Closing the game quits, even with Settings open. Otherwise the app could quit later
                // with no game window, and macOS would keep launching it that way.
                .onDisappear { NSApp.terminate(nil) }
        }
        .defaultSize(width: 960, height: 760)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Solitaire", action: AboutPanel.show)
            }
            CommandGroup(after: .appInfo) {
                if updater.isAvailable {
                    Button("Check for Updates…", action: updater.checkForUpdates)
                        .disabled(!updater.canCheckForUpdates)
                }
            }
            CommandGroup(replacing: .newItem) {
                Button("New Game", action: model.newGame)
                    .keyboardShortcut("n")
            }
            CommandGroup(replacing: .undoRedo) {
                Button("Undo", action: model.undo)
                    .keyboardShortcut("z")
                    .disabled(!model.game.canUndo)
                Button("Redo", action: model.redo)
                    .keyboardShortcut("z", modifiers: [.command, .shift])
                    .disabled(!model.game.canRedo)
            }
            #if DEBUG
            CommandMenu("Debug") {
                Button("Win Now", action: model.winNow)
            }
            #endif
        }

        Settings {
            SettingsView(model: model)
        }
    }
}
