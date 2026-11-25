import CoreGraphics
import Foundation
import Testing
import GameCore
import MapGen
@testable import MapRendering

/// Every resource's art (M2 §3.1), for judging it: painted large on a sheet, and on the map on
/// the terrain it is found on, close up and at standard zoom. Runs only when RENDER_OUT is set:
///
///     RENDER_OUT=/some/dir swift test --filter ResourceArt
@MainActor
@Suite(.enabled(if: ProcessInfo.processInfo.environment["RENDER_OUT"] != nil))
struct ResourceArt {
    /// The terrain each resource is shown on (one of its MapGen sites).
    static func site(_ r: Resource) -> (Terrain, Elevation, Feature) {
        switch r {
        case .wheat, .wine, .ivory: (.plains, .flat, .none)
        case .rice, .cattle, .horses: (.grassland, .flat, .none)
        case .sheep: (.grassland, .hills, .none)
        case .deer, .silk: (.grassland, .flat, .forest)
        case .furs: (.tundra, .flat, .forest)
        case .stone, .iron: (.plains, .hills, .none)
        case .fish, .pearls: (.coast, .flat, .none)
        case .bananas, .spices: (.grassland, .flat, .jungle)
        case .incense, .salt, .niter: (.desert, .flat, .none)
        }
    }

    /// The art painted large, five to a row, on a patch of ground or water like its site's.
    @Test func sheet() throws {
        let unit: CGFloat = 220, cellW: CGFloat = 320, cellH: CGFloat = 250, cols = 5
        let rows = (Resource.allCases.count + cols - 1) / cols
        let width = Int(cellW) * cols, height = Int(cellH) * rows
        let ctx = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                         space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        for (k, r) in Resource.allCases.enumerated() {
            let x = CGFloat(k % cols) * cellW, y = CGFloat(rows - 1 - k / cols) * cellH
            let ground: CGColor = switch Self.site(r).0 {
            case .coast: CGColor(srgbRed: 0.30, green: 0.48, blue: 0.56, alpha: 1)
            case .desert: CGColor(srgbRed: 0.84, green: 0.74, blue: 0.54, alpha: 1)
            case .tundra: CGColor(srgbRed: 0.62, green: 0.62, blue: 0.52, alpha: 1)
            case .plains: CGColor(srgbRed: 0.72, green: 0.68, blue: 0.42, alpha: 1)
            default: CGColor(srgbRed: 0.50, green: 0.62, blue: 0.34, alpha: 1)
            }
            ctx.setFillColor(ground)
            ctx.fill(CGRect(x: x + 2, y: y + 2, width: cellW - 4, height: cellH - 4))
            let art = DecorArt.resource(r)
            let aspect = art.shape.aspect
            art.paint(in: CGRect(x: x + (cellW - unit * aspect) / 2, y: y + (cellH - unit) / 2, width: unit * aspect, height: unit), ctx: ctx)
        }
        MapRendererTests.save(try #require(ctx.makeImage()), "g13-resources-sheet.png")
    }

    /// The resources on the map, each on its own tile of its site's terrain with open
    /// grassland between them, known to the viewer.
    @Test func onTheMap() throws {
        let generated = MapGenerator.generate(MapGenSettings(size: .small, seed: 42))
        var state = GameState.newGame(seed: 42, map: generated.map, startPositions: generated.startPositions)
        let starts = state.units.map(\.position)
        let cols = 5, span = (cols * 2 - 1, 7)
        func hex(_ origin: HexCoord, _ dq: Int, _ dr: Int) -> HexCoord? {
            state.map.normalize(HexCoord(q: origin.q + dq - (dr + 1) / 2, r: origin.r + dr))
        }
        let origin = try #require((0..<state.map.tileCount).map { state.map.coord(at: $0) }.first { o in
            o.r > 3 && o.r + span.1 < state.map.height - 3 && starts.allSatisfy { state.map.distance($0, o) > 12 }
        })
        for dr in 0..<span.1 {
            for dq in 0..<span.0 {
                let h = try #require(hex(origin, dq, dr))
                let i = try #require(state.map.index(of: h))
                state.map[index: i] = Tile(terrain: .grassland)
            }
        }
        var known = [UInt8](repeating: 0, count: state.map.tileCount)
        for (k, r) in Resource.allCases.enumerated() {
            let h = try #require(hex(origin, 2 * (k % cols), 2 * (k / cols)))
            let i = try #require(state.map.index(of: h))
            let (terrain, elevation, feature) = Self.site(r)
            state.map[index: i] = Tile(terrain: terrain, elevation: elevation, feature: feature, resource: r)
            known[i] = r.rawValue
        }
        let middle = try #require(hex(origin, span.0 / 2, span.1 / 2))
        for (name, scale, at) in [("standard", 1.0, middle), ("close-a", 0.4, try #require(hex(origin, 2, 1))),
                                  ("close-b", 0.4, try #require(hex(origin, 6, 1))), ("close-c", 0.4, try #require(hex(origin, 2, 5))),
                                  ("close-d", 0.4, try #require(hex(origin, 6, 5)))] as [(String, CGFloat, HexCoord)] {
            let r = MapRenderer(state: state, viewer: PlayerID(0))
            r.fogEnabled = false
            r.animationTime = 5
            r.setResources(known)
            _ = r.renderImage(width: 1600, height: 1100)
            r.setCameraScale(scale)
            r.centerCamera(on: at, animated: false)
            MapRendererTests.save(try #require(r.renderImage(width: 1600, height: 1100)), "g13-resources-\(name).png")
        }
    }
}
