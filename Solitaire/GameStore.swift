import Foundation
import KlondikeEngine
import OSLog

/// Keeps the game in progress on disk between launches.
struct GameStore {
    var url: URL

    static let standard = GameStore(
        url: .applicationSupportDirectory.appending(path: "Solitaire/Current Game.json")
    )

    private static let logger = Logger(subsystem: "com.deinman.Solitaire", category: "GameStore")

    /// The saved game, or nil if there isn't one or it can't be used.
    /// A save that can't be used is set aside, so the next save doesn't replace it.
    func load() -> Game? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            let game = try JSONDecoder().decode(Game.self, from: Data(contentsOf: url))
            guard game.isIntact else {
                Self.logger.error("The saved game is damaged")
                setAside()
                return nil
            }
            return game
        } catch {
            Self.logger.error("Couldn't load the saved game: \(error)")
            setAside()
            return nil
        }
    }

    /// Renames the save to "Unreadable Game.json", or adds a number if there already is one.
    private func setAside() {
        let folder = url.deletingLastPathComponent()
        var destination = folder.appending(path: "Unreadable Game.json")
        var number = 2
        while FileManager.default.fileExists(atPath: destination.path) {
            destination = folder.appending(path: "Unreadable Game \(number).json")
            number += 1
        }
        do {
            try FileManager.default.moveItem(at: url, to: destination)
        } catch {
            Self.logger.error("Couldn't set aside the saved game: \(error)")
        }
    }

    func save(_ game: Game) {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            try JSONEncoder().encode(game).write(to: url, options: .atomic)
        } catch {
            Self.logger.error("Couldn't save the game: \(error)")
        }
    }
}
