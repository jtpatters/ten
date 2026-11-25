import CoreGraphics
import GameCore
import simd

// Quarters (M2 §5.3, ART.md §11 "Quarters"): each built quarter is drawn on its own tile from
// the settlement kit (`SettlementSprites+Civic.swift`) by the unit pass, the way cities and
// tribal villages are: its yard (the campus's schoolhouse, the market's loaded cart, the
// workshop's timber yard, the harbor's pier, the barracks' drill yard, the theater's stage, the
// arena's tiltyard, or the aqueduct itself), standing from the day the quarter is placed, and
// the buildings raised in it as they are built, on a little trodden ground (none on the water).
//
// - Only the markers the App passes are drawn (`setQuarters`), never on tiles the viewer has
//   not explored; on explored tiles out of sight they take the explored-fog look, as last seen.
// - The plants standing on a quarter's tile hide (`TileBits.tribalVillage`); its relief stays.
// - A pillaged quarter smokes over its tallest piece while in sight.
// - Zoomed out to strategic scale the pieces fade with the figures; the App's quarter glyph
//   marks it there.
// - A tap on one picks the ground: nothing of it is a tap target.

/// A quarter as the kit puts it together.
struct QuarterLayout {
    /// Its pieces, back to front (feet relative to the hex centre, tile sizes, y north).
    var pieces: [CityLayout.Placed] = []
    /// The trodden ground's width (tile sizes), 0 for none (on the water).
    var ground: Float = 0
    /// Whether the plan is mirrored (east for west), as its ground is drawn too.
    var mirrored = false
    /// Where smoke rises from while it lies pillaged: x and y (north) of the tallest piece's
    /// foot and its height, tile sizes.
    var top = SIMD3<Float>(0, 0, 0.3)
}

/// A quarter drawn this frame.
struct ShownQuarter {
    var marker: QuarterMarker
    var tile: Int
    /// Its hex centre (world, the copy nearest the camera).
    var center: SIMD2<Float>
    /// Explored but out of sight: drawn as last seen, dimmed.
    var fogged: Bool
    var layout: QuarterLayout
}

extension MapRenderer {
    /// What each quarter kind shows (rules ids): its yard, and its buildings with their pieces,
    /// each either big (standing at the back of the tile) or not.
    static let quarterArt: [QuarterKind: (yard: SettlementPiece, buildings: [(id: BuildingID, piece: SettlementPiece, big: Bool)])] = [
        "campus": (.schoolhouse, [("university", .university, true), ("library", .library, false)]),
        "market": (.marketYard, [("market", .market, false), ("bank", .bank, false)]),
        "workshop": (.workshopYard, [("workshop", .workshop, false)]),
        "harbor": (.pier, [("lighthouse", .lighthouse, false)]),
        "barracks": (.drillYard, [("barracks", .barracks, false), ("stable", .stable, false)]),
        "theater": (.stage, [("amphitheater", .amphitheater, true), ("museum", .museum, true)]),
        "arena": (.tiltyard, [("arena", .arena, true)]),
        "aqueduct": (.aqueduct, []),
    ]
    /// The kinds whose tiles also hold a house or two: the town spilling out into them.
    static let urbanQuarters: Set<QuarterKind> = ["campus", "market", "workshop", "theater"]
    /// A quarter's trodden ground (tile sizes), a little smaller than a village's.
    static let quarterGroundSize: Float = 1.2
    /// The ring a quarter's pieces stand in for the layering (`UnitFrame.Figures`): its middle
    /// above the hex centre and its radius (tile sizes).
    static let quarterRing: SIMD2<Float> = [0.12, 0.45]

    // MARK: Layout

    /// A quarter's pieces from its kind, its buildings and its tile (which seeds the mirror
    /// image of the plan, small offsets and its houses). A big building stands at the back of
    /// the tile, others either side of the middle, the yard where room is left (in the middle
    /// while nothing is built), and on an urban quarter's tile a house at a back corner when
    /// the back is free. A harbor's pier and lighthouse stand on the water with no ground.
    static func quarterLayout(_ quarter: QuarterMarker, tile: Int) -> QuarterLayout {
        let seed = UInt64(truncatingIfNeeded: tile) &* 0x9E37_79B9_7F4A_7C15 &+ 0x0A27_E125
        func roll(_ k: Int) -> Float {
            var x = seed &+ UInt64(k) &* 0xBF58_476D_1CE4_E5B9
            x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
            x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
            x ^= x >> 31
            return Float(x >> 40) / Float(1 << 24)
        }
        let flip: Float = roll(0) < 0.5 ? 1 : -1
        var out = QuarterLayout(mirrored: flip < 0)
        var pieces: [CityLayout.Placed] = []
        func put(_ piece: SettlementPiece, _ at: SIMD2<Float>, scale: Float = 1, slot: Int) {
            let jitter = SIMD2(roll(10 + slot) - 0.5, roll(30 + slot) - 0.5) * 0.03
            pieces.append(.init(piece: piece, at: SIMD2(at.x * flip, at.y) + jitter, scale: scale))
        }
        let art = quarterArt[quarter.kind] ?? (.schoolhouse, [])
        let built = art.buildings.filter { quarter.buildings.contains($0.id) }
        switch quarter.kind {
        case "harbor":
            put(.pier, [-0.1, -0.06], slot: 1)
            if !built.isEmpty { put(.lighthouse, [0.28, 0.16], slot: 2) }
        case "aqueduct":
            out.ground = 1.05
            put(.aqueduct, [0, 0.04], scale: 0.95, slot: 1)
        default:
            out.ground = quarterGroundSize
            let big = built.filter(\.big), small = built.filter { !$0.big }
            if big.count == 2 {
                // A theater with both: the amphitheater at the back, the museum before it.
                put(big[0].piece, [-0.17, 0.24], scale: 0.76, slot: 1)
                put(big[1].piece, [0.24, -0.08], scale: 0.66, slot: 2)
            } else if let b = big.first {
                put(b.piece, [0, b.piece == .arena ? 0.1 : 0.2], scale: b.piece == .arena ? 1 : 0.86, slot: 1)
            }
            let sides: [SIMD2<Float>] = [[-0.31, 0.0], [0.32, -0.02]]
            for (i, s) in small.enumerated() { put(s.piece, sides[i], slot: 3 + i) }
            // The yard: in the middle while nothing is built, else where there is room.
            if built.isEmpty {
                put(art.yard, [0.02, 0.1], scale: 1.35, slot: 5)
            } else if big.count < 2, !(big.first?.piece == .arena) {
                if small.count < 2 {
                    put(art.yard, sides[small.count], scale: big.isEmpty ? 1 : 0.9, slot: 5)
                } else if big.isEmpty {
                    put(art.yard, [0.02, 0.32], scale: 0.95, slot: 5)
                }
            }
            if urbanQuarters.contains(quarter.kind), big.isEmpty, !(small.count == 2) {
                let corner: SIMD2<Float> = roll(1) < 0.5 ? [-0.36, 0.36] : [0.37, 0.34]
                let houses = eraKit(quarter.era).houses[1]
                put(houses[Int(roll(2) * Float(houses.count)) % houses.count], corner, scale: 0.9, slot: 6)
            }
        }
        pieces.sort { $0.at.y > $1.at.y }
        out.pieces = pieces
        // The tallest piece on screen, for smoke.
        let depth = Float(SettlementSprite.depth)
        var best = -Float.infinity
        for placed in pieces {
            guard let box = SettlementSprite.bounds[placed.piece] else { continue }
            let top = (box.w - placed.piece.foot.y) * placed.piece.edge * placed.scale
            if placed.at.y * depth + top > best {
                best = placed.at.y * depth + top
                out.top = SIMD3(placed.at.x, placed.at.y, top * 0.8)
            }
        }
        return out
    }

    // MARK: Shown

    /// The quarters to draw this frame: known to the viewer, on explored tiles, near the view.
    func shownQuarters(bounds: (lo: SIMD2<Float>, hi: SIMD2<Float>)?) -> [ShownQuarter] {
        guard !inputs.quarters.isEmpty else { return [] }
        let s = Float(layout.size)
        var shown: [ShownQuarter] = []
        for quarter in inputs.quarters {
            guard let tile = state.map.index(of: quarter.hex) else { continue }
            let fog = fogLevel(quarter.hex)
            guard fog < 2 else { continue }
            let c = Self.vec(layout.center(of: quarter.hex))
            let x = Float(layout.nearestCopy(of: CGFloat(c.x), to: CGFloat(camera.target.x)))
            if let bounds, x < bounds.lo.x - 1.5 * s || x > bounds.hi.x + 1.5 * s || c.y < bounds.lo.y - 2 * s || c.y > bounds.hi.y + 1.5 * s {
                continue
            }
            shown.append(ShownQuarter(marker: quarter, tile: tile, center: [x, c.y], fogged: fog == 1, layout: quarterLayout(quarter, tile: tile)))
        }
        return shown
    }

    /// A quarter's layout, cached.
    func quarterLayout(_ quarter: QuarterMarker, tile: Int) -> QuarterLayout {
        if let cached = cityArt.quarterLayouts[quarter] { return cached }
        let built = Self.quarterLayout(quarter, tile: tile)
        if cityArt.quarterLayouts.count > 512 { cityArt.quarterLayouts.removeAll() }
        cityArt.quarterLayouts[quarter] = built
        return built
    }

    // MARK: Instances

    /// A quarter's trodden ground, flat on its hex (the unit pass's ground layer, under the
    /// decorations): a city's ground, smaller, tinted toward the terrain and mirrored with the
    /// plan. None on the water.
    func quarterGround(_ quarter: ShownQuarter, table: TownAtlasTable, opacity: Float) -> SpriteInstance? {
        guard quarter.layout.ground > 0 else { return nil }
        let s = cityUnit()
        let tint = Self.groundTint(state.map.tiles[quarter.tile].terrain)
        let size = quarter.layout.ground * s
        return SpriteInstance(position: [quarter.center.x, quarter.center.y + 0.04 * s, 0, -1],
                              sizeAnchor: [quarter.layout.mirrored ? -size : size, size, 0.5, 0.5],
                              uv: table.ground, tint: SIMD4(tint, 0.8 * opacity),
                              flags: [0, CitySpriteKind.ground.rawValue, quarter.fogged ? 1 : 0, 0])
    }

    /// A quarter's pieces in drawing order, team paint in the owner's colour.
    func quarterPieces(_ quarter: ShownQuarter, table: TownAtlasTable, opacity: Float) -> [SpriteInstance] {
        let s = cityUnit()
        let color = Palette.playerStyle(quarter.marker.owner.rawValue).rgb
        return quarter.layout.pieces.map { placed in
            let quad = table.quad(placed.piece, edge: placed.piece.edge * placed.scale * s)
            return SpriteInstance(position: [quarter.center.x + placed.at.x * s, quarter.center.y + placed.at.y * s, 0, 0],
                                  sizeAnchor: quad.sizeAnchor, uv: quad.uv, tint: SIMD4(color, opacity),
                                  flags: [1, CitySpriteKind.piece.rawValue, quarter.fogged ? 1 : 0, table.team[placed.piece] ?? 0])
        }
    }

    /// Smoke over a pillaged quarter's tallest piece while in sight.
    func quarterSmoke(_ quarter: ShownQuarter, opacity: Float) -> [SpriteInstance] {
        guard quarter.marker.pillaged, !quarter.fogged else { return [] }
        let s = cityUnit(), up = camera.up, top = quarter.layout.top
        let lift = top.z * s
        return [SpriteInstance(position: [quarter.center.x + top.x * s, quarter.center.y + top.y * s + up.y * lift, up.z * lift, -1],
                               sizeAnchor: [0.5 * s, 1.15 * s, 0.5, 0.04], uv: .zero, tint: [1, 1, 1, opacity * 0.85],
                               flags: [1, CitySpriteKind.smoke.rawValue, 0, Float(quarter.tile % 7) * 0.37])]
    }

    /// Where a shown quarter's figure group stands for the layering (`UnitFrame.Figures`): the
    /// front of the ring its pieces stand in, and the ring's middle and radius (world units).
    func quarterFront(_ quarter: ShownQuarter) -> (feet: SIMD2<Float>, ring: SIMD3<Float>) {
        let s = cityUnit(), middle = quarter.center + [0, Self.quarterRing.x * s], r = Self.quarterRing.y * s
        return ([middle.x, middle.y - r], SIMD3(middle, r))
    }
}
