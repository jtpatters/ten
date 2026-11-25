import GameCore
import MapRendering

/// Builds the renderer's world inputs from what the viewer knows (M1 §11, §15): cities and
/// their quarters, territory, improvements, resources, roads, pillaged tiles and tribal villages from the viewer's `PlayerView` (own cities live,
/// foreign ones and tribal villages out of sight as last seen), or from the live state in
/// diagnostic mode (fog off). Called after a state change, never per frame; the renderer ignores
/// inputs that did not change.
@MainActor
enum MapAdapter {
    static func syncWorld(_ renderer: MapRenderer, state: GameState, viewer: PlayerID, diagnostic: Bool) {
        let view = state.view(for: viewer)
        if diagnostic {
            renderer.setCities(state.cities.map { marker(for: $0, era: state.styleEra(of: $0.owner), rules: state.rules) })
            renderer.setQuarters(state.cities.flatMap { city in
                quarterMarkers(city: city.id.rawValue, owner: city.owner, quarters: city.quarters ?? [], buildings: city.buildings,
                               era: state.styleEra(of: city.owner), rules: state.rules)
            })
            renderer.setTerritory((0..<state.map.tileCount).map { t in state.tileOwner(t).map { UInt8($0.rawValue + 1) } ?? 0 })
            renderer.setImprovements(state.map.tiles.map { $0.improvement?.rawValue ?? 0 })
            renderer.setResources(state.map.tiles.map { $0.resource?.rawValue ?? 0 })
            renderer.setRoads(state.map.tiles.map(\.hasRoad))
            renderer.setPillaged(state.map.tiles.indices.filter { state.map.tiles[$0].isPillaged }.map { state.map.coord(at: $0) })
        } else {
            renderer.setCities(view.knownCities.map { marker(for: $0, rules: state.rules) })
            // Quarters on explored tiles, as their city was last seen (own ones live).
            renderer.setQuarters(view.knownCities.flatMap { city in
                quarterMarkers(city: city.id.rawValue, owner: city.owner, quarters: city.quarters ?? [], buildings: city.buildings ?? [],
                               era: city.era ?? 0, rules: state.rules)
            })
            renderer.setTerritory(view.knownTerritory)
            renderer.setImprovements(view.knownImprovements)
            renderer.setResources(knownResources(view))
            let tiles = (0..<view.tileCount).map { view.tile(at: view.coord(at: $0)) }
            renderer.setRoads(tiles.map { $0?.hasRoad ?? false })
            // `tile(at:)` keeps a pillaged mark only where the tile is in sight (M2 §3.3).
            renderer.setPillaged(tiles.indices.filter { tiles[$0]?.isPillaged == true }.map { view.coord(at: $0) })
        }
        renderer.setTribalVillages(tribalVillageMarkers(state: state, view: view, diagnostic: diagnostic))
        renderer.setReadyUnits(readyUnits(view))
    }

    /// Per tile the `Resource` raw value the viewer knows there (M2 §3.1: explored and its
    /// reveal tech known), 0 none.
    static func knownResources(_ view: PlayerView) -> [UInt8] {
        (0..<view.tileCount).map { t in view.resource(at: view.coord(at: t))?.rawValue ?? 0 }
    }

    /// The tribal villages the viewer knows (M1 §7.7), seen where their tile is in sight and
    /// remembered elsewhere; in diagnostic mode every one standing, all seen.
    static func tribalVillageMarkers(state: GameState, view: PlayerView, diagnostic: Bool) -> [TribalVillageMarker] {
        if diagnostic {
            return DebugTools.tribalVillages(in: state).map { TribalVillageMarker(hex: $0, seen: true) }
        }
        return view.knownTribalVillages.map { t in
            let hex = view.coord(at: Int(t))
            return TribalVillageMarker(hex: hex, seen: view.isVisible(hex))
        }
    }

    /// The viewer's units ready to act although they may have no moves left, which the map
    /// does not dim as spent (M1 §15): Settlers with no standing order or activity on a tile
    /// where they may found a city (founding needs no moves).
    static func readyUnits(_ view: PlayerView) -> [UnitID] {
        view.units.filter { unit in
            view.rules.unit(unit.type).foundsCity && unit.destination == nil && unit.activity == .none
                && view.canFoundCity(at: unit.position)
        }.map(\.id)
    }

    /// A remembered (or own, current) city as the renderer draws it.
    static func marker(for city: CitySighting, rules: Ruleset) -> CityMarker {
        CityMarker(id: city.id.rawValue, hex: city.position, owner: city.owner, population: city.population, capital: city.capital,
                   walls: city.walls, hp: Float(city.hp) / Float(max(rules.constants.city.maxHP, 1)),
                   wallHP: Float(city.wallHP) / Float(max(maxWallHP(rules), 1)), buildings: Set(city.buildings ?? []), era: city.era ?? 0)
    }

    /// A city's quarters as the renderer draws them, each with the buildings raised in it
    /// (those whose rules place them in its kind of quarter).
    static func quarterMarkers(city: Int, owner: PlayerID, quarters: [CityQuarter], buildings: [BuildingID], era: Int,
                               rules: Ruleset) -> [QuarterMarker] {
        quarters.map { quarter in
            QuarterMarker(hex: quarter.tile, city: city, owner: owner, kind: quarter.kind,
                          buildings: Set(buildings.filter { rules.building($0)?.quarter == quarter.kind }), pillaged: quarter.isPillaged,
                          era: era)
        }
    }

    /// A live city (diagnostic mode).
    static func marker(for city: City, era: Int, rules: Ruleset) -> CityMarker {
        let walls = city.buildings.contains { (rules.building($0)?.wallHP ?? 0) > 0 }
        return CityMarker(id: city.id.rawValue, hex: city.position, owner: city.owner, population: city.population,
                          capital: city.has(rules.palace.id), walls: walls,
                          hp: Float(city.hp) / Float(max(rules.constants.city.maxHP, 1)),
                          wallHP: Float(city.wallHP) / Float(max(maxWallHP(rules), 1)), buildings: Set(city.buildings), era: era)
    }

    static func maxWallHP(_ rules: Ruleset) -> Int {
        rules.buildings.map(\.wallHP).max() ?? 100
    }

    /// How far around a Settler the overlay ranks and shades city sites (the tile sheet ranks a
    /// site against the same ones).
    static let siteRadius = 10

    /// The settler overlay around a hex: each explored tile within `radius` where the viewer
    /// could found a city gets a shade by its rank among those sites (`SiteRanking`): the best
    /// quarter glows gilt, the worst quarter dims; 0 elsewhere.
    static func settlerScores(_ view: PlayerView, around center: HexCoord, radius: Int) -> [UInt8] {
        var scores = [UInt8](repeating: 0, count: view.tileCount)
        let ranking = view.siteRanking(around: center, radius: radius)
        for site in ranking.sites {
            scores[site.tile] = overlayByte(shade: ranking.shade(of: site.score))
        }
        return scores
    }

    /// A site's shade (1–7) as the overlay's byte, in the middle of the renderer's tier for it
    /// (it bins a byte into tier 1 + byte · 7 / 256: dimmed 1–3, plain 4–5, gilt 6–7).
    static func overlayByte(shade: Int) -> UInt8 {
        UInt8(clamping: (min(max(shade, 1), 7) - 1) * 256 / 7 + 18)
    }

    /// The overlay's wash for a quarter's legal sites (M2 §18.2): the best adjacency gilt, none
    /// plain; empty with no sites.
    static func quarterSiteScores(_ view: PlayerView, sites: [QuarterSite]) -> [UInt8] {
        guard !sites.isEmpty else { return [] }
        var scores = [UInt8](repeating: 0, count: view.tileCount)
        let best = max(1, sites.map(\.adjacency).max() ?? 1)
        for site in sites {
            guard let t = view.index(of: site.tile) else { continue }
            scores[t] = overlayByte(shade: 4 + (site.adjacency * 3 + best - 1) / best)
        }
        return scores
    }

    /// The tiles a city could buy (M2 §7.4), all in one shade.
    static func purchaseScores(_ view: PlayerView, tiles: [HexCoord]) -> [UInt8] {
        guard !tiles.isEmpty else { return [] }
        var scores = [UInt8](repeating: 0, count: view.tileCount)
        for tile in tiles {
            if let t = view.index(of: tile) { scores[t] = overlayByte(shade: 6) }
        }
        return scores
    }

    /// The built quarters to mark on the map: the viewer's own (every city's in diagnostic mode).
    static func quarterMarks(state: GameState, viewer: PlayerID, diagnostic: Bool) -> [MapOverlay.QuarterMark] {
        let cities = diagnostic ? state.cities : state.view(for: viewer).cities
        return cities.flatMap { city in
            (city.quarters ?? []).map { MapOverlay.QuarterMark(hex: $0.tile, symbol: QuarterArt.symbol($0.kind), pillaged: $0.isPillaged) }
        }
    }
}
