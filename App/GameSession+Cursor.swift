import Foundation
import GameCore

// The keyboard's target cursor (a laptop's arrow keys). With one of the viewer's units
// selected, an arrow puts a cursor on the unit's tile and moves it a tile at a time; the tile
// under it is previewed as a tap there would be (the route and its turns, or the combat card
// over a target), and Return sends the unit. ← and → step west and east; ↑ and ↓ zigzag
// north and south so the cursor keeps to its column on screen; two arrows pressed together
// (↑ with ←, and so on) step diagonally; Shift jumps three tiles. Esc or Delete puts the
// cursor away. With nothing of the viewer's to move, the arrows pan the map.
extension GameSession {
    enum ArrowKey {
        case up, down, left, right

        var vertical: Bool { self == .up || self == .down }
    }

    /// Two arrows pressed this close together are one diagonal step.
    static let arrowChord: Duration = .milliseconds(150)
    /// After Return sends a unit, a second Return this soon does not end the turn.
    static let returnGuard: Duration = .milliseconds(500)

    /// The unit the cursor moves for: the viewer's own selected unit, while input is enabled.
    private var cursorUnit: GameCore.Unit? {
        guard isInputEnabled, let unit = selectedUnit, unit.owner == viewer else { return nil }
        return unit
    }

    /// An arrow key: moves the cursor for the selected unit, else pans the map.
    func arrow(_ key: ArrowKey, fast: Bool) {
        noteMapTouched()
        guard let unit = cursorUnit else {
            panMap(key, fast: fast)
            return
        }
        let now = ContinuousClock.now
        // The second arrow of a chord: undo the first one's step and step diagonally instead.
        if !fast, let last = lastArrow, !last.combined, last.key.vertical != key.vertical, now - last.time < Self.arrowChord {
            let (v, h) = last.key.vertical ? (last.key, key) : (key, last.key)
            let direction: HexDirection = switch (v, h) {
            case (.up, .left): .northWest
            case (.up, _): .northEast
            case (_, .left): .southWest
            default: .southEast
            }
            lastArrow = (key, now, last.from, true)
            moveCursor(to: last.from.neighbor(direction))
            return
        }
        let start = keyCursor ?? unit.position
        var hex = start
        for _ in 0..<(fast ? 3 : 1) { hex = Self.step(hex, key) }
        lastArrow = (key, now, start, false)
        moveCursor(to: hex)
    }

    /// One arrow's step from `hex`: east or west, or up or down a row in the same offset
    /// column (alternately north-east and north-west), so the cursor runs straight on screen.
    private static func step(_ hex: HexCoord, _ key: ArrowKey) -> HexCoord {
        let o = hex.offset
        switch key {
        case .left: return hex.neighbor(.west)
        case .right: return hex.neighbor(.east)
        case .up: return OffsetCoord(col: o.col, row: o.row + 1).hex
        case .down: return OffsetCoord(col: o.col, row: o.row - 1).hex
        }
    }

    private func moveCursor(to hex: HexCoord) {
        guard let cursor = view.normalize(hex), let unit = cursorUnit else { return }
        keyCursor = cursor
        previewCursor(cursor, for: unit)
        keepInSight(cursor)
    }

    /// Shows what Return would do at the cursor: strike a marked target (the combat card),
    /// else take the route there; nothing on the unit's own tile or where it has no route
    /// (Return then says why, so sweeping across water stays quiet).
    private func previewCursor(_ cursor: HexCoord, for unit: GameCore.Unit) {
        if cursor == unit.position {
            clearPreviews()
        } else if let option = attackOptions().first(where: { $0.target == cursor }) {
            if pendingAttack?.option.target != cursor { previewAttack(option) }
        } else if let path = view.path(for: unit.id, to: cursor), !path.steps.isEmpty {
            previewPath(for: unit, to: cursor)
        } else {
            clearPreviews()
        }
    }

    /// Brings the cursor back into view when it nears the view's edge.
    private func keepInSight(_ hex: HexCoord) {
        let size = renderer.camera.viewSize
        let w = CGFloat(size.x), h = CGFloat(size.y)
        if let p = renderer.screenPoint(of: hex), p.x > w * 0.15, p.x < w * 0.85, p.y > h * 0.2, p.y < h * 0.8 { return }
        renderer.centerCamera(on: hex)
    }

    /// The arrows with nothing to move: the map scrolls a step (Shift, a long one).
    private func panMap(_ key: ArrowKey, fast: Bool) {
        let size = renderer.camera.viewSize
        let c = CGPoint(x: CGFloat(size.x) / 2, y: CGFloat(size.y) / 2), d: CGFloat = fast ? 320 : 110
        let to: CGPoint = switch key {
        case .left: CGPoint(x: c.x + d, y: c.y)
        case .right: CGPoint(x: c.x - d, y: c.y)
        case .up: CGPoint(x: c.x, y: c.y + d)
        case .down: CGPoint(x: c.x, y: c.y - d)
        }
        renderer.pan(from: c, to: to)
    }

    /// Return: carries out what is previewed (the cursor's target, or a route or strike a tap
    /// previewed), else ends the turn, asking first as always while units still need orders. A
    /// Return straight after one that sent a unit is ignored, so a double press does not end
    /// the turn by accident.
    func returnKey() {
        if keyCursor != nil || pendingPath != nil || pendingAttack != nil {
            confirmCursor()
            return
        }
        if let sent = lastKeyConfirm, ContinuousClock.now - sent < Self.returnGuard { return }
        requestEndTurn()
    }

    private func confirmCursor() {
        let cursor = keyCursor
        if pendingAttack != nil {
            keyCursor = nil
            confirmAttack()
        } else if pendingPath != nil, selectedUnit != nil {
            keyCursor = nil
            confirmPath()
        } else if let cursor, let unit = cursorUnit, cursor != unit.position {
            // No route there: say why, and leave the cursor where it is.
            showRouteRefusal(for: unit, to: cursor)
            return
        } else {
            keyCursor = nil
            return
        }
        lastKeyConfirm = .now
    }
}
