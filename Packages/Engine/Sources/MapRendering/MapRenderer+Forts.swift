import CoreGraphics
import GameCore
import simd

// Forts (M3a §3, the Fort improvement; ART.md §11 "Forts"): each Fort the viewer knows of is
// drawn on its tile as a small star fort, the same rampart a city's Star Fort has (low brick
// faces, a bastion to each quarter, a wet ditch, a gate with a flag), scaled down to stand
// round the unit holding it, a powder magazine at the back of its parade ground. The unit pass draws it the way it draws cities: just behind the
// units on its tile, so they stand inside it.
//
// - Forts come from the improvements as the viewer knows them (`setImprovements`); none on a
//   tile the viewer has not explored, and out of sight they take the explored-fog look.
// - The flag flies the colour of the tile's territory owner (`setTerritory`), white on
//   unclaimed land.
// - Inside, a trodden parade ground (`fortGround`, with the ground layer).
// - The plants standing on its tile hide (`TileBits.tribalVillage`); its relief stays.
// - Zoomed out to strategic scale it fades with the figures.
// - A tap on one picks the ground: nothing of it is a tap target.

/// A Fort drawn this frame.
struct ShownFort {
    var tile: Int
    /// Its hex centre (world, the copy nearest the camera).
    var center: SIMD2<Float>
    /// Explored but out of sight: drawn as last seen, dimmed.
    var fogged: Bool
    /// The flag's colour.
    var color: SIMD3<Float>
}

extension MapRenderer {
    /// A Fort's size against a city's Star Fort.
    static let fortScale: Float = 0.6
    /// A Fort's pieces, back to front (feet relative to the hex centre at `fortScale`, tile
    /// sizes, y north).
    static let fortPieces: [CityLayout.Placed] = [
        .init(piece: .starWallBackLeft, at: .zero), .init(piece: .starWallBackRight, at: .zero),
        .init(piece: .magazine, at: [0.2, 0.3], scale: 1.35),
        .init(piece: .starWallFrontLeft, at: .zero), .init(piece: .starWallFrontRight, at: .zero),
        .init(piece: .fortGate, at: [0, -Float(SettlementPiece.starCurtain) - 0.03]),
    ]

    /// The tiles holding a Fort the viewer knows of.
    func fortTiles() -> [Int] {
        let fort = UInt8(Improvement.fort.rawValue)
        return inputs.improvements.indices.filter { inputs.improvements[$0] == fort }
    }

    /// The Forts to draw this frame: known to the viewer, on explored tiles, near the view.
    func shownForts(bounds: (lo: SIMD2<Float>, hi: SIMD2<Float>)?) -> [ShownFort] {
        let tiles = fortTiles()
        guard !tiles.isEmpty else { return [] }
        let s = Float(layout.size)
        var shown: [ShownFort] = []
        for tile in tiles {
            let hex = state.map.coord(at: tile)
            let fog = fogLevel(hex)
            guard fog < 2 else { continue }
            let c = Self.vec(layout.center(of: hex))
            let x = Float(layout.nearestCopy(of: CGFloat(c.x), to: CGFloat(camera.target.x)))
            if let bounds, x < bounds.lo.x - 1.5 * s || x > bounds.hi.x + 1.5 * s || c.y < bounds.lo.y - 2 * s || c.y > bounds.hi.y + 1.5 * s {
                continue
            }
            let owner = tile < inputs.territory.count ? Int(inputs.territory[tile]) : 0
            let color = owner > 0 ? Palette.playerStyle(owner - 1).rgb : SIMD3<Float>(0.94, 0.92, 0.86)
            shown.append(ShownFort(tile: tile, center: [x, c.y], fogged: fog == 1, color: color))
        }
        return shown
    }

    /// A Fort's trodden parade ground inside its rampart, flat on its hex (the unit pass's
    /// ground layer, under the decorations): a city's ground, smaller, tinted toward the terrain.
    func fortGround(_ fort: ShownFort, table: TownAtlasTable, opacity: Float) -> SpriteInstance {
        let s = cityUnit() * Self.fortScale
        let tint = Self.groundTint(state.map.tiles[fort.tile].terrain)
        let size = 1.75 * s
        return SpriteInstance(position: [fort.center.x, fort.center.y, 0, -1], sizeAnchor: [size, size, 0.5, 0.5],
                              uv: table.ground, tint: SIMD4(tint, 0.75 * opacity),
                              flags: [0, CitySpriteKind.ground.rawValue, fort.fogged ? 1 : 0, 0])
    }

    /// A Fort's pieces in drawing order, its flag in the owner's colour.
    func fortPieces(_ fort: ShownFort, table: TownAtlasTable, opacity: Float) -> [SpriteInstance] {
        let s = cityUnit() * Self.fortScale
        return Self.fortPieces.map { placed in
            let quad = table.quad(placed.piece, edge: placed.piece.edge * placed.scale * s)
            return SpriteInstance(position: [fort.center.x + placed.at.x * s, fort.center.y + placed.at.y * s, 0, 0],
                                  sizeAnchor: quad.sizeAnchor, uv: quad.uv, tint: SIMD4(fort.color, opacity),
                                  flags: [1, CitySpriteKind.piece.rawValue, fort.fogged ? 1 : 0, table.team[placed.piece] ?? 0])
        }
    }

    /// Where a shown Fort's figure group stands for the layering (`UnitFrame.Figures`): the
    /// front of its rampart, and the ring's middle and radius (world units).
    func fortFront(_ fort: ShownFort) -> (feet: SIMD2<Float>, ring: SIMD3<Float>) {
        let r = Float(SettlementPiece.starCurtain) * cityUnit() * Self.fortScale
        return ([fort.center.x, fort.center.y - r], SIMD3(fort.center, r))
    }
}
