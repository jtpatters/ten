import CoreGraphics
import Foundation
import Testing
import GameCore
import simd
@testable import MapRendering

/// Quarters (M2 §5.3, ART.md §11): each drawn on its own tile from the settlement kit, its
/// yard from the day it is placed and its buildings as they are raised, never on a tile the
/// viewer has not explored, with the plants on its tile cleared.
@MainActor
@Suite struct QuarterArtTests {
    static let width = UnitLayeringTests.width, height = UnitLayeringTests.height

    /// Every kind shows its yard alone while nothing is built, and each of its buildings once
    /// raised; the same quarter on the same tile always looks the same.
    @Test func quartersShowTheirYardAndBuildings() throws {
        for (kind, art) in MapRenderer.quarterArt {
            let empty = QuarterMarker(hex: HexCoord(q: 4, r: 6), city: 1, owner: PlayerID(0), kind: kind)
            let bare = MapRenderer.quarterLayout(empty, tile: 77).pieces.map(\.piece)
            #expect(bare.contains(art.yard), "\(kind)'s yard")
            for b in art.buildings { #expect(!bare.contains(b.piece), "\(kind) shows \(b.piece) unbuilt") }
            for b in art.buildings {
                var one = empty
                one.buildings = [b.id]
                #expect(MapRenderer.quarterLayout(one, tile: 77).pieces.filter { $0.piece == b.piece }.count == 1, "\(kind) shows \(b.id)")
            }
            var all = empty
            all.buildings = Set(art.buildings.map(\.id))
            let full = MapRenderer.quarterLayout(all, tile: 77).pieces
            for b in art.buildings { #expect(full.contains { $0.piece == b.piece }, "\(kind) with all its buildings shows \(b.id)") }
            // Back to front, inside the tile.
            #expect(full.map(\.at.y) == full.map(\.at.y).sorted(by: >))
            #expect(full.allSatisfy { simd_length($0.at) < 0.55 })
            let again = MapRenderer.quarterLayout(all, tile: 77).pieces
            #expect(again.map(\.piece) == full.map(\.piece) && again.map(\.at) == full.map(\.at))
        }
        // A harbor stands on the water: no trodden ground.
        let harbor = QuarterMarker(hex: HexCoord(q: 4, r: 6), city: 1, owner: PlayerID(0), kind: "harbor", buildings: ["lighthouse"])
        #expect(MapRenderer.quarterLayout(harbor, tile: 5).ground == 0)
        #expect(MapRenderer.quarterLayout(QuarterMarker(hex: HexCoord(q: 4, r: 6), city: 1, owner: PlayerID(0), kind: "campus"), tile: 5).ground > 0)
    }

    /// A land quarter next to a city: a tile beside it, two away.
    static func scene() throws -> (state: GameState, city: CityMarker, quarter: QuarterMarker) {
        let (state, cities, _) = try CityFixture.scene()
        let city = cities[1]
        let map = state.map
        let hex = try #require(map.coords(within: 2, of: city.hex).first { hex in
            guard map.distance(hex, city.hex) == 2, let t = map.tile(at: hex) else { return false }
            return t.isLand && t.elevation != .mountains && state.units(at: hex).isEmpty
                && cities.allSatisfy { map.distance($0.hex, hex) >= 2 }
        })
        return (state, city, QuarterMarker(hex: hex, city: city.id, owner: city.owner, kind: "campus", buildings: ["library", "university"]))
    }

    @Test func quartersDrawOnTheirTiles() throws {
        let (state, city, quarter) = try Self.scene()
        let r = try CityArtTests.view(state, [city], on: quarter.hex, scale: 0.6)
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(r, .units), around: quarter.hex, in: r, radius: 0.5) == 0)
        r.setQuarters([quarter])
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(r, .units), around: quarter.hex, in: r, radius: 0.5) > 2000)
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(r, .unitGround), around: quarter.hex, in: r, radius: 0.4, lift: 0) > 1500)
        // A tap on it picks the ground.
        let p = try #require(r.screenPoint(of: quarter.hex, lift: 0.2))
        #expect(r.hitTest(atViewPoint: p) == .ground(quarter.hex))
    }

    /// Only on explored tiles; out of sight, as last seen.
    @Test func unexploredQuartersStayHidden() throws {
        var (state, city, quarter) = try Self.scene()
        // The land tile near the scene farthest from the viewer's units, out of their sight.
        let own = state.units(of: PlayerID(0)).map(\.position), map = state.map
        quarter.hex = try #require(map.coords(within: 6, of: city.hex).filter { map.tile(at: $0)?.isLand == true }.max { a, b in
            own.map { map.distance($0, a) }.min()! < own.map { map.distance($0, b) }.min()!
        })
        let tile = try #require(state.map.index(of: quarter.hex))
        state.players[0].explored[tile] = false
        let hidden = try CityArtTests.view(state, [city], on: quarter.hex, scale: 0.6, fog: true)
        hidden.setQuarters([quarter])
        try #require(hidden.fogLevel(quarter.hex) == 2)
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(hidden, .units), around: quarter.hex, in: hidden, radius: 0.5) == 0)
        state.players[0].explored[tile] = true
        let remembered = try CityArtTests.view(state, [city], on: quarter.hex, scale: 0.6, fog: true)
        remembered.setQuarters([quarter])
        #expect(remembered.fogLevel(quarter.hex) < 2)
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(remembered, .units), around: quarter.hex, in: remembered, radius: 0.5) > 2000)
    }

    /// The plants standing on a quarter's tile hide; nothing changes away from it.
    @Test func plantsClearOffQuarterTiles() throws {
        let (state, cities, _) = try CityFixture.scene()
        let map = state.map
        let hex = try #require(map.coords(within: 4, of: cities[0].hex).first { hex in
            map.tile(at: hex)?.feature == .forest && cities.allSatisfy { map.distance($0.hex, hex) >= 2 }
        })
        let quarter = QuarterMarker(hex: hex, city: cities[0].id, owner: cities[0].owner, kind: "workshop")
        let r = try CityArtTests.view(state, [], on: hex, scale: 0.6)
        let without = try UnitLayeringTests.coverage(r, .decor)
        r.setQuarters([quarter])
        let with = try UnitLayeringTests.coverage(r, .decor)
        let c = try #require(r.screenPoint(of: hex))
        let size = 2 * Float(r.layout.size) / Float(r.camera.scale)
        var cleared = 0, far = 0
        for y in 0..<Self.height {
            for x in 0..<Self.width {
                let i = y * Self.width + x
                guard abs(with[i] - without[i]) > 0.1 else { continue }
                let dx = Float(x) - Float(c.x) * 2, dy = Float(y) - Float(c.y) * 2
                if dx > -1.1 * size, dx < 1.5 * size, dy > -2.2 * size, dy < 1.6 * size { cleared += 1 } else { far += 1 }
            }
        }
        #expect(cleared > 1500, "only \(cleared) pixels of plants cleared")
        #expect(far == 0)
    }
}
