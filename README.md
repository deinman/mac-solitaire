<p align="center">
  <img src="docs/icon.png" width="128" alt="Solitaire app icon">
</p>

# Solitaire for Mac

Classic Klondike solitaire in the spirit of the old Windows game, built as a native Mac app with Swift and SwiftUI.

![A game in progress](docs/game.png)

## Download

**[Download the latest version](https://github.com/deinman/mac-solitaire/releases/latest)**. It needs macOS 27 or later.

Open the `.dmg` and drag Solitaire to your Applications folder. After that, it keeps itself up to date.

## Features

- Draw one or draw three
- Standard, Vegas, or no scoring, with an optional timer
- Unlimited undo and redo
- Six card backs
- Your game is always saved, so you can quit and pick up where you left off
- The bouncing cards when you win

All of the card art is original and drawn in code, so it stays sharp at any window size.

![The win animation](docs/cascade.png)

## How to play

Build the four foundations at the top right, one suit each, from ace to king.

| To do this | Do this |
| --- | --- |
| Deal from the stock | Click it. Click the empty space to go through the cards again. |
| Move a card or a run of cards | Drag it |
| Send a card to a foundation | Double-click it |
| Start a new game | ⌘N |
| Undo or redo | ⌘Z or ⇧⌘Z |
| Change the rules or card back | ⌘, |

In the columns, cards go in descending order and alternate red and black. Only a king can move to an empty column.

### Scoring

| | Standard | Vegas |
| --- | --- | --- |
| Starting a game | 0 | −$52 |
| Card to a foundation | +10 | +$5 |
| Card from the waste to a column | +5 | |
| Turning over a card in a column | +5 | |
| Card from a foundation back to a column | −15 | −$5 |
| Recycling the stock, draw one | −100 | Not allowed |
| Recycling the stock, draw three | −20 each time, starting with the third | Twice at most |

Standard scores never go below zero. In a timed Standard game, you lose 2 points every 10 seconds, and winning in more than 30 seconds earns a bonus of 700,000 divided by your time in seconds.

## Building

To build the app yourself, you'll need macOS 27 and Xcode 27 or later.

1. Clone the repository.
2. Open `Solitaire.xcodeproj`.
3. Press ⌘R.

Xcode downloads [Sparkle](https://sparkle-project.org), which handles app updates, the first time you build. Copies you build yourself don't check for updates.

You don't need an Apple developer account. Debug builds also have a Debug menu with a Win Now command, which shows the win animation. It replaces the game in progress. Debug builds keep their own saved game and settings, separate from an installed copy.

## Development

The project has two parts:

- **`KlondikeEngine`** is a Swift package with the rules: dealing, legal moves, scoring, the clock, and undo. It has no UI code. Every change to a game goes through `Game`, which checks that each move is legal.
- **`Solitaire`** is the app. These are good places to start:

| File | What it does |
| --- | --- |
| `GameModel.swift` | Connects the engine to the interface: animation, settings, and saving |
| `BoardLayout.swift` | Works out the size and position of every card |
| `BoardView.swift` | Shows the table and handles clicking and dragging |
| `CardFace.swift`, `CourtFigure.swift`, `CardBack.swift` | Draw the cards |
| `WinCascade.swift`, `CascadeSimulation.swift` | Run the win animation |

Press ⌘U in Xcode to run all the tests. The app's tests are in `SolitaireTests`, and cover saving, settings, the Vegas total, and where dropped cards land. To run just the engine's tests, which is quicker:

```sh
swift test --package-path KlondikeEngine
```

See [MAINTAINING.md](MAINTAINING.md) for how to make a release, and what to be careful of when changing the code.

## License

This project, including the card art, is in the public domain under the [Unlicense](LICENSE).
