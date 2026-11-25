import CoreGraphics
import Foundation
import Testing
import GameCore
import simd
@testable import MapRendering

/// Forts (M3a §3, ART.md §11): each Fort the viewer knows of stands on its tile as a small star
/// fort, never on a tile the viewer has not explored, with the plants on its tile cleared.
@MainActor
@Suite struct FortArtTests {
    static let width = UnitLayeringTests.width, height = UnitLayeringTests.height

    /// The capital's scene with one Fort two tiles from it, in the woods where there are any.
    static func scene() throws -> (state: GameState, cities: [CityMarker], fort: HexCoord) {
        let (state, cities, _) = try CityFixture.scene(garrisons: false)
        let fort = try #require(CityFixture.forts(state, cities).first)
        return (state, cities, fort)
    }

    static func improvements(_ state: GameState, _ forts: [HexCoord]) -> [UInt8] {
        var kinds = [UInt8](repeating: 0, count: state.map.tileCount)
        for hex in forts { kinds[state.map.index(of: hex)!] = UInt8(Improvement.fort.rawValue) }
        return kinds
    }

    @Test func fortsDrawOnTheirTiles() throws {
        let (state, cities, fort) = try Self.scene()
        let r = try CityArtTests.view(state, cities, on: fort, scale: 0.6)
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(r, .units), around: fort, in: r, radius: 0.5) == 0)
        r.setImprovements(Self.improvements(state, [fort]))
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(r, .units), around: fort, in: r, radius: 0.5) > 1500)
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(r, .unitGround), around: fort, in: r, radius: 0.3, lift: 0) > 1000)
        // A tap on it picks the ground.
        let p = try #require(r.screenPoint(of: fort, lift: 0.1))
        #expect(r.hitTest(atViewPoint: p) == .ground(fort))
        // Gone again once the improvement is.
        r.setImprovements([])
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(r, .units), around: fort, in: r, radius: 0.5) == 0)
    }

    /// Only on explored tiles; out of sight, as last seen.
    @Test func unexploredFortsStayHidden() throws {
        var (state, cities, _) = try Self.scene()
        let own = state.units(of: PlayerID(0)).map(\.position), map = state.map
        let fort = try #require(map.coords(within: 6, of: cities[0].hex).filter { map.tile(at: $0)?.isLand == true }.max { a, b in
            own.map { map.distance($0, a) }.min()! < own.map { map.distance($0, b) }.min()!
        })
        let tile = try #require(map.index(of: fort))
        state.players[0].explored[tile] = false
        let hidden = try CityArtTests.view(state, [], on: fort, scale: 0.6, fog: true)
        hidden.setImprovements(Self.improvements(state, [fort]))
        try #require(hidden.fogLevel(fort) == 2)
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(hidden, .units), around: fort, in: hidden, radius: 0.5) == 0)
        state.players[0].explored[tile] = true
        let remembered = try CityArtTests.view(state, [], on: fort, scale: 0.6, fog: true)
        remembered.setImprovements(Self.improvements(state, [fort]))
        #expect(remembered.fogLevel(fort) < 2)
        #expect(try CityArtTests.covered(UnitLayeringTests.coverage(remembered, .units), around: fort, in: remembered, radius: 0.5) > 1500)
    }

    /// The plants standing on a Fort's tile hide; nothing changes away from it.
    @Test func plantsClearOffFortTiles() throws {
        let (state, cities, _) = try CityFixture.scene()
        let map = state.map
        let hex = try #require(map.coords(within: 4, of: cities[0].hex).first { hex in
            map.tile(at: hex)?.feature == .forest && cities.allSatisfy { map.distance($0.hex, hex) >= 2 }
        })
        let r = try CityArtTests.view(state, [], on: hex, scale: 0.6)
        let without = try UnitLayeringTests.coverage(r, .decor)
        r.setImprovements(Self.improvements(state, [hex]))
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
