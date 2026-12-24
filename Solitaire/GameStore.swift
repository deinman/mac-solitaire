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
    func load() -> Game? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            let game = try JSONDecoder().decode(Game.self, from: Data(contentsOf: url))
            guard game.isIntact else {
                Self.logger.error("Ignoring a damaged saved game")
                return nil
            }
            return game
        } catch {
            Self.logger.error("Couldn't load the saved game: \(error)")
            return nil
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
