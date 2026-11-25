import CoreGraphics
import Foundation

// The settlement kit's era pieces (ART.md §11 "Eras"): a city is built in its owner's era
// (`CityMarker.era`), Ancient mud brick and thatch, Classical whitewash and terracotta under
// temple fronts, Medieval timber and stone (the kit's first houses, the hall and the keep), and
// Renaissance brick and plaster townhouses with gables, a town hall with its clock tower and a
// domed palace.

extension SettlementSprite {
    static let adobe = Tone(0.8, 0.62, 0.44)
    static let whitewash = Tone(0.95, 0.92, 0.85)
    static let pastel = Tone(0.76, 0.83, 0.86)
    static let pastelWarm = Tone(0.94, 0.8, 0.56)
    static let cypress = Tone(0.24, 0.38, 0.22)

    // MARK: Helpers

    /// A tall sash window with a white frame and glazing bars, its middle at `x`, `y`.
    static func sash(_ d: inout Draft, x: CGFloat, y: CGFloat, width w: CGFloat = 0.03, height h: CGFloat = 0.048) {
        let pane = d.rect(x - w / 2, y - h / 2, w, h)
        d.add(pane, Material(Tone(0.2, 0.24, 0.3), shade: 0, light: 0, gloss: 0.5), outline: 0.004)
        d.decal(d.poly([(x - w / 2, y + h / 2), (x - w / 2 + w * 0.5, y + h / 2), (x - w / 2, y)]), Tone(0.8, 0.9, 1), alpha: 0.22, clip: pane)
        d.stroke([(x, y - h / 2), (x, y + h / 2)], whitewash, width: 0.004, alpha: 0.95)
        d.stroke([(x - w / 2, y), (x + w / 2, y)], whitewash, width: 0.004, alpha: 0.95)
        d.stroke([(x - w / 2 - 0.004, y - h / 2 - 0.003), (x + w / 2 + 0.004, y - h / 2 - 0.003)], stone.lit, width: 0.008, alpha: 0.95)
    }

    /// A hipped roof over a front wall from `x0` to `x1` standing `h` high and `depth` deep:
    /// the east hip in shade, the front slope with its courses, the ridge back from the front.
    static func hipRoof(_ d: inout Draft, x0: CGFloat, x1: CGFloat, h: CGFloat, rise: CGFloat, depth dp: CGFloat, tone: Tone) {
        let e: CGFloat = 0.016, b = (oblique.0 * dp, oblique.1 * dp)
        let inset = min(0.45 * dp, (x1 - x0) / 2 - 0.01)
        let r0 = (x0 + inset + b.0 / 2, h + rise + b.1 / 2), r1 = (x1 - inset + b.0 / 2, h + rise + b.1 / 2)
        let hip = d.poly([(x1 + e, h - 0.01), (x1 + e + b.0, h - 0.01 + b.1), r1])
        d.add(hip, Material(tone.scaled(0.74), shade: 0.7, grain: .planks), outline: 0.006)
        let front = d.poly([(x0 - e, h - 0.01), (x1 + e, h - 0.01), r1, r0])
        d.add(front, Material(tone, grain: .planks), outline: 0.006)
        courses(&d, roof: front, from: (x0 - e, h - 0.01), to: r0, depth: (x1 - x0 + 2 * e, 0), tone: tone)
        d.stroke([r0, r1], tone.scaled(0.6), width: 0.01, alpha: 0.8)
    }

    /// A house front with its gable to the street: the east wall in shade, the roof running
    /// back, and the gable `gable` high, stepped or curved (a Dutch gable), coped in stone.
    /// Returns the front.
    @discardableResult
    static func gableFront(_ d: inout Draft, x: CGFloat, width w: CGFloat, depth dp: CGFloat, height h: CGFloat, gable g: CGFloat,
                           tone: Tone, roof: Tone, stepped: Bool) -> CGPath {
        let x0 = x - w / 2, x1 = x + w / 2, half = w / 2, b = (oblique.0 * dp, oblique.1 * dp)
        d.add(d.poly([(x1, 0), (x1 + b.0, b.1), (x1 + b.0, h + b.1), (x1, h)]), Material(tone.scaled(shaded), shade: 0.6, light: 0.3, grain: .hide),
              outline: 0.006)
        let east = d.poly([(x1, h), (x1 + b.0, h + b.1), (x + b.0, h + g * 0.9 + b.1), (x, h + g * 0.9)])
        d.add(east, Material(roof.scaled(0.76), shade: 0.7, grain: .planks), outline: 0.006)
        courses(&d, roof: east, from: (x1, h), to: (x, h + g * 0.9), depth: b, tone: roof)
        var right: [P] = []
        if stepped {
            let n = 3, s = g / CGFloat(n + 1), dx = half / (CGFloat(n) + 0.6)
            right.append((x1, h))
            for k in 0..<n {
                let xr = x1 - CGFloat(k) * dx
                right += [(xr, h + CGFloat(k + 1) * s), (xr - dx, h + CGFloat(k + 1) * s)]
            }
            let xt = x1 - CGFloat(n) * dx
            right.append((xt, h + g))
        } else {
            right += [(x1, h), (x1, h + 0.015)]
            let neck = x + half * 0.42
            for i in 1...6 {
                let a = CGFloat(i) / 6 * .pi / 2
                right.append((neck + (x1 - neck) * cos(a), h + 0.015 + g * 0.45 * sin(a)))
            }
            right.append((neck, h + g * 0.78))
            for i in 1...5 {
                let a = CGFloat(i) / 5 * .pi / 2
                right.append((x + (neck - x) * cos(a), h + g * 0.78 + g * 0.22 * sin(a)))
            }
        }
        let left = right.reversed().map { (2 * x - $0.0, $0.1) }
        let front = d.poly([(x0, 0), (x1, 0)] + right + left.dropFirst() + [(x0, h)])
        d.add(front, Material(tone, grain: .hide), outline: 0.007)
        d.stroke(right + left.dropFirst(), stone.lit, width: 0.008, alpha: 0.85)
        d.decal(d.rect(x0, h - 0.004, w, 0.012), dark, alpha: 0.1, clip: front)
        return front
    }

    /// Stone quoins up a corner at `x`, `h` high.
    static func quoins(_ d: inout Draft, x: CGFloat, height h: CGFloat, clip: CGPath) {
        var y: CGFloat = 0.004, k = 0
        while y < h - 0.01 {
            let w: CGFloat = k % 2 == 0 ? 0.028 : 0.018
            d.decal(d.rect(x - w / 2, y, w, 0.016), stone.lit, alpha: 0.85, clip: clip)
            y += 0.02
            k += 1
        }
    }

    /// A temple front: a stepped podium, `columns` columns before a dark porch, entablature, a
    /// pediment with a team tondo, and the tiled roof running back.
    static func templeFront(_ d: inout Draft, x: CGFloat, width w: CGFloat, depth dp: CGFloat, columns n: Int, height col: CGFloat,
                            podium: CGFloat) {
        let x0 = x - w / 2, x1 = x + w / 2, b = (oblique.0 * dp, oblique.1 * dp)
        let top = podium + col + 0.03, rise = w * 0.22
        d.add(d.poly([(x1, podium), (x1 + b.0, podium + b.1), (x1 + b.0, top + b.1), (x1, top)]),
              Material(marble.scaled(shaded), shade: 0.6, light: 0.3), outline: 0.006)
        let roofEast = d.poly([(x1 + 0.016, top), (x1 + 0.016 + b.0, top + b.1), (x + b.0, top + rise + b.1), (x, top + rise)])
        d.add(roofEast, Material(tiles.scaled(0.8), shade: 0.7, grain: .planks), outline: 0.006)
        courses(&d, roof: roofEast, from: (x1 + 0.016, top), to: (x, top + rise), depth: b, tone: tiles)
        d.add(d.rect(x0 + 0.02, podium, w - 0.04, col), Material(dark.scaled(1.8), shade: 0, light: 0), outline: 0.004)
        d.add(d.rect(x - 0.032, podium, 0.064, col * 0.72), Material(wood.scaled(0.6), grain: .planks), outline: 0.004)
        for i in 0..<3 {
            let inset = CGFloat(i) * 0.012, y = CGFloat(i) * podium / 3, sh = podium / 3
            d.add(d.poly([(x0 - 0.03 + inset, y), (x1 + 0.03 - inset, y), (x1 + 0.03 - inset + b.0 * 0.15, y + sh), (x0 - 0.03 + inset, y + sh)]),
                  Material(marble.scaled(0.95 - CGFloat(i) * 0.03)), outline: 0.004)
        }
        for i in 0..<n {
            column(&d, x: x0 + 0.03 + CGFloat(i) * (w - 0.06) / CGFloat(n - 1), base: podium, height: col, radius: 0.015, tone: marble)
        }
        d.add(d.rect(x0 - 0.012, podium + col + 0.004, w + 0.024, 0.026), Material(marble), outline: 0.006)
        let ped = d.poly([(x0 - 0.016, top + 0.004), (x1 + 0.016, top + 0.004), (x, top + rise)])
        d.add(ped, Material(marble.scaled(1.02)), outline: 0.007)
        d.decal(d.poly([(x0 + 0.03, top + 0.014), (x1 - 0.03, top + 0.014), (x, top + rise - 0.018)]), dark, alpha: 0.16, clip: ped)
        d.add(d.ellipse(x, top + rise * 0.36, 0.022, 0.02), Material(team: 1, grain: .cloth), outline: 0.004)
    }

    /// A hanging banner in team paint, `length` long from `top`.
    static func hanging(_ d: inout Draft, at top: P, width w: CGFloat, length l: CGFloat) {
        let cloth = d.poly([(top.0 - w / 2, top.1), (top.0 + w / 2, top.1), (top.0 + w / 2, top.1 - l), (top.0, top.1 - l - w * 0.4),
                            (top.0 - w / 2, top.1 - l)])
        d.add(cloth, Material(team: 1, grain: .cloth), outline: 0.005)
        d.teamDecal(d.rect(top.0 - w / 2, top.1 - 0.016, w, 0.01), shade: 0.55, alpha: 0.8, clip: cloth)
    }

    // MARK: Ancient

    /// A mud-brick house: a flat roof on beams whose ends jut from the wall, a smaller room on
    /// the roof at the back, a ladder up, a dark doorway under a timber lintel, a water jar.
    static func mudHouse(_ d: inout Draft) {
        let h: CGFloat = 0.12
        let front = block(&d, x: 0, width: 0.25, depth: 0.2, height: h, tone: adobe)
        d.decal(d.ellipse(0.07, 0.015, 0.05, 0.02), adobe.shadow, alpha: 0.3, clip: front)
        d.decal(d.ellipse(-0.06, 0.09, 0.03, 0.014), adobe.lit, alpha: 0.3, clip: front)
        _ = block(&d, x: -0.04 + oblique.0 * 0.1, width: 0.12, depth: 0.08, height: 0.07, base: h + oblique.1 * 0.1, tone: adobe.scaled(1.04))
        d.add(d.rect(-0.04 + oblique.0 * 0.1 - 0.015, h + oblique.1 * 0.1, 0.03, 0.045), Material(dark, shade: 0, light: 0), outline: 0.003)
        for x in stride(from: CGFloat(-0.1), through: 0.1, by: 0.05) {
            d.add(d.ellipse(x, h - 0.016, 0.008, 0.008), Material(timber, grain: .wood), outline: 0.003)
        }
        d.add(d.rect(-0.085, 0, 0.046, 0.08), Material(dark, shade: 0, light: 0), outline: 0.004)
        d.add(d.rect(-0.094, 0.077, 0.064, 0.013), Material(timber, grain: .wood), outline: 0.004)
        d.add(d.rect(0.025, 0.06, 0.026, 0.024), Material(dark, shade: 0, light: 0), outline: 0.003)
        for x in [0.09, 0.125] as [CGFloat] { d.add(d.line([(x, -0.004), (x + 0.02, h + 0.06)], 0.009), Material(timber, grain: .wood), outline: 0.003) }
        for k in 1...5 {
            let t = CGFloat(k) / 6
            d.stroke([(0.09 + 0.02 * t, (h + 0.06) * t), (0.125 + 0.02 * t, (h + 0.06) * t)], timber, width: 0.006)
        }
        let jar = d.blob([(-0.14, 0.0), (-0.155, 0.025), (-0.145, 0.05), (-0.125, 0.055), (-0.105, 0.05), (-0.098, 0.025), (-0.11, 0.0)])
        d.add(jar, Material(tiles.scaled(0.92), grain: .hide), outline: 0.004)
    }

    /// The Ancient hall: a long thatched hall, its gable to the front with carved horns at the
    /// peak, the hearth glowing in the doorway and team cloths on the posts. As the capital's
    /// (`great`), bigger, on a stone platform, with two banner poles and a standing stone.
    static func longhall(_ d: inout Draft, great: Bool) {
        let lift: CGFloat = great ? 0.045 : 0
        if great {
            _ = block(&d, x: 0.03, width: 0.6, depth: 0.5, height: lift, tone: stone, top: true)
            for x in [-0.22, 0.26] as [CGFloat] { banner(&d, pole: (x, lift), height: 0.4, width: 0.13, drop: 0.09) }
        }
        d.shift = (0, lift)
        let w: CGFloat = great ? 0.42 : 0.36, h: CGFloat = great ? 0.15 : 0.13, rh: CGFloat = great ? 0.27 : 0.23
        box(&d, width: w, depth: great ? 0.48 : 0.42, height: h, roof: rh, wall: wood.scaled(0.95), roofTone: thatch, ridgeAlong: true, thatched: true,
            planked: true)
        for s in [-1.0, 1.0] as [CGFloat] {
            d.add(d.line([(s * 0.035, h + rh - 0.04), (s * 0.075, h + rh + 0.05), (s * 0.05, h + rh + 0.08)], 0.016, 0.009), Material(timber, grain: .wood),
                  outline: 0.005)
        }
        let doorway = d.poly([(-0.045, 0), (0.045, 0), (0.045, 0.1), (0, 0.125), (-0.045, 0.1)])
        d.add(doorway, Material(dark, shade: 0, light: 0), outline: 0.005)
        d.decal(d.ellipse(0, 0.02, 0.035, 0.05), glow, alpha: 0.75, clip: doorway)
        for x in [-0.13, 0.13] as [CGFloat] {
            d.add(d.rect(x - 0.009, 0, 0.018, h + 0.04), Material(timber, grain: .wood), outline: 0.005)
            hanging(&d, at: (x, h + 0.02), width: 0.055, length: 0.08)
        }
        d.shift = (0, 0)
        if great {
            let stone1 = d.blob([(-0.32, 0.0), (-0.335, 0.08), (-0.315, 0.17), (-0.29, 0.18), (-0.27, 0.09), (-0.28, 0.0)])
            d.add(stone1, Material(stone.scaled(0.9), grain: .hide), outline: 0.006)
            d.decal(d.ellipse(-0.3, 0.1, 0.012, 0.03), dark, alpha: 0.25, clip: stone1)
        }
    }

    // MARK: Classical

    /// A whitewashed villa under a low terracotta roof, a little porch of two columns over its
    /// door, shuttered windows, and a cypress at its west end.
    static func villa(_ d: inout Draft) {
        let crown = d.blob([(-0.17, 0.02), (-0.185, 0.12), (-0.175, 0.24), (-0.16, 0.29), (-0.145, 0.24), (-0.136, 0.12), (-0.15, 0.02)])
        d.add(crown, Material(cypress, grain: .hide))
        d.decal(d.rect(-0.158, 0.0, 0.03, 0.3), dark, alpha: 0.25, clip: crown)
        box(&d, width: 0.26, depth: 0.22, height: 0.12, roof: 0.07, wall: whitewash, roofTone: tiles, ridgeAlong: false)
        door(&d, x: 0.0, width: 0.045, height: 0.08)
        for x in [-0.035, 0.035] as [CGFloat] { column(&d, x: x, base: 0, height: 0.09, radius: 0.008, tone: marble) }
        d.add(d.poly([(-0.052, 0.09), (0.052, 0.09), (0.06 + 0.02, 0.12), (-0.06 + 0.02, 0.12)]), Material(tiles, grain: .planks), outline: 0.004)
        for x in [-0.085, 0.085] as [CGFloat] {
            d.add(d.rect(x - 0.016, 0.045, 0.032, 0.04), Material(dark, shade: 0, light: 0), outline: 0.003)
            for s in [-1.0, 1.0] as [CGFloat] { d.add(d.rect(x + s * 0.022 - 0.006, 0.045, 0.012, 0.04), Material(Tone(0.35, 0.5, 0.46), grain: .planks), outline: 0.003) }
        }
    }

    /// An ochre tenement two storeys high: shop arches below with a striped awning, a wooden
    /// balcony and shuttered windows above, a low tiled roof.
    static func insula(_ d: inout Draft) {
        box(&d, width: 0.24, depth: 0.2, height: 0.25, roof: 0.07, wall: ochre, roofTone: tiles, ridgeAlong: false)
        for x in [-0.06, 0.06] as [CGFloat] { archOpening(&d, x: x, y: 0, width: 0.06, height: 0.085, sill: stone.lit) }
        let awning = d.poly([(0.025, 0.1), (0.095, 0.1), (0.105, 0.075), (0.015, 0.075)])
        d.add(awning, Material(whitewash, grain: .cloth), outline: 0.003)
        for x in [0.035, 0.065] as [CGFloat] { d.decal(d.poly([(x, 0.1), (x + 0.015, 0.1), (x + 0.017, 0.075), (x + 0.002, 0.075)]), tiles, alpha: 0.85, clip: awning) }
        d.add(d.rect(-0.13, 0.115, 0.26, 0.012), Material(wood, grain: .planks), outline: 0.004)
        for x in stride(from: CGFloat(-0.12), through: 0.12, by: 0.03) { d.stroke([(x, 0.127), (x, 0.155)], wood.scaled(0.8), width: 0.005) }
        d.add(d.rect(-0.13, 0.152, 0.26, 0.008), Material(wood), outline: 0.003)
        for x in [-0.07, 0.0, 0.07] as [CGFloat] {
            d.add(d.rect(x - 0.015, 0.17, 0.03, 0.045), Material(dark, shade: 0, light: 0), outline: 0.003)
            d.add(d.rect(x - 0.026, 0.17, 0.01, 0.045), Material(Tone(0.4, 0.3, 0.2), grain: .planks), outline: 0.002)
        }
    }

    /// A courtyard house: a whitewashed wall with a tiled coping and an arched gate, a tree in
    /// the court over it, and the house's tiled roof behind.
    static func courtyardHouse(_ d: inout Draft) {
        d.shift = (oblique.0 * 0.13, oblique.1 * 0.13)
        box(&d, width: 0.26, depth: 0.12, height: 0.11, roof: 0.07, wall: whitewash, roofTone: tiles, ridgeAlong: false)
        window(&d, x: -0.07, y: 0.075)
        window(&d, x: 0.07, y: 0.075)
        d.shift = (0, 0)
        tree(&d, at: (0.09, 0.03), size: 0.9)
        let wall = block(&d, x: 0, width: 0.28, depth: 0.12, height: 0.075, tone: whitewash.scaled(0.97))
        d.add(d.rect(-0.145, 0.072, 0.29, 0.014), Material(tiles, grain: .planks), outline: 0.004)
        d.decal(d.rect(-0.14, 0.0, 0.28, 0.015), adobe.shadow, alpha: 0.2, clip: wall)
        archOpening(&d, x: -0.04, y: 0, width: 0.05, height: 0.065)
        d.add(d.poly([(-0.065, 0), (-0.074, -0.008), (-0.074, 0.036), (-0.065, 0.04)]), Material(wood.scaled(0.75), grain: .planks), outline: 0.003)
    }

    /// The Classical hall: a basilica's long tiled body behind a temple front of four columns,
    /// banners on poles either side of its steps. As the capital's (`palace`), the palace
    /// (`classicalPalace`).
    static func basilica(_ d: inout Draft, palace: Bool) {
        if palace {
            classicalPalace(&d)
        } else {
            d.shift = (oblique.0 * 0.12 + 0.02, oblique.1 * 0.12)
            box(&d, width: 0.4, depth: 0.36, height: 0.19, roof: 0.09, wall: whitewash, roofTone: tiles, ridgeAlong: false)
            d.shift = (0, 0)
            templeFront(&d, x: 0.0, width: 0.3, depth: 0.16, columns: 4, height: 0.16, podium: 0.045)
            for x in [-0.22, 0.2] as [CGFloat] { banner(&d, pole: (x, 0), height: 0.3, width: 0.1, drop: 0.07) }
        }
    }

    // MARK: Renaissance

    /// Two narrow townhouses side by side: a brick one under a stepped gable and a plaster one
    /// under a curved gable, tall sash windows on three floors and two, stone quoins.
    static func townhouse(_ d: inout Draft) {
        let b = gableFront(&d, x: 0.085, width: 0.14, depth: 0.2, height: 0.2, gable: 0.1, tone: pastel, roof: slate, stepped: false)
        quoins(&d, x: 0.155, height: 0.2, clip: b)
        door(&d, x: 0.06, width: 0.04, height: 0.075)
        sash(&d, x: 0.115, y: 0.05)
        for x in [0.055, 0.115] as [CGFloat] { sash(&d, x: x, y: 0.14) }
        sash(&d, x: 0.085, y: 0.245, width: 0.026, height: 0.036)
        let a = gableFront(&d, x: -0.07, width: 0.15, depth: 0.2, height: 0.26, gable: 0.13, tone: brick, roof: slate, stepped: true)
        quoins(&d, x: -0.145, height: 0.26, clip: a)
        for y in stride(from: CGFloat(0.03), to: 0.26, by: 0.03) { d.stroke([(-0.145, y), (0.005, y)], brick.shadow, width: 0.003, alpha: 0.35, clip: a) }
        door(&d, x: -0.1, width: 0.045, height: 0.08)
        d.add(d.rect(-0.128, 0.083, 0.056, 0.012), Material(stone.lit), outline: 0.003)
        sash(&d, x: -0.035, y: 0.05)
        for y in [0.13, 0.205] as [CGFloat] { for x in [-0.105, -0.035] as [CGFloat] { sash(&d, x: x, y: y) } }
        sash(&d, x: -0.07, y: 0.3, width: 0.024, height: 0.034)
    }

    /// A tall plaster house under a curved Dutch gable, slate behind, sash windows and a
    /// pedimented door.
    static func gableHouse(_ d: inout Draft) {
        let f = gableFront(&d, x: 0.0, width: 0.21, depth: 0.22, height: 0.22, gable: 0.13, tone: pastelWarm, roof: slate, stepped: false)
        quoins(&d, x: -0.105, height: 0.22, clip: f)
        quoins(&d, x: 0.105, height: 0.22, clip: f)
        d.stroke([(-0.105, 0.11), (0.105, 0.11)], stone.lit, width: 0.008, alpha: 0.8, clip: f)
        door(&d, x: 0.0, width: 0.048, height: 0.08)
        d.add(d.poly([(-0.038, 0.084), (0.038, 0.084), (0, 0.108)]), Material(stone.lit), outline: 0.004)
        for x in [-0.06, 0.06] as [CGFloat] { sash(&d, x: x, y: 0.055) }
        for x in [-0.06, 0.0, 0.06] as [CGFloat] { sash(&d, x: x, y: 0.165) }
        d.add(d.ellipse(0, 0.27, 0.018, 0.018), Material(Tone(0.2, 0.24, 0.3), gloss: 0.5), outline: 0.004)
    }

    /// A stone manor house of two storeys under a hipped slate roof with two dormers and a
    /// chimney at each end, its windows in even rows, a pedimented door in the middle.
    static func manor(_ d: inout Draft) {
        let w: CGFloat = 0.3, h: CGFloat = 0.19, dp: CGFloat = 0.22
        for x in [-0.1, 0.1] as [CGFloat] { chimney(&d, at: (x + oblique.0 * 0.11, h + 0.13)) }
        let front = block(&d, x: 0, width: w, depth: dp, height: h, tone: stoneWarm, top: false)
        quoins(&d, x: -w / 2, height: h, clip: front)
        quoins(&d, x: w / 2, height: h, clip: front)
        d.stroke([(-w / 2, 0.095), (w / 2, 0.095)], stoneWarm.lit, width: 0.008, alpha: 0.8, clip: front)
        hipRoof(&d, x0: -w / 2, x1: w / 2, h: h, rise: 0.1, depth: dp, tone: slate)
        for x in [-0.06, 0.06] as [CGFloat] {
            let y = h + 0.03
            let face = d.poly([(x - 0.022, y), (x + 0.022, y), (x + 0.022, y + 0.03), (x, y + 0.05), (x - 0.022, y + 0.03)])
            d.add(face, Material(whitewash), outline: 0.004)
            sash(&d, x: x, y: y + 0.018, width: 0.022, height: 0.026)
        }
        door(&d, x: 0, width: 0.05, height: 0.08)
        d.add(d.poly([(-0.04, 0.084), (0.04, 0.084), (0, 0.11)]), Material(stone.lit), outline: 0.004)
        for x in [-0.11, -0.055, 0.055, 0.11] as [CGFloat] { sash(&d, x: x, y: 0.048, width: 0.028, height: 0.046) }
        for x in [-0.11, -0.055, 0.0, 0.055, 0.11] as [CGFloat] { sash(&d, x: x, y: 0.145, width: 0.028, height: 0.046) }
    }

    /// The Renaissance hall: a town hall over an arcade of rusticated stone, a plaster upper
    /// floor with tall windows and team banners, a hipped roof, and a clock tower rising from
    /// its middle under a verdigris cupola with the owner's pennant.
    static func townHall(_ d: inout Draft) {
        let w: CGFloat = 0.44, h: CGFloat = 0.25, dp: CGFloat = 0.3, x0 = -w / 2, x1 = w / 2
        let front = block(&d, x: 0, width: w, depth: dp, height: h, tone: ochre, top: false)
        let base = d.rect(x0, 0, w, 0.105)
        d.add(base, Material(stone, grain: .hide), outline: 0.006)
        for y in [0.035, 0.07] as [CGFloat] { d.stroke([(x0, y), (x1, y)], stone.shadow, width: 0.005, alpha: 0.5, clip: base) }
        for i in 0..<5 { archOpening(&d, x: x0 + 0.044 + CGFloat(i) * (w - 0.088) / 4, y: 0, width: 0.05, height: 0.085) }
        d.stroke([(x0, 0.108), (x1, 0.108)], stone.lit, width: 0.01, alpha: 0.9, clip: front)
        for i in 0..<5 { sash(&d, x: x0 + 0.044 + CGFloat(i) * (w - 0.088) / 4, y: 0.17, width: 0.032, height: 0.06) }
        for x in [-0.11, 0.11] as [CGFloat] { hanging(&d, at: (x, h - 0.012), width: 0.04, length: 0.07) }
        hipRoof(&d, x0: x0, x1: x1, h: h, rise: 0.09, depth: dp, tone: slate)
        // The clock tower from the ridge.
        let tx = oblique.0 * dp / 2, ty = h + 0.05
        let tower = block(&d, x: tx, width: 0.1, depth: 0.08, height: 0.2, base: ty, tone: stoneWarm)
        quoins(&d, x: tx - 0.05, height: ty + 0.2, clip: tower)
        let c = (tx, ty + 0.085)
        d.add(d.ellipse(c.0, c.1, 0.032, 0.032), Material(whitewash), outline: 0.005)
        d.stroke([c, (c.0, c.1 + 0.022)], dark, width: 0.005)
        d.stroke([c, (c.0 + 0.016, c.1 - 0.006)], dark, width: 0.005)
        archOpening(&d, x: tx, y: ty + 0.135, width: 0.04, height: 0.05)
        dome(&d, x: tx + oblique.0 * 0.04, y: ty + 0.2 + oblique.1 * 0.04 - 0.01, radius: 0.055, drum: 0.03, rise: 0.06, tone: verdigris,
             drumTone: stoneWarm)
        pennant(&d, at: (tx + oblique.0 * 0.04, ty + 0.2 + oblique.1 * 0.04 + 0.11), height: 0.07, length: 0.08)
    }

    /// The Renaissance capital: a palace with a rusticated ground floor, a piano nobile of tall
    /// windows between pilasters, a balustrade, two corner pavilions, a dome on a drum over its
    /// middle with a gilt lantern, banners hanging from the balcony and one flying above.
    static func palazzo(_ d: inout Draft) {
        let w: CGFloat = 0.56, h: CGFloat = 0.27, dp: CGFloat = 0.34, x0 = -w / 2, x1 = w / 2
        // The dome over the middle, behind the front.
        let dx = oblique.0 * dp * 0.5, dy = oblique.1 * dp * 0.5
        dome(&d, x: dx, y: h + dy, radius: 0.12, drum: 0.09, rise: 0.12, tone: verdigris, drumTone: stoneWarm)
        banner(&d, pole: (dx, h + dy + 0.09 + 0.12 + 0.05), height: 0.14, width: 0.12, drop: 0.08)
        let front = block(&d, x: 0, width: w, depth: dp, height: h, tone: pastelWarm, top: false)
        // Windows down the east side, a low slate roof behind the balustrade.
        for (y, wh) in [(0.055, 0.04), (0.18, 0.065)] as [(CGFloat, CGFloat)] {
            for t in [0.2, 0.45, 0.7] as [CGFloat] {
                let c = (x1 + oblique.0 * dp * t, y + oblique.1 * dp * t), ww: CGFloat = 0.022, k = oblique.1 / oblique.0
                d.add(d.poly([(c.0 - ww / 2, c.1 - wh / 2 - k * ww / 2), (c.0 + ww / 2, c.1 - wh / 2 + k * ww / 2), (c.0 + ww / 2, c.1 + wh / 2 + k * ww / 2),
                              (c.0 - ww / 2, c.1 + wh / 2 - k * ww / 2)]), Material(Tone(0.2, 0.24, 0.3), shade: 0, light: 0, gloss: 0.4), outline: 0.003)
            }
        }
        hipRoof(&d, x0: x0 + 0.01, x1: x1 - 0.01, h: h + 0.01, rise: 0.06, depth: dp, tone: slate)
        let base = d.rect(x0, 0, w, 0.11)
        d.add(base, Material(stoneWarm, grain: .hide), outline: 0.006)
        for y in [0.028, 0.055, 0.082] as [CGFloat] { d.stroke([(x0, y), (x1, y)], stoneWarm.shadow, width: 0.004, alpha: 0.5, clip: base) }
        for i in 0..<7 where i != 3 { sash(&d, x: x0 + 0.05 + CGFloat(i) * (w - 0.1) / 6, y: 0.055, width: 0.026, height: 0.04) }
        archOpening(&d, x: 0, y: 0, width: 0.07, height: 0.095)
        d.stroke([(x0, 0.112), (x1, 0.112)], stone.lit, width: 0.01, alpha: 0.9, clip: front)
        for i in 0..<7 {
            let x = x0 + 0.05 + CGFloat(i) * (w - 0.1) / 6
            sash(&d, x: x, y: 0.18, width: 0.032, height: 0.07)
            d.add(d.poly([(x - 0.024, 0.218), (x + 0.024, 0.218), (x, 0.236)]), Material(stone.lit), outline: 0.003)
        }
        for i in 0..<8 {
            let x = x0 + 0.022 + CGFloat(i) * (w - 0.044) / 7
            d.decal(d.rect(x - 0.006, 0.115, 0.012, h - 0.12), stone.lit, alpha: 0.5, clip: front)
        }
        // The balcony and the banners hanging from it.
        d.add(d.rect(-0.1, 0.11, 0.2, 0.014), Material(stone.lit), outline: 0.004)
        for x in stride(from: CGFloat(-0.09), through: 0.09, by: 0.02) { d.stroke([(x, 0.124), (x, 0.14)], stone, width: 0.005) }
        d.add(d.rect(-0.1, 0.138, 0.2, 0.008), Material(stone.lit), outline: 0.003)
        for x in [-0.155, 0.155] as [CGFloat] { hanging(&d, at: (x, h - 0.02), width: 0.045, length: 0.1) }
        // The balustrade with urns, and the corner pavilions rising a storey above it.
        d.add(d.rect(x0 - 0.008, h, w + 0.016, 0.03), Material(stone.lit), outline: 0.005)
        for x in stride(from: x0 + 0.12, through: x1 - 0.12, by: 0.024) { d.decal(d.rect(x - 0.004, h + 0.005, 0.008, 0.018), dark, alpha: 0.35) }
        for x in [x0 + 0.06, x1 - 0.06] {
            let pav = block(&d, x: x, width: 0.12, depth: 0.1, height: 0.08, base: h + 0.03, tone: pastelWarm)
            sash(&d, x: x, y: h + 0.07, width: 0.026, height: 0.04)
            quoins(&d, x: x - 0.06, height: h + 0.11, clip: pav)
            d.add(d.poly([(x - 0.068, h + 0.11), (x + 0.068, h + 0.11), (x + 0.068 + oblique.0 * 0.05, h + 0.11 + oblique.1 * 0.05 + 0.04),
                           (x - 0.068 + oblique.0 * 0.05, h + 0.11 + oblique.1 * 0.05 + 0.04)]), Material(slate, grain: .planks), outline: 0.005)
        }
    }

    /// The Classical capital: a broad two-storey palace of whitewash under a low hipped tile
    /// roof, an arcade along its ground floor and a colonnaded loggia above hung with the
    /// owner's banners, a taller pavilion at each end, a temple-front portico standing out from
    /// its middle, the owner's banner over the roof and a bronze statue on a plinth before it.
    static func classicalPalace(_ d: inout Draft) {
        let w: CGFloat = 0.72, h: CGFloat = 0.21, dp: CGFloat = 0.3, x0 = -w / 2, x1 = w / 2
        let pw: CGFloat = 0.12, ph: CGFloat = 0.25, pd: CGFloat = 0.1, out: CGFloat = 0.05
        // The banner over the middle of the roof, behind everything.
        banner(&d, pole: (oblique.0 * dp * 0.5, h + oblique.1 * dp * 0.5 + 0.05), height: 0.2, width: 0.14, drop: 0.08)
        let front = block(&d, x: 0, width: w, depth: dp, height: h, tone: whitewash, top: false)
        d.add(d.rect(x0, 0, w, 0.012), Material(marble.scaled(0.92)), outline: 0.004)
        d.stroke([(x0, 0.105), (x1, 0.105)], marble, width: 0.012, alpha: 0.95, clip: front)
        // The arcade below and the loggia above.
        let span = (x0 + pw - 0.01, x1 - pw + 0.01), n = 13
        for i in 0..<n {
            let x = span.0 + 0.02 + CGFloat(i) * (span.1 - span.0 - 0.04) / CGFloat(n - 1)
            if abs(x) < 0.15 { continue }
            archOpening(&d, x: x, y: 0.012, width: 0.03, height: 0.075)
        }
        let loggia = d.rect(span.0 + 0.008, 0.115, span.1 - span.0 - 0.016, 0.085)
        d.add(loggia, Material(dark.scaled(1.8), shade: 0, light: 0), outline: 0.004)
        for i in 0..<n {
            let x = span.0 + 0.02 + CGFloat(i) * (span.1 - span.0 - 0.04) / CGFloat(n - 1)
            column(&d, x: x, base: 0.115, height: 0.08, radius: 0.008, tone: marble)
        }
        d.add(d.rect(span.0, 0.195, span.1 - span.0, 0.016), Material(marble), outline: 0.004)
        for x in [-0.19, 0.19] as [CGFloat] { hanging(&d, at: (x, 0.19), width: 0.032, length: 0.055) }
        hipRoof(&d, x0: x0, x1: x1, h: h, rise: 0.075, depth: dp, tone: tiles)
        // The end pavilions, a storey taller, standing out from the front.
        d.shift = (-oblique.0 * out, -oblique.1 * out)
        for x in [x0 + pw / 2, x1 - pw / 2] {
            let pav = block(&d, x: x, width: pw, depth: pd + out, height: ph, tone: whitewash.scaled(0.98), top: false)
            d.stroke([(x - pw / 2, 0.105), (x + pw / 2, 0.105)], marble, width: 0.012, alpha: 0.95, clip: pav)
            for wx in [-0.03, 0.03] as [CGFloat] {
                d.add(d.rect(x + wx - 0.011, 0.04, 0.022, 0.042), Material(dark, shade: 0, light: 0), outline: 0.003)
                d.add(d.rect(x + wx - 0.011, 0.14, 0.022, 0.05), Material(dark, shade: 0, light: 0), outline: 0.003)
                d.add(d.poly([(x + wx - 0.017, 0.19), (x + wx + 0.017, 0.19), (x + wx, 0.204)]), Material(marble), outline: 0.003)
            }
            d.add(d.rect(x - pw / 2 - 0.006, ph - 0.004, pw + 0.012, 0.016), Material(marble), outline: 0.004)
            hipRoof(&d, x0: x - pw / 2, x1: x + pw / 2, h: ph + 0.01, rise: 0.055, depth: pd + out, tone: tiles)
        }
        d.shift = (0, 0)
        // The portico, standing out from the middle.
        d.shift = (-oblique.0 * 0.07, -oblique.1 * 0.07)
        templeFront(&d, x: 0, width: 0.24, depth: 0.08, columns: 4, height: 0.2, podium: 0.045)
        d.shift = (0, 0)
        // The statue on its plinth before the west pavilion.
        let sx = x0 + 0.1
        d.shift = (-oblique.0 * 0.14, -oblique.1 * 0.14)
        _ = block(&d, x: sx, width: 0.05, depth: 0.05, height: 0.07, tone: marble)
        let figure = d.blob([(sx - 0.012, 0.07), (sx - 0.018, 0.13), (sx - 0.008, 0.16), (sx, 0.175), (sx + 0.01, 0.16), (sx + 0.018, 0.13), (sx + 0.01, 0.07)])
        d.add(figure, Material(bronze.scaled(1.1), gloss: 0.5), outline: 0.004)
        d.add(d.line([(sx + 0.01, 0.14), (sx + 0.03, 0.2)], 0.007), Material(bronze), outline: 0.003)
        d.shift = (0, 0)
    }
}
