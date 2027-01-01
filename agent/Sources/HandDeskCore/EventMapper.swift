import Foundation
import CoreGraphics

public enum MagnifyMode: String { case keys, gesture }

/// Turns client messages into poster calls. Not thread safe: call from one queue.
public final class EventMapper {
    public static let doubleClickInterval: TimeInterval = 0.4
    public static let doubleClickDistance: Double = 8
    public static let magnifyStep: Double = 0.12

    public var displays: [DisplayInfo]
    /// Latest window list (the server refreshes it); window-addressed input is mapped through it.
    public var windows: [WindowInfo] = []
    /// Called with the pid of a window's app before a button press on that window: focus follows the touch.
    public var activator: ((Int32) -> Void)?
    /// Preferred over `activator` when set: brings that one window forward (id, owner pid), not just its app.
    public var windowActivator: ((UInt32, Int32) -> Void)?
    public var magnifyMode: MagnifyMode
    public var invertScroll: Bool
    private let poster: EventPoster
    private let now: () -> TimeInterval

    private var heldButton: MouseButton?
    private var lastDown: (button: MouseButton, point: CGPoint, time: TimeInterval, count: Int)?
    private var magnifyAccumulator = 0.0
    private var heldModifiers: Modifiers = []
    private var heldModifierCodes: [String] = []
    private var lastPoint: CGPoint = .zero
    public static let maxMagnifyTaps = 8
    public static let maxScroll = 10000.0

    public init(poster: EventPoster, displays: [DisplayInfo], magnifyMode: MagnifyMode = .keys,
                invertScroll: Bool = false, now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.poster = poster; self.displays = displays; self.magnifyMode = magnifyMode
        self.invertScroll = invertScroll; self.now = now
    }

    private func display(_ index: Int) -> DisplayInfo? { displays.indices.contains(index) ? displays[index] : nil }

    public func handle(_ message: ClientMessage) {
        switch message {
        case .subscribe, .ping, .log, .subscribeStreams, .windows, .raiseWindow, .virtualDisplay, .dimPhysical, .apps, .app, .spotlight, .open,
             .dictationStart, .dictationStop:
            break // owned by the server
        case let .move(d, x, y):
            guard let disp = display(d) else { return }
            move(to: disp.globalPoint(x: x, y: y))
        case let .button(d, button, down, x, y):
            guard let disp = display(d) else { return }
            press(button, down: down, at: disp.globalPoint(x: x, y: y))
        case let .moveWindow(w, x, y):
            guard let win = windows.first(where: { $0.id == w }) else { return }
            move(to: win.globalPoint(x: x, y: y))
        case let .buttonWindow(w, button, down, x, y):
            guard let win = windows.first(where: { $0.id == w }) else { return }
            if down { if let f = windowActivator { f(win.id, win.pid) } else { activator?(win.pid) } }
            press(button, down: down, at: win.globalPoint(x: x, y: y))
        case let .scroll(dx, dy):
            let sign: Double = invertScroll ? -1 : 1
            guard dx.isFinite, dy.isFinite else { return }
            let cap = Self.maxScroll
            let ix = Int((max(-cap, min(cap, dx)) * sign).rounded()), iy = Int((max(-cap, min(cap, dy)) * sign).rounded())
            if ix != 0 || iy != 0 { poster.scroll(dx: ix, dy: iy) }
        case let .magnify(delta):
            guard delta.isFinite else { return }
            let delta = max(-1, min(1, delta))
            if magnifyMode == .gesture { poster.magnify(delta: delta); return }
            magnifyAccumulator += delta
            var taps = 0
            while magnifyAccumulator >= Self.magnifyStep, taps < Self.maxMagnifyTaps { magnifyAccumulator -= Self.magnifyStep; tap("Equal", .cmd); taps += 1 }
            while magnifyAccumulator <= -Self.magnifyStep, taps < Self.maxMagnifyTaps { magnifyAccumulator += Self.magnifyStep; tap("Minus", .cmd); taps += 1 }
            magnifyAccumulator = max(-Self.magnifyStep, min(Self.magnifyStep, magnifyAccumulator))
        case let .swipe(dir):
            switch dir {
            case .left: tap("ArrowLeft", .ctrl)
            case .right: tap("ArrowRight", .ctrl)
            case .up: tap("ArrowUp", .ctrl)
            case .down: tap("ArrowDown", .ctrl)
            }
        case let .key(code, down, mods):
            if let m = KeyCodes.modifierKeys[code], let vk = KeyCodes.virtualKey(for: code) {
                if down { heldModifiers.insert(m); if !heldModifierCodes.contains(code) { heldModifierCodes.append(code) } }
                else { heldModifiers.remove(m); heldModifierCodes.removeAll { $0 == code } }
                poster.flagsChanged(code: vk, down: down, modifiers: heldModifiers)
            } else if let vk = KeyCodes.virtualKey(for: code) {
                poster.key(code: vk, down: down, modifiers: mods.union(heldModifiers))
            }
        case let .text(s):
            poster.text(s)
        }
    }

    private func move(to p: CGPoint) {
        lastPoint = p
        if let b = heldButton { poster.mouseDrag(to: p, button: b) } else { poster.mouseMove(to: p) }
    }

    private func press(_ button: MouseButton, down: Bool, at p: CGPoint) {
        lastPoint = p
        if down {
            let t = now()
            var count = 1
            if let last = lastDown, last.button == button, t - last.time <= Self.doubleClickInterval,
               hypot(Double(p.x - last.point.x), Double(p.y - last.point.y)) <= Self.doubleClickDistance {
                count = min(last.count + 1, 3)
            }
            lastDown = (button, p, t, count)
            heldButton = button
            poster.mouseButton(button, down: true, at: p, clickCount: count)
        } else {
            heldButton = nil
            poster.mouseButton(button, down: false, at: p, clickCount: lastDown?.count ?? 1)
        }
    }

    /// Called when a session ends: lets go of a held mouse button and any held modifier so nothing stays stuck.
    public func releaseAll() {
        if let b = heldButton {
            heldButton = nil
            poster.mouseButton(b, down: false, at: lastPoint, clickCount: lastDown?.count ?? 1)
        }
        for code in heldModifierCodes {
            if let m = KeyCodes.modifierKeys[code], let vk = KeyCodes.virtualKey(for: code) {
                heldModifiers.remove(m)
                poster.flagsChanged(code: vk, down: false, modifiers: heldModifiers)
            }
        }
        heldModifierCodes = []
        heldModifiers = []
        magnifyAccumulator = 0
    }

    private func tap(_ domCode: String, _ mods: Modifiers) {
        guard let vk = KeyCodes.virtualKey(for: domCode) else { return }
        poster.key(code: vk, down: true, modifiers: mods)
        poster.key(code: vk, down: false, modifiers: mods)
    }
}
