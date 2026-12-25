import CoreVideo
import IOSurface
import KlondikeEngine
import QuartzCore
import SwiftUI

/// The bouncing cards shown after a win. Clicking or pressing a key ends it early.
/// The trails stay on screen until the window is resized or this view goes away.
struct WinCascade: NSViewRepresentable {
    var board: Board
    var onFinish: () -> Void

    func makeNSView(context: Context) -> CascadeView {
        CascadeView(board: board, onFinish: onFinish)
    }

    func updateNSView(_ view: CascadeView, context: Context) {}
}

/// Draws cards into a canvas that is never cleared, so every position a card has been in stays visible.
///
/// There are two canvases, one on screen while the other is drawn into. Each frame's cards are
/// drawn into both, which avoids copying a whole window's worth of pixels every frame.
final class CascadeView: NSView {
    private let board: Board
    private var onFinish: (() -> Void)?
    private var simulation: CascadeSimulation

    private var front: CascadeCanvas?
    private var back: CascadeCanvas?
    /// Cards drawn into the front canvas last frame, which the back one doesn't have yet.
    private var unsyncedCards: [CascadeSimulation.FlyingCard] = []
    private var layout = BoardLayout(size: .zero)
    private var launchOrigins: [Card.ID: CGPoint] = [:]
    private var images: [Card.ID: CGImage] = [:]

    private var displayLink: CADisplayLink?
    private var lastFrame: CFTimeInterval?
    private var pendingSteps = 0.0

    init(board: Board, onFinish: @escaping () -> Void) {
        self.board = board
        self.onFinish = onFinish
        simulation = CascadeSimulation(board: board)
        super.init(frame: .zero)
        wantsLayer = true
        layerContentsRedrawPolicy = .never
        layer?.masksToBounds = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: Ending

    override var acceptsFirstResponder: Bool { true }
    override func mouseDown(with event: NSEvent) { finish() }
    override func keyDown(with event: NSEvent) { finish() }

    private func finish() {
        displayLink?.invalidate()
        displayLink = nil
        onFinish?()
        onFinish = nil
    }

    /// Once the animation is over nothing redraws the trails, so clear them rather than let them stretch.
    override func setFrameSize(_ newSize: NSSize) {
        if onFinish == nil, newSize != frame.size {
            layer?.contents = nil
            front = nil
            back = nil
        }
        super.setFrameSize(newSize)
    }

    // MARK: Animating

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        displayLink?.invalidate()
        displayLink = nil
        guard let window, onFinish != nil else { return }
        window.makeFirstResponder(self)
        let link = displayLink(target: self, selector: #selector(advance))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    @objc private func advance(_ link: CADisplayLink) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        prepareCanvases()

        // Skip ahead at most a few steps after a stall, so cards don't jump.
        let elapsed = lastFrame.map { link.timestamp - $0 } ?? 0
        lastFrame = link.timestamp
        pendingSteps = min(pendingSteps + elapsed * CascadeSimulation.stepsPerSecond, 4)
        guard pendingSteps >= 1 else { return }

        var newCards: [CascadeSimulation.FlyingCard] = []
        while pendingSteps >= 1 {
            pendingSteps -= 1
            simulation.step(in: bounds.size, cardSize: layout.cardSize) { launchOrigins[$0.id] ?? .zero }
            newCards += simulation.flying
        }

        back?.draw { context in
            for card in unsyncedCards + newCards { stamp(card, in: context) }
        }
        unsyncedCards = newCards
        swap(&front, &back)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.contents = front?.surface
        CATransaction.commit()

        if simulation.isFinished { finish() }
    }

    private var scale: CGFloat { window?.backingScaleFactor ?? 2 }

    private func stamp(_ flying: CascadeSimulation.FlyingCard, in context: CGContext) {
        guard let image = image(of: flying.card) else { return }
        // Work in whole pixels, which keeps cards sharp and lets them be copied without resampling.
        // Bitmaps have their origin at the bottom left.
        let x = (flying.origin.x * scale).rounded()
        let y = CGFloat(context.height) - (flying.origin.y * scale).rounded() - CGFloat(image.height)
        context.draw(image, in: CGRect(x: x, y: y, width: CGFloat(image.width), height: CGFloat(image.height)))
    }

    /// Starts over with empty canvases when the window's size or resolution changes.
    private func prepareCanvases() {
        let width = Int((bounds.width * scale).rounded()), height = Int((bounds.height * scale).rounded())
        guard front?.surface.width != width || front?.surface.height != height else { return }

        front = CascadeCanvas(width: width, height: height)
        back = CascadeCanvas(width: width, height: height)
        unsyncedCards = []
        layer?.contentsScale = scale

        layout = BoardLayout(size: bounds.size)
        launchOrigins = Dictionary(uniqueKeysWithValues: layout.placements(for: board).map { ($0.id, $0.origin) })
        images = [:]
    }

    private func image(of card: Card) -> CGImage? {
        if let image = images[card.id] { return image }
        let renderer = ImageRenderer(
            content: CardView(card: card, isFaceUp: true, castsShadow: false)
                .frame(width: layout.cardSize.width, height: layout.cardSize.height)
        )
        renderer.scale = scale
        images[card.id] = renderer.cgImage.flatMap(CascadeCanvas.matchingFormat)
        return images[card.id]
    }
}

/// A bitmap in memory shared with the window server, so it can be shown without being copied.
private final class CascadeCanvas {
    let surface: IOSurface
    private let context: CGContext

    private static let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    private static let bitmapInfo = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue

    init?(width: Int, height: Int) {
        guard let surface = IOSurface(properties: [
            .width: width, .height: height, .bytesPerElement: 4, .pixelFormat: kCVPixelFormatType_32BGRA,
        ]), let context = CGContext(
            data: surface.baseAddress, width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: surface.bytesPerRow, space: Self.colorSpace, bitmapInfo: Self.bitmapInfo
        ) else { return nil }
        IOSurfaceSetValue(surface, kIOSurfaceColorSpace, CGColorSpace.sRGB)
        context.interpolationQuality = .none
        self.surface = surface
        self.context = context
    }

    func draw(_ drawing: (CGContext) -> Void) {
        surface.lock(options: [], seed: nil)
        drawing(context)
        context.flush()
        surface.unlock(options: [], seed: nil)
    }

    /// Converts an image to the canvas's own pixel format, which is the fastest to draw.
    static func matchingFormat(_ image: CGImage) -> CGImage? {
        let context = CGContext(
            data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
            bytesPerRow: 0, space: colorSpace, bitmapInfo: bitmapInfo
        )
        context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return context?.makeImage()
    }
}
