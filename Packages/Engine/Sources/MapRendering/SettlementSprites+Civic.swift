import CoreGraphics
import Foundation

// The settlement kit's civic buildings (ART.md §11): what a city builds in its centre (a
// monument, a water mill) and in its quarters (each quarter's yard, and the buildings raised
// in it), in the kit's painted style: west-lit volume, soft outline, brushwork, and team paint
// only on banners, pennants, cloths and awnings.

extension SettlementSprite {
    typealias P = (CGFloat, CGFloat)

    // MARK: Palette

    static let gilt = Tone(0.86, 0.68, 0.3)
    static let bronze = Tone(0.55, 0.42, 0.24)
    static let ochre = Tone(0.87, 0.72, 0.5)
    static let brick = Tone(0.66, 0.37, 0.27)
    static let sand = Tone(0.88, 0.78, 0.58)
    static let verdigris = Tone(0.42, 0.66, 0.6)
    static let water = Tone(0.3, 0.5, 0.6)
    static let foam = Tone(0.92, 0.95, 0.96)
    static let glow = Tone(1.0, 0.8, 0.42)
    static let leaf = Tone(0.42, 0.56, 0.26)
    static let straw = Tone(0.86, 0.74, 0.44)
    static let horseCoat = Tone(0.5, 0.33, 0.2)
    static let castleStone = Tone(0.63, 0.62, 0.6)
    static let fortBrick = Tone(0.74, 0.5, 0.36)
    static let turf = Tone(0.44, 0.47, 0.3)

    // MARK: Shapes

    /// A box `width` wide and `depth` deep standing `height` tall on `base` (its front from
    /// x - width / 2 to x + width / 2): its east side in shade, its top, then its front, which
    /// it returns.
    @discardableResult
    static func block(_ d: inout Draft, x: CGFloat, width w: CGFloat, depth dp: CGFloat, height h: CGFloat, base y0: CGFloat = 0,
                      tone: Tone, grain: FigurePaint.Grain = .hide, top: Bool = true, outline: CGFloat = 0.008) -> CGPath {
        let x0 = x - w / 2, x1 = x + w / 2, b = (oblique.0 * dp, oblique.1 * dp)
        d.add(d.poly([(x1, y0), (x1 + b.0, y0 + b.1), (x1 + b.0, y0 + h + b.1), (x1, y0 + h)]),
              Material(tone.scaled(shaded), shade: 0.6, light: 0.3, grain: grain), outline: outline)
        if top {
            d.add(d.poly([(x0, y0 + h), (x1, y0 + h), (x1 + b.0, y0 + h + b.1), (x0 + b.0, y0 + h + b.1)]),
                  Material(tone.scaled(1.06), shade: 0.35, grain: grain), outline: outline)
        }
        let front = d.rect(x0, y0, w, h)
        d.add(front, Material(tone, grain: grain), outline: outline)
        return front
    }

    /// An opening `width` wide whose round head tops out `height` above `y`.
    static func archPath(_ d: Draft, x: CGFloat, y: CGFloat, width w: CGFloat, height h: CGFloat) -> CGPath {
        let r = w / 2, spring = y + max(h - r, 0)
        var pts: [P] = [(x - r, y), (x + r, y)]
        for i in 0...10 {
            let a = CGFloat(i) / 10 * .pi
            pts.append((x + r * cos(a), spring + r * sin(a)))
        }
        return d.poly(pts)
    }

    /// A dark arched opening with a lit sill.
    static func archOpening(_ d: inout Draft, x: CGFloat, y: CGFloat, width w: CGFloat, height h: CGFloat, sill: Tone? = nil) {
        d.add(archPath(d, x: x, y: y, width: w, height: h), Material(dark, shade: 0, light: 0), outline: 0.004)
        if let sill { d.stroke([(x - w / 2 - 0.004, y), (x + w / 2 + 0.004, y)], sill, width: 0.007, alpha: 0.9) }
    }

    /// A round column `height` tall on `base`, with its shade, base and capital.
    static func column(_ d: inout Draft, x: CGFloat, base: CGFloat, height h: CGFloat, radius r: CGFloat, tone: Tone) {
        let shaft = d.rect(x - r, base, 2 * r, h)
        d.add(shaft, Material(tone, grain: .cloth), outline: 0.005)
        d.decal(d.rect(x + r * 0.25, base, r * 0.75, h), dark, alpha: 0.2, clip: shaft)
        d.decal(d.rect(x - r * 0.7, base, r * 0.3, h), Tone(1, 0.97, 0.9), alpha: 0.18, clip: shaft)
        d.add(d.rect(x - r * 1.35, base + h - 0.004, r * 2.7, 0.012), Material(tone.scaled(1.03)), outline: 0.004)
        d.add(d.rect(x - r * 1.3, base - 0.002, r * 2.6, 0.01), Material(tone.scaled(0.95)), outline: 0.004)
    }

    /// A dome on a drum: the drum `drum` tall, the dome rising `rise` over it, ribs, and a
    /// lantern with a gilt ball.
    static func dome(_ d: inout Draft, x: CGFloat, y: CGFloat, radius r: CGFloat, drum: CGFloat, rise: CGFloat, tone: Tone,
                     drumTone: Tone) {
        let body = d.blob([(x - r, y + 0.004), (x - r, y + drum), (x, y + drum + 0.012), (x + r, y + drum), (x + r, y + 0.004), (x, y - 0.012)])
        d.add(body, Material(drumTone, grain: .hide))
        d.decal(d.rect(x + r * 0.3, y - 0.03, r, drum + 0.05), dark, alpha: 0.25, clip: body)
        for t in [-0.7, -0.25, 0.2, 0.62] as [CGFloat] {
            d.add(d.rect(x + t * r - 0.008, y + drum * 0.25, 0.016, drum * 0.5), Material(dark, shade: 0, light: 0), outline: 0.003)
        }
        let top = y + drum
        var pts: [P] = []
        for i in 0...16 {
            let a = CGFloat(i) / 16 * .pi
            pts.append((x + r * 1.04 * cos(a), top + rise * sin(a)))
        }
        let shell = d.poly(pts)
        d.add(shell, Material(tone, grain: .planks), outline: 0.007)
        d.decal(d.poly([(x + r * 0.15, top), (x + r * 1.1, top), (x + r * 0.6, top + rise * 0.9), (x + r * 0.15, top + rise * 1.05)]),
                dark, alpha: 0.24, clip: shell)
        d.decal(d.ellipse(x - r * 0.45, top + rise * 0.55, r * 0.22, rise * 0.3), Tone(1, 1, 0.95), alpha: 0.2, clip: shell)
        for t in [-0.62, -0.22, 0.2, 0.6] as [CGFloat] {
            d.stroke([(x + t * r * 1.02, top), (x + t * r * 0.5, top + rise * 0.82), (x + t * 0.04, top + rise)], tone.shadow, width: 0.005,
                     alpha: 0.45, clip: shell)
        }
        d.stroke([(x - r * 1.06, top + 0.003), (x + r * 1.06, top + 0.003)], drumTone.lit, width: 0.01, alpha: 0.8)
        let lantern = d.rect(x - r * 0.18, top + rise - 0.006, r * 0.36, r * 0.36)
        d.add(lantern, Material(drumTone, grain: .hide), outline: 0.005)
        d.add(d.ellipse(x, top + rise + r * 0.38, r * 0.12, r * 0.12), Material(gilt, gloss: 0.8), outline: 0.004)
    }

    /// A pennant in team paint on a thin pole standing at `at`.
    static func pennant(_ d: inout Draft, at a: P, height: CGFloat, length: CGFloat) {
        let top = (a.0, a.1 + height)
        d.add(d.line([a, top], 0.008), Material(timber), outline: 0.003)
        let flag = d.blob([(top.0 + 0.003, top.1 - 0.002), (top.0 + length * 0.55, top.1 - length * 0.12), (top.0 + length, top.1 - length * 0.22),
                           (top.0 + length * 0.5, top.1 - length * 0.3), (top.0 + 0.003, top.1 - length * 0.38)])
        d.add(flag, Material(team: 1, grain: .cloth), outline: 0.004)
    }

    /// A small round-crowned tree, its trunk at `at`.
    static func tree(_ d: inout Draft, at a: P, size s: CGFloat) {
        d.add(d.line([a, (a.0 + 0.004, a.1 + 0.1 * s)], 0.016 * s, 0.01 * s), Material(timber, grain: .wood), outline: 0.004)
        let c = (a.0, a.1 + 0.13 * s)
        let crown = d.blob([(c.0 - 0.07 * s, c.1 - 0.01 * s), (c.0 - 0.05 * s, c.1 + 0.06 * s), (c.0 + 0.01 * s, c.1 + 0.09 * s),
                            (c.0 + 0.07 * s, c.1 + 0.05 * s), (c.0 + 0.075 * s, c.1 - 0.02 * s), (c.0, c.1 - 0.05 * s)])
        d.add(crown, Material(leaf, grain: .hide))
        d.decal(d.blob([(c.0 + 0.01 * s, c.1 - 0.04 * s), (c.0 + 0.07 * s, c.1 - 0.01 * s), (c.0 + 0.06 * s, c.1 + 0.05 * s),
                        (c.0 + 0.02 * s, c.1)]), Tone(0.15, 0.25, 0.12), alpha: 0.35, clip: crown)
        d.decal(d.ellipse(c.0 - 0.03 * s, c.1 + 0.04 * s, 0.025 * s, 0.018 * s), Tone(0.8, 0.9, 0.5), alpha: 0.25, clip: crown)
    }

    /// Water lapping round `width` of shore or posts at the waterline `y`: a darker band and
    /// foam.
    static func lap(_ d: inout Draft, x0: CGFloat, x1: CGFloat, y: CGFloat) {
        d.decal(d.ellipse((x0 + x1) / 2, y, (x1 - x0) / 2 + 0.02, 0.016), water.scaled(0.7), alpha: 0.45)
        var x = x0
        var i = 0
        while x < x1 {
            d.decal(d.ellipse(x, y + (i % 2 == 0 ? 0.002 : -0.003), 0.02, 0.006), foam, alpha: 0.7)
            x += 0.032
            i += 1
        }
    }

    // MARK: Centre

    /// A monument on the square: a stepped plinth with a bronze plaque and a cloth in team
    /// paint draped over it, under a tapering obelisk with a gilt tip.
    static func monument(_ d: inout Draft) {
        var y: CGFloat = 0
        let courses: [(CGFloat, CGFloat, Tone)] = [(0.21, 0.026, stone.scaled(0.9)), (0.17, 0.026, stone), (0.12, 0.07, marble)]
        var depth: CGFloat = 0, shiftX: CGFloat = 0
        for (i, (w, h, tone)) in courses.enumerated() {
            // Each course stands back on the one below, centred on it.
            if i > 0 {
                let back = (courses[i - 1].0 - w) * 0.9 / 2
                shiftX += oblique.0 * back
                y += oblique.1 * back
            }
            d.shift = (shiftX, 0)
            let front = block(&d, x: 0, width: w, depth: w * 0.9, height: h, base: y, tone: tone)
            if i == 2 {
                let cloth = d.poly([(-0.06, y + h - 0.004), (0.06, y + h - 0.004), (0.05, y + h * 0.45), (0, y + h * 0.3), (-0.05, y + h * 0.45)])
                d.add(cloth, Material(team: 1, grain: .cloth), outline: 0.005)
                d.teamDecal(d.rect(-0.06, y + h - 0.016, 0.12, 0.012), shade: 0.55, alpha: 0.8, clip: cloth)
                d.add(d.rect(-0.026, y + 0.008, 0.052, 0.018), Material(bronze, gloss: 0.5), outline: 0.004)
                d.decal(d.rect(-0.06, y, 0.12, 0.01), dark, alpha: 0.15, clip: front)
            }
            y += h
            depth = w * 0.9
        }
        // The obelisk, square in section, on the middle of the top course.
        let s0: CGFloat = 0.062, s1: CGFloat = 0.034, h: CGFloat = 0.27
        let c = (oblique.0 * depth / 2, y + oblique.1 * depth / 2)
        func corner(_ sx: CGFloat, back: Bool, _ z: CGFloat) -> P {
            let s = s0 + (s1 - s0) * min(z / h, 1)
            return (c.0 + sx * s / 2 - oblique.0 * s / 2 + (back ? oblique.0 * s : 0), c.1 + z - oblique.1 * s / 2 + (back ? oblique.1 * s : 0))
        }
        d.add(d.poly([corner(1, back: false, 0), corner(1, back: true, 0), corner(1, back: true, h), corner(1, back: false, h)]),
              Material(marble.scaled(shaded), shade: 0.6, light: 0.3, grain: .cloth), outline: 0.006)
        let face = d.poly([corner(-1, back: false, 0), corner(1, back: false, 0), corner(1, back: false, h), corner(-1, back: false, h)])
        d.add(face, Material(marble, grain: .cloth), outline: 0.006)
        d.decal(d.poly([corner(-1, back: false, 0), corner(-0.55, back: false, 0), corner(-0.55, back: false, h), corner(-1, back: false, h)]),
                Tone(1, 0.98, 0.92), alpha: 0.25, clip: face)
        for z in [0.07, 0.12, 0.17] as [CGFloat] {
            let a = corner(-0.5, back: false, z), b = corner(0.5, back: false, z)
            d.stroke([a, b], marble.shadow, width: 0.004, alpha: 0.35, clip: face)
        }
        let apex = (c.0, c.1 + h + 0.05)
        d.add(d.poly([corner(1, back: false, h), corner(1, back: true, h), apex]), Material(gilt.scaled(0.7), gloss: 0.6), outline: 0.005)
        d.add(d.poly([corner(-1, back: false, h), corner(1, back: false, h), apex]), Material(gilt, gloss: 0.8), outline: 0.005)
        d.shift = (0, 0)
    }

    /// A water mill: a stone mill house under a tiled roof with its wheel turning in the race
    /// beside it, spokes, paddles and foam.
    static func waterMill(_ d: inout Draft) {
        d.shift = (0.06, 0.01)
        box(&d, width: 0.22, depth: 0.2, height: 0.15, roof: 0.1, wall: stoneWarm, roofTone: tiles, ridgeAlong: false, coursed: true)
        door(&d, x: 0.04, width: 0.05, height: 0.085)
        window(&d, x: -0.05, y: 0.1)
        chimney(&d, at: (0.07, 0.28))
        d.shift = (0, 0)
        // The race along the front, its water running under the wheel.
        let race = d.poly([(-0.21, -0.02), (0.02, -0.02), (0.03, 0.03), (-0.2, 0.035)])
        d.add(race, Material(water, gloss: 0.6), outline: 0.005)
        d.stroke([(-0.2, 0.03), (0.03, 0.026)], stone.scaled(0.85), width: 0.01, alpha: 0.9)
        // The wheel, in the plane of the front: its back rim, the paddles joining the rims,
        // the front rim, spokes and hub.
        let c: P = (-0.1, 0.1), r: CGFloat = 0.09, t = (oblique.0 * 0.04, oblique.1 * 0.04)
        func rim(_ o: P) -> [P] { (0...24).map { i in let a = CGFloat(i) / 24 * 2 * .pi; return (c.0 + o.0 + r * cos(a), c.1 + o.1 + r * sin(a)) } }
        d.add(d.line(rim(t), 0.014), Material(wood.scaled(0.62), grain: .planks), outline: 0.004)
        for i in 0..<12 {
            let a = CGFloat(i) / 12 * 2 * .pi + 0.13
            let p = (c.0 + r * 1.02 * cos(a), c.1 + r * 1.02 * sin(a))
            d.add(d.poly([(p.0 - 0.006 * sin(a), p.1 + 0.006 * cos(a)), (p.0 + t.0 - 0.006 * sin(a), p.1 + t.1 + 0.006 * cos(a)),
                          (p.0 + t.0 + 0.006 * sin(a), p.1 + t.1 - 0.006 * cos(a)), (p.0 + 0.006 * sin(a), p.1 - 0.006 * cos(a))]),
                  Material(wood.scaled(0.85), grain: .planks), outline: 0.003)
        }
        for i in 0..<8 {
            let a = CGFloat(i) / 8 * .pi + 0.2
            d.add(d.line([(c.0 - r * cos(a), c.1 - r * sin(a)), (c.0 + r * cos(a), c.1 + r * sin(a))], 0.009), Material(wood, grain: .wood),
                  outline: 0.003)
        }
        d.add(d.line(rim((0, 0)), 0.016), Material(wood, grain: .planks), outline: 0.004)
        d.add(d.ellipse(c.0, c.1, 0.018, 0.018), Material(iron, gloss: 0.4), outline: 0.004)
        d.add(d.line([c, (c.0 + 0.11, c.1 + 0.03)], 0.012), Material(timber), outline: 0.004)
        // Foam where the paddles meet the water.
        for (x, s) in [(-0.17, 0.8), (-0.12, 1.1), (-0.06, 0.9), (-0.01, 0.6)] as [(CGFloat, CGFloat)] {
            d.decal(d.ellipse(x, 0.012, 0.024 * s, 0.01 * s), foam, alpha: 0.75)
        }
    }

    // MARK: Campus

    /// The campus's schoolhouse: a stone hall with its gable to the front, a bell in a cote
    /// on the gable, a lamp-lit window and a tree beside it.
    static func schoolhouse(_ d: inout Draft) {
        tree(&d, at: (0.17, 0.06), size: 1.05)
        let h: CGFloat = 0.13
        box(&d, width: 0.24, depth: 0.26, height: h, roof: 0.13, wall: stone, roofTone: slate, ridgeAlong: true, coursed: true)
        // The bell cote on the apex.
        let apex: P = (0, h + 0.13)
        d.add(d.rect(apex.0 - 0.028, apex.1 - 0.01, 0.056, 0.07), Material(stone.scaled(1.03), grain: .hide), outline: 0.005)
        d.add(archPath(d, x: apex.0, y: apex.1 + 0.006, width: 0.03, height: 0.044), Material(dark, shade: 0, light: 0), outline: 0.003)
        d.add(d.blob([(apex.0 - 0.012, apex.1 + 0.012), (apex.0 - 0.01, apex.1 + 0.034), (apex.0, apex.1 + 0.04), (apex.0 + 0.01, apex.1 + 0.034),
                      (apex.0 + 0.012, apex.1 + 0.012)]), Material(bronze, gloss: 0.6), outline: 0.003)
        d.add(d.poly([(apex.0 - 0.036, apex.1 + 0.058), (apex.0 + 0.036, apex.1 + 0.058), (apex.0, apex.1 + 0.09)]), Material(slate, grain: .planks),
              outline: 0.005)
        archOpening(&d, x: 0, y: 0, width: 0.06, height: 0.1, sill: stone.scaled(0.8))
        d.add(d.poly([(-0.03, 0), (0.03, 0), (0.03, 0.07), (0, 0.1), (-0.03, 0.07)]), Material(wood.scaled(0.62), grain: .planks), outline: 0.004)
        for x in [-0.08, 0.08] as [CGFloat] {
            d.add(archPath(d, x: x, y: 0.05, width: 0.034, height: 0.05), Material(glow.scaled(0.9), shade: 0.2, light: 0.2), outline: 0.004)
            d.stroke([(x, 0.05), (x, 0.098)], timber, width: 0.004, alpha: 0.8)
        }
        // A round window in the gable.
        d.add(d.ellipse(0, h + 0.05, 0.022, 0.022), Material(dark, shade: 0, light: 0), outline: 0.004)
        d.stroke([(-0.022, h + 0.05), (0.022, h + 0.05)], stone, width: 0.004)
        d.stroke([(0, h + 0.028), (0, h + 0.072)], stone, width: 0.004)
    }

    /// A university: a long two-storey range of dressed stone with arched windows, a gate tower
    /// in the middle with a clock and a domed cupola flying a pennant, and trees before it.
    static func university(_ d: inout Draft) {
        let w: CGFloat = 0.64, h: CGFloat = 0.23
        d.shift = (0, 0.05)
        box(&d, width: w, depth: 0.26, height: h, roof: 0.11, wall: stoneWarm, roofTone: slate, ridgeAlong: false, coursed: true)
        for x in [-0.27, -0.2, -0.13, 0.13, 0.2, 0.27] as [CGFloat] {
            archOpening(&d, x: x, y: 0.035, width: 0.034, height: 0.06, sill: stoneWarm.lit)
            archOpening(&d, x: x, y: 0.135, width: 0.034, height: 0.06, sill: stoneWarm.lit)
        }
        d.stroke([(-w / 2, 0.118), (w / 2, 0.118)], stoneWarm.lit, width: 0.01, alpha: 0.6)
        chimney(&d, at: (-0.22, h + 0.14))
        chimney(&d, at: (0.25, h + 0.14))
        // The gate tower, standing a little proud of the range.
        let tw: CGFloat = 0.15, th: CGFloat = 0.4
        d.shift = (0, 0.012)
        let tower = block(&d, x: 0, width: tw, depth: 0.15, height: th, tone: stone, top: true)
        dress(&d, front: tower, x0: -tw / 2, x1: tw / 2, h: th, beams: false, coursed: true, wall: stone)
        archOpening(&d, x: 0, y: 0, width: 0.07, height: 0.12, sill: nil)
        d.add(d.poly([(-0.035, 0), (-0.03, 0), (-0.03, 0.09), (-0.035, 0.09)]), Material(wood.scaled(0.7), grain: .planks), outline: 0.003)
        archOpening(&d, x: 0, y: 0.17, width: 0.04, height: 0.07, sill: stone.lit)
        // The clock.
        d.add(d.ellipse(0, th - 0.07, 0.034, 0.034), Material(Tone(0.95, 0.92, 0.82)), outline: 0.006)
        d.stroke([(0, th - 0.07), (0, th - 0.048)], dark, width: 0.006)
        d.stroke([(0, th - 0.07), (0.016, th - 0.078)], dark, width: 0.005)
        d.stroke([(-tw / 2 - 0.006, th - 0.01), (tw / 2 + 0.006, th - 0.01)], stone.lit, width: 0.014, alpha: 0.9)
        // The cupola on the tower's top.
        let top = (oblique.0 * 0.075, th + oblique.1 * 0.075)
        dome(&d, x: top.0, y: top.1, radius: 0.052, drum: 0.05, rise: 0.06, tone: slate.scaled(1.1), drumTone: stone.scaled(1.05))
        pennant(&d, at: (top.0, top.1 + 0.05 + 0.06 + 0.026), height: 0.07, length: 0.08)
        d.shift = (0, 0)
        tree(&d, at: (-0.26, -0.02), size: 1.1)
        tree(&d, at: (0.28, -0.03), size: 1.0)
    }

    // MARK: Market

    /// The market quarter's yard: a two-wheeled cart loaded with barrels and sacks, crates
    /// stacked beside it.
    static func marketYard(_ d: inout Draft) {
        // Crates at the back, to the east.
        for (x, y, s) in [(0.12, 0.05, 1.0), (0.18, 0.02, 0.9), (0.15, 0.1, 0.85)] as [(CGFloat, CGFloat, CGFloat)] {
            block(&d, x: x, width: 0.07 * s, depth: 0.06 * s, height: 0.06 * s, base: y, tone: wood.scaled(1.1), grain: .planks, outline: 0.005)
        }
        // The cart bed and its load.
        let bed = d.poly([(-0.17, 0.05), (0.06, 0.05), (0.08, 0.09), (-0.15, 0.09)])
        d.add(d.poly([(0.06, 0.05), (0.09, 0.07), (0.1, 0.105), (0.08, 0.09)]), Material(wood.scaled(0.6), grain: .planks), outline: 0.004)
        for (x, tone) in [(-0.12, wood.scaled(0.9)), (-0.07, wood.scaled(0.82))] as [(CGFloat, Tone)] {
            let barrel = d.blob([(x - 0.024, 0.085), (x - 0.03, 0.12), (x - 0.024, 0.155), (x + 0.024, 0.155), (x + 0.03, 0.12), (x + 0.024, 0.085)])
            d.add(barrel, Material(tone, grain: .planks), outline: 0.004)
            for y in [0.1, 0.14] as [CGFloat] { d.stroke([(x - 0.03, y), (x + 0.03, y)], iron, width: 0.004, clip: barrel) }
        }
        for (x, y) in [(-0.01, 0.1), (0.035, 0.095), (0.012, 0.13)] as [(CGFloat, CGFloat)] {
            let sack = d.blob([(x - 0.03, y - 0.008), (x - 0.026, y + 0.025), (x, y + 0.035), (x + 0.026, y + 0.025), (x + 0.03, y - 0.008)])
            d.add(sack, Material(Tone(0.84, 0.76, 0.58), grain: .cloth), outline: 0.004)
        }
        d.add(bed, Material(wood, grain: .planks), outline: 0.005)
        // Shafts resting on the ground, and the wheel.
        d.add(d.line([(-0.16, 0.06), (-0.24, 0.0)], 0.008), Material(wood.scaled(0.85)), outline: 0.003)
        let c: P = (-0.04, 0.05)
        let wheel = (0...24).map { i -> P in let a = CGFloat(i) / 24 * 2 * .pi; return (c.0 + 0.05 * cos(a), c.1 + 0.05 * sin(a)) }
        for i in 0..<6 {
            let a = CGFloat(i) / 6 * .pi
            d.add(d.line([(c.0 - 0.05 * cos(a), c.1 - 0.05 * sin(a)), (c.0 + 0.05 * cos(a), c.1 + 0.05 * sin(a))], 0.006), Material(wood.scaled(0.8)),
                  outline: 0.002)
        }
        d.add(d.line(wheel, 0.011), Material(wood.scaled(0.7), grain: .planks), outline: 0.004)
        d.add(d.ellipse(c.0, c.1, 0.012, 0.012), Material(iron), outline: 0.003)
    }

    /// A bank: a counting house in the Italian manner, its ground floor of rusticated stone
    /// with an arched door, ochre walls above with arched windows under a heavy cornice, and
    /// three gilt balls hanging from a bracket.
    static func bank(_ d: inout Draft) {
        let w: CGFloat = 0.28, dp: CGFloat = 0.22, h: CGFloat = 0.24, ground: CGFloat = 0.095
        let x0 = -w / 2, x1 = w / 2, b = (oblique.0 * dp, oblique.1 * dp)
        // The east side, the low roof, then the front.
        d.add(d.poly([(x1, 0), (x1 + b.0, b.1), (x1 + b.0, h + b.1), (x1, h)]), Material(ochre.scaled(shaded), shade: 0.6, light: 0.3, grain: .cloth))
        let roof = d.poly([(x0 - 0.012, h + 0.012), (x1 + 0.012, h + 0.012), (x1 + 0.012 + b.0, h + 0.012 + b.1), (x0 - 0.012 + b.0, h + 0.012 + b.1),
                           (x0 + b.0 / 2, h + 0.06 + b.1 / 2)])
        d.add(roof, Material(tiles.scaled(0.95), shade: 0.6, grain: .planks))
        courses(&d, roof: roof, from: (x0 - 0.012, h + 0.012), to: (x0 - 0.012 + b.0, h + 0.012 + b.1), depth: (w + 0.024, 0), tone: tiles)
        let upper = d.rect(x0, ground, w, h - ground)
        d.add(upper, Material(ochre, grain: .cloth))
        let lower = d.rect(x0, 0, w, ground)
        d.add(lower, Material(stone, grain: .hide))
        // Rustication: deep joints between big blocks.
        for (i, y) in [0.0, 0.032, 0.064].enumerated() {
            d.stroke([(x0, y + 0.032), (x1, y + 0.032)], stone.shadow, width: 0.006, alpha: 0.6, clip: lower)
            var x = x0 + (i % 2 == 0 ? 0.035 : 0.06)
            while x < x1 {
                d.stroke([(x, y), (x, y + 0.032)], stone.shadow, width: 0.005, alpha: 0.5, clip: lower)
                x += 0.06
            }
        }
        d.decal(d.rect(x0, h - 0.035, w, 0.035), dark, alpha: 0.2, clip: upper)
        d.decal(d.rect(x0, ground - 0.004, w, 0.012), dark, alpha: 0.25, clip: upper)
        // The door, its fanlight gilt, and the windows above.
        archOpening(&d, x: 0, y: 0, width: 0.064, height: 0.085, sill: stone.scaled(0.8))
        d.add(d.poly([(-0.032, 0), (0.032, 0), (0.032, 0.055), (-0.032, 0.055)]), Material(wood.scaled(0.55), grain: .planks), outline: 0.004)
        d.stroke([(0, 0.004), (0, 0.054)], dark, width: 0.004, alpha: 0.6)
        for x in [-0.09, 0.09] as [CGFloat] { archOpening(&d, x: x, y: 0.03, width: 0.03, height: 0.045, sill: nil) }
        for x in [-0.085, 0, 0.085] as [CGFloat] {
            archOpening(&d, x: x, y: 0.13, width: 0.036, height: 0.07, sill: ochre.lit)
            d.stroke([(x - 0.024, 0.208), (x, 0.222), (x + 0.024, 0.208)], ochre.lit, width: 0.006, alpha: 0.8)
        }
        d.stroke([(x0, ground + 0.004), (x1, ground + 0.004)], stone.lit, width: 0.01, alpha: 0.85)
        // The cornice.
        d.add(d.poly([(x0 - 0.016, h - 0.012), (x1 + 0.016, h - 0.012), (x1 + 0.02, h + 0.014), (x0 - 0.02, h + 0.014)]),
              Material(stone.scaled(1.05), grain: .hide), outline: 0.005)
        d.add(d.poly([(x1 + 0.016, h - 0.012), (x1 + 0.016 + b.0, h - 0.012 + b.1), (x1 + 0.02 + b.0, h + 0.014 + b.1), (x1 + 0.02, h + 0.014)]),
              Material(stone.scaled(0.75), shade: 0.6), outline: 0.005)
        // The bracket and its three gilt balls.
        d.add(d.line([(x0 - 0.002, 0.17), (x0 - 0.05, 0.17), (x0 - 0.05, 0.16)], 0.006), Material(iron), outline: 0.002)
        for (x, y) in [(-0.207, 0.135), (-0.183, 0.135), (-0.195, 0.113)] as [(CGFloat, CGFloat)] {
            d.add(d.ellipse(x, y, 0.013, 0.013), Material(gilt, gloss: 0.9), outline: 0.003)
        }
        d.stroke([(-0.195, 0.16), (-0.195, 0.148)], iron, width: 0.003)
    }

    // MARK: Workshop

    /// The workshop quarter's yard: logs stacked end on, a sawhorse with a plank, and a timber
    /// crane with its hook hanging.
    static func workshopYard(_ d: inout Draft) {
        // The crane: an upright braced on the ground, its jib reaching west, a hook on a rope.
        d.add(d.line([(0.1, 0), (0.1, 0.3)], 0.016, 0.012), Material(timber, grain: .wood), outline: 0.004)
        d.add(d.line([(0.04, 0), (0.1, 0.12)], 0.009), Material(timber), outline: 0.003)
        d.add(d.line([(0.16, 0), (0.1, 0.12)], 0.009), Material(timber), outline: 0.003)
        d.add(d.line([(0.12, 0.29), (-0.08, 0.27)], 0.012), Material(timber, grain: .wood), outline: 0.004)
        d.add(d.line([(0.1, 0.2), (0.0, 0.272)], 0.008), Material(timber), outline: 0.003)
        d.stroke([(-0.06, 0.27), (-0.06, 0.17)], Tone(0.7, 0.62, 0.45), width: 0.004)
        d.add(d.line([(-0.07, 0.17), (-0.06, 0.155), (-0.05, 0.17)], 0.005), Material(iron), outline: 0.002)
        // Logs end on, in a pyramid.
        for (x, y) in [(-0.16, 0.025), (-0.11, 0.025), (-0.06, 0.025), (-0.135, 0.07), (-0.085, 0.07), (-0.11, 0.115)] as [(CGFloat, CGFloat)] {
            d.add(d.line([(x, y), (x + 0.05, y + 0.04)], 0.044), Material(wood.scaled(0.7), grain: .wood), outline: 0.004)
            d.add(d.ellipse(x, y, 0.022, 0.022), Material(Tone(0.86, 0.72, 0.5), grain: .wood), outline: 0.004)
            d.stroke([(x - 0.008, y), (x + 0.008, y)], wood.scaled(0.7), width: 0.003, alpha: 0.5)
        }
        // The sawhorse and its plank.
        for x in [0.04, 0.18] as [CGFloat] {
            d.add(d.line([(x - 0.02, -0.02), (x + 0.005, 0.05)], 0.007), Material(wood), outline: 0.003)
            d.add(d.line([(x + 0.025, -0.015), (x + 0.005, 0.05)], 0.007), Material(wood.scaled(0.85)), outline: 0.003)
        }
        d.add(d.poly([(0.0, 0.048), (0.24, 0.048), (0.25, 0.064), (0.01, 0.064)]), Material(Tone(0.82, 0.66, 0.44), grain: .planks), outline: 0.004)
    }

    /// A workshop: a brick-and-timber shop with its gable to the front, its big doors open on
    /// a glowing forge, a tall chimney, an anvil before it and a cart wheel leaning on the wall.
    static func workshop(_ d: inout Draft) {
        let h: CGFloat = 0.13
        // The chimney at the back, to the east.
        block(&d, x: 0.09, width: 0.045, depth: 0.045, height: 0.33, base: 0.12, tone: brick, grain: .hide, outline: 0.005)
        d.decal(d.ellipse(0.12, 0.5, 0.03, 0.022), Tone(0.5, 0.5, 0.52), alpha: 0.35)
        d.decal(d.ellipse(0.15, 0.53, 0.035, 0.02), Tone(0.6, 0.6, 0.62), alpha: 0.25)
        box(&d, width: 0.26, depth: 0.24, height: h, roof: 0.1, wall: brick, roofTone: shingle, ridgeAlong: true, beams: false, coursed: true)
        // The doors open on the forge.
        let opening = d.rect(-0.06, 0, 0.12, 0.1)
        d.add(opening, Material(dark, shade: 0, light: 0), outline: 0.005)
        d.decal(d.ellipse(0.0, 0.03, 0.05, 0.04), Tone(1, 0.55, 0.2), alpha: 0.75, clip: opening)
        d.decal(d.ellipse(0.0, 0.025, 0.025, 0.02), Tone(1, 0.85, 0.45), alpha: 0.85, clip: opening)
        d.add(d.poly([(-0.06, 0), (-0.09, -0.012), (-0.09, 0.09), (-0.06, 0.1)]), Material(wood.scaled(0.8), grain: .planks), outline: 0.004)
        d.add(d.poly([(0.06, 0), (0.08, -0.01), (0.08, 0.09), (0.06, 0.1)]), Material(wood.scaled(0.7), grain: .planks), outline: 0.004)
        d.add(d.rect(-0.075, 0.1, 0.15, 0.014), Material(timber, grain: .wood), outline: 0.004)
        // The anvil on its block, and the leaning wheel.
        d.add(d.rect(-0.18, -0.015, 0.04, 0.04), Material(wood.scaled(0.8), grain: .wood), outline: 0.004)
        d.add(d.poly([(-0.195, 0.025), (-0.13, 0.025), (-0.135, 0.04), (-0.12, 0.05), (-0.19, 0.05), (-0.212, 0.044)]), Material(iron, gloss: 0.5),
              outline: 0.004)
        let c: P = (0.16, 0.05)
        for i in 0..<6 {
            let a = CGFloat(i) / 6 * .pi + 0.3
            d.add(d.line([(c.0 - 0.045 * cos(a) * 0.6, c.1 - 0.045 * sin(a)), (c.0 + 0.045 * cos(a) * 0.6, c.1 + 0.045 * sin(a))], 0.005),
                  Material(wood.scaled(0.8)), outline: 0.002)
        }
        d.add(d.line((0...24).map { i -> P in let a = CGFloat(i) / 24 * 2 * .pi; return (c.0 + 0.045 * cos(a) * 0.6, c.1 + 0.045 * sin(a)) }, 0.01),
              Material(wood.scaled(0.7), grain: .planks), outline: 0.004)
    }

    // MARK: Harbor

    /// The harbor's pier: a plank deck on posts running out over the water, a rowing boat tied
    /// to it, crates and a coil of rope.
    static func pier(_ d: inout Draft) {
        let deck: [P] = [(-0.2, 0.04), (0.14, 0.04), (0.24, 0.16), (-0.1, 0.16)]
        // Posts, then the deck on them.
        for (x, y) in [(-0.19, 0.04), (-0.05, 0.04), (0.09, 0.04), (0.14, 0.04), (0.21, 0.125)] as [(CGFloat, CGFloat)] {
            d.add(d.rect(x - 0.008, y - 0.05, 0.016, 0.065), Material(timber, grain: .wood), outline: 0.003)
            lap(&d, x0: x - 0.01, x1: x + 0.012, y: y - 0.045)
        }
        let top = d.poly(deck)
        d.add(d.poly([(-0.2, 0.04), (0.14, 0.04), (0.14, 0.022), (-0.2, 0.022)]), Material(wood.scaled(0.7), grain: .planks), outline: 0.004)
        d.add(d.poly([(0.14, 0.04), (0.24, 0.16), (0.24, 0.142), (0.14, 0.022)]), Material(wood.scaled(0.55), grain: .planks), outline: 0.004)
        d.add(top, Material(Tone(0.7, 0.55, 0.36), grain: .planks), outline: 0.005)
        var x: CGFloat = -0.17
        while x < 0.14 {
            d.stroke([(x, 0.04), (x + 0.1, 0.16)], wood.scaled(0.6), width: 0.003, alpha: 0.5, clip: top)
            x += 0.035
        }
        // A bollard, crates and the rope.
        d.add(d.rect(-0.17, 0.05, 0.018, 0.03), Material(timber, grain: .wood), outline: 0.003)
        block(&d, x: 0.12, width: 0.06, depth: 0.05, height: 0.05, base: 0.09, tone: wood.scaled(1.1), grain: .planks, outline: 0.004)
        block(&d, x: 0.06, width: 0.05, depth: 0.05, height: 0.045, base: 0.1, tone: wood, grain: .planks, outline: 0.004)
        d.add(d.ellipse(-0.03, 0.08, 0.026, 0.012), Material(straw.scaled(0.85), grain: .cloth), outline: 0.003)
        d.decal(d.ellipse(-0.03, 0.08, 0.012, 0.005), dark, alpha: 0.5)
        // The boat, moored along the front.
        d.decal(d.ellipse(-0.06, -0.032, 0.13, 0.018), water.scaled(0.6), alpha: 0.4)
        let hull = d.blob([(-0.19, 0.0), (-0.16, -0.035), (-0.06, -0.045), (0.05, -0.035), (0.08, 0.004), (-0.06, -0.005)])
        d.add(hull, Material(wood.scaled(0.85), grain: .planks), outline: 0.005)
        d.stroke([(-0.18, -0.003), (-0.06, -0.012), (0.07, 0.0)], Tone(0.9, 0.85, 0.72), width: 0.007, alpha: 0.9, clip: hull)
        d.add(d.ellipse(-0.06, -0.003, 0.11, 0.012), Material(wood.scaled(0.55), shade: 0.4), outline: 0.003)
        d.add(d.line([(-0.1, 0.0), (-0.02, 0.035)], 0.005), Material(wood), outline: 0.002)
        d.stroke([(-0.17, 0.0), (-0.165, 0.065)], Tone(0.7, 0.62, 0.45), width: 0.003)
        lap(&d, x0: -0.19, x1: 0.08, y: -0.04)
    }

    /// A lighthouse on its rock: a tapering tower banded in team paint, a gallery, a glazed
    /// lantern burning bright, and a dark cap.
    static func lighthouse(_ d: inout Draft) {
        // The rock.
        let rock = d.blob([(-0.14, 0.0), (-0.12, 0.04), (-0.05, 0.065), (0.06, 0.07), (0.13, 0.04), (0.15, 0.0), (0.04, -0.03), (-0.08, -0.025)])
        d.add(rock, Material(Tone(0.46, 0.44, 0.42), grain: .hide))
        d.decal(d.blob([(0.02, -0.03), (0.15, 0.0), (0.12, 0.05), (0.04, 0.03)]), dark, alpha: 0.3, clip: rock)
        d.decal(d.blob([(-0.12, 0.03), (-0.05, 0.06), (-0.02, 0.045), (-0.09, 0.02)]), Tone(1, 0.97, 0.9), alpha: 0.2, clip: rock)
        lap(&d, x0: -0.15, x1: 0.15, y: -0.012)
        // The tower.
        let y0: CGFloat = 0.045, y1: CGFloat = 0.33, r0: CGFloat = 0.06, r1: CGFloat = 0.042
        let foot = (0...8).map { i -> P in
            let a = CGFloat(i) / 8 * .pi
            return (r0 * cos(a), y0 - 0.014 * sin(a))
        }
        let body = d.poly([(-r0, y0), (-r1, y1), (r1, y1)] + foot)
        d.add(body, Material(Tone(0.93, 0.9, 0.84), grain: .cloth))
        for (z0, z1) in [(0.12, 0.165), (0.235, 0.28)] as [(CGFloat, CGFloat)] {
            let t0 = (z0 - y0) / (y1 - y0), t1 = (z1 - y0) / (y1 - y0)
            let ra = r0 + (r1 - r0) * t0, rb = r0 + (r1 - r0) * t1
            let band = d.poly([(-ra, z0), (-ra * 0.6, z0 - 0.008), (0, z0 - 0.011), (ra * 0.6, z0 - 0.008), (ra, z0), (rb, z1), (rb * 0.6, z1 - 0.008),
                               (0, z1 - 0.011), (-rb * 0.6, z1 - 0.008), (-rb, z1)])
            d.add(band, Material(team: 1, grain: .cloth), outline: 0)
        }
        d.decal(d.poly([(r0 * 0.25, y0 - 0.02), (r0 + 0.01, y0 - 0.02), (r1 + 0.01, y1), (r1 * 0.25, y1)]), dark, alpha: 0.3, clip: body)
        d.decal(d.poly([(-r0 * 0.85, y0), (-r0 * 0.45, y0), (-r1 * 0.45, y1), (-r1 * 0.85, y1)]), Tone(1, 0.98, 0.92), alpha: 0.22, clip: body)
        d.add(d.rect(-0.007, 0.07, 0.014, 0.03), Material(dark, shade: 0, light: 0), outline: 0.003)
        d.add(d.rect(-0.006, 0.2, 0.012, 0.022), Material(dark, shade: 0, light: 0), outline: 0.003)
        // The gallery and its rail.
        d.add(d.ellipse(0, y1 + 0.004, r1 + 0.026, 0.012), Material(stone.scaled(0.9)), outline: 0.005)
        d.add(d.rect(-r1 - 0.022, y1 + 0.004, 2 * r1 + 0.044, 0.008), Material(stone.scaled(0.85)), outline: 0.004)
        // The halo, the lantern and its bars.
        d.decal(d.ellipse(0, y1 + 0.045, 0.1, 0.07), glow, alpha: 0.22)
        d.decal(d.ellipse(0, y1 + 0.045, 0.055, 0.04), glow, alpha: 0.3)
        let lantern = d.rect(-0.03, y1 + 0.014, 0.06, 0.052)
        d.add(lantern, Material(Tone(1, 0.9, 0.6), shade: 0.15, light: 0.1), outline: 0.005)
        d.decal(d.ellipse(0, y1 + 0.04, 0.018, 0.016), Tone(1, 1, 0.9), alpha: 0.95, clip: lantern)
        for x in [-0.01, 0.01] as [CGFloat] { d.stroke([(x, y1 + 0.014), (x, y1 + 0.066)], iron, width: 0.004, alpha: 0.8) }
        // The cap and finial.
        let cap = d.poly([(-0.044, y1 + 0.064), (0.044, y1 + 0.064), (0, y1 + 0.12)])
        d.add(cap, Material(iron.scaled(0.9), grain: .metal), outline: 0.005)
        d.decal(d.poly([(0, y1 + 0.12), (0.044, y1 + 0.064), (0.01, y1 + 0.064)]), dark, alpha: 0.3, clip: cap)
        d.add(d.ellipse(0, y1 + 0.124, 0.01, 0.01), Material(gilt, gloss: 0.8), outline: 0.003)
    }

    // MARK: Barracks

    /// The barracks quarter's drill yard: a palisade, an archery butt, a straw-headed dummy and
    /// the owner's banner on a pole.
    static func drillYard(_ d: inout Draft) {
        // The palisade at the back.
        var x: CGFloat = -0.18
        var i = 0
        while x < 0.22 {
            let y = 0.12 + (x + 0.18) * 0.12, h = 0.12 + CGFloat(i % 3) * 0.008
            d.add(d.poly([(x - 0.014, y), (x + 0.014, y), (x + 0.014, y + h), (x, y + h + 0.02), (x - 0.014, y + h)]),
                  Material(wood.scaled(i % 2 == 0 ? 0.95 : 0.85), grain: .wood), outline: 0.004)
            x += 0.03
            i += 1
        }
        d.stroke([(-0.18, 0.2), (0.22, 0.248)], timber, width: 0.01, alpha: 0.9)
        banner(&d, pole: (0.14, 0.06), height: 0.32, width: 0.13, drop: 0.09)
        // The butt: a straw boss on a stand with painted rings.
        d.add(d.line([(-0.13, 0.0), (-0.11, 0.1)], 0.008), Material(timber), outline: 0.003)
        d.add(d.line([(-0.06, 0.0), (-0.09, 0.1)], 0.008), Material(timber), outline: 0.003)
        d.add(d.ellipse(-0.1, 0.12, 0.055, 0.055), Material(straw, grain: .hide), outline: 0.005)
        d.add(d.ellipse(-0.1, 0.12, 0.036, 0.036), Material(Tone(0.95, 0.92, 0.84)), outline: 0)
        d.add(d.ellipse(-0.1, 0.12, 0.018, 0.018), Material(Tone(0.75, 0.18, 0.14)), outline: 0)
        d.add(d.line([(-0.12, 0.13), (-0.08, 0.11)], 0.004), Material(timber), outline: 0.002)
        // The dummy: a post, a crossbar and a sack for a head.
        d.add(d.line([(0.06, -0.02), (0.06, 0.16)], 0.012), Material(timber, grain: .wood), outline: 0.004)
        d.add(d.line([(0.0, 0.12), (0.12, 0.12)], 0.01), Material(timber, grain: .wood), outline: 0.004)
        d.add(d.blob([(0.03, 0.04), (0.025, 0.12), (0.06, 0.13), (0.095, 0.12), (0.09, 0.04)]), Material(Tone(0.8, 0.72, 0.52), grain: .cloth),
              outline: 0.004)
        d.add(d.ellipse(0.06, 0.165, 0.024, 0.026), Material(Tone(0.84, 0.76, 0.56), grain: .cloth), outline: 0.004)
    }

    /// A barracks: a long, low stone hall under a tiled roof, round shields in team paint hung
    /// along its front, and a rack of spears by the door.
    static func barracks(_ d: inout Draft) {
        let h: CGFloat = 0.12
        box(&d, width: 0.3, depth: 0.18, height: h, roof: 0.09, wall: stone, roofTone: tiles.scaled(0.92), ridgeAlong: false, coursed: true)
        archOpening(&d, x: 0.0, y: 0, width: 0.06, height: 0.09, sill: stone.scaled(0.8))
        d.add(d.poly([(-0.03, 0), (0.03, 0), (0.03, 0.06), (-0.03, 0.06)]), Material(wood.scaled(0.6), grain: .planks), outline: 0.004)
        for x in [-0.06, 0.06, -0.108, 0.108] as [CGFloat] {
            let shield = d.ellipse(x, 0.058, 0.02, 0.022)
            d.add(shield, Material(team: 1, grain: .hide), outline: 0.004)
            d.teamDecal(d.rect(x - 0.02, 0.053, 0.04, 0.01), shade: 0.55, alpha: 0.7, clip: shield)
            d.add(d.ellipse(x, 0.058, 0.006, 0.006), Material(iron, gloss: 0.6), outline: 0.002)
        }
        // The spear rack.
        d.add(d.rect(-0.235, 0.06, 0.062, 0.008), Material(timber), outline: 0.003)
        for (i, x) in [-0.228, -0.213, -0.198, -0.183].enumerated() {
            let top = 0.17 + CGFloat(i % 2) * 0.012
            d.add(d.line([(x, -0.01), (x + 0.01, top)], 0.005), Material(wood), outline: 0.002)
            d.add(d.poly([(x + 0.006, top), (x + 0.014, top), (x + 0.012, top + 0.03)]), Material(iron, gloss: 0.6), outline: 0.002)
        }
        d.add(d.rect(-0.235, 0.0, 0.062, 0.008), Material(timber), outline: 0.003)
    }

    /// A stable: a timber stable under thatch with two half doors, a horse looking out of one,
    /// a hay rick at its side and a water trough before it.
    static func stable(_ d: inout Draft) {
        let h: CGFloat = 0.115
        box(&d, width: 0.3, depth: 0.2, height: h, roof: 0.11, wall: wood, roofTone: thatch, ridgeAlong: false, thatched: true, planked: true)
        for x in [-0.065, 0.065] as [CGFloat] {
            d.add(d.rect(x - 0.034, 0.045, 0.068, 0.055), Material(dark, shade: 0, light: 0), outline: 0.004)
            d.add(d.rect(x - 0.036, 0, 0.072, 0.048), Material(wood.scaled(0.75), grain: .planks), outline: 0.004)
            d.stroke([(x - 0.032, 0.004), (x + 0.032, 0.044)], timber, width: 0.005, alpha: 0.7)
        }
        // The horse's head over the west door, turned to the west.
        let hx: CGFloat = -0.065
        let neck = d.blob([(hx - 0.01, 0.05), (hx - 0.022, 0.085), (hx - 0.03, 0.105), (hx + 0.002, 0.11), (hx + 0.018, 0.07), (hx + 0.016, 0.05)])
        d.add(neck, Material(horseCoat, grain: .hide), outline: 0.004)
        let head = d.blob([(hx - 0.034, 0.112), (hx - 0.06, 0.088), (hx - 0.07, 0.072), (hx - 0.058, 0.064), (hx - 0.03, 0.078), (hx - 0.004, 0.1),
                           (hx - 0.01, 0.118)])
        d.add(head, Material(horseCoat, grain: .hide), outline: 0.004)
        d.decal(d.line([(hx - 0.028, 0.108), (hx - 0.056, 0.074)], 0.008), Tone(0.95, 0.92, 0.86), alpha: 0.85, clip: head)
        d.add(d.poly([(hx - 0.018, 0.112), (hx - 0.012, 0.13), (hx - 0.006, 0.112)]), Material(horseCoat.scaled(0.9)), outline: 0.003)
        d.add(d.ellipse(hx - 0.03, 0.098, 0.004, 0.004), Material(dark, shade: 0, light: 0), outline: 0)
        d.add(d.rect(hx - 0.036, 0.045, 0.072, 0.008), Material(wood.scaled(0.8)), outline: 0.003)
        // The hay rick to the east, the trough in front.
        let rick = d.blob([(0.16, 0.0), (0.16, 0.06), (0.2, 0.1), (0.24, 0.06), (0.24, 0.0), (0.2, -0.012)])
        d.add(rick, Material(straw, grain: .hide))
        d.decal(d.rect(0.21, -0.02, 0.04, 0.13), dark, alpha: 0.2, clip: rick)
        block(&d, x: -0.15, width: 0.08, depth: 0.04, height: 0.03, base: -0.02, tone: wood.scaled(0.9), grain: .planks, top: false, outline: 0.004)
        d.add(d.poly([(-0.19, 0.01), (-0.11, 0.01), (-0.11 + 0.017, 0.03), (-0.19 + 0.017, 0.03)]), Material(water, gloss: 0.7), outline: 0.003)
    }

    // MARK: Theater

    /// The theater quarter's stage: a timber platform under a canopy on posts, a curtain in
    /// team paint drawn across its back, and two masks over it.
    static func stage(_ d: inout Draft) {
        let w: CGFloat = 0.3, dp: CGFloat = 0.14
        let b = (oblique.0 * dp, oblique.1 * dp)
        // The curtain at the back, between the back posts.
        let curtain = d.poly([(-w / 2 + b.0, 0.05 + b.1), (w / 2 + b.0, 0.05 + b.1), (w / 2 + b.0, 0.2 + b.1), (-w / 2 + b.0, 0.2 + b.1)])
        d.add(curtain, Material(team: 1, grain: .cloth), outline: 0.005)
        for t in stride(from: CGFloat(0.08), to: 1, by: 0.14) {
            d.teamDecal(d.rect(-w / 2 + b.0 + w * t, 0.05 + b.1, 0.012, 0.15), shade: 0.5, alpha: 0.5, clip: curtain)
        }
        for x in [-w / 2 + b.0, w / 2 + b.0] { d.add(d.rect(x - 0.008, b.1, 0.016, 0.22), Material(timber, grain: .wood), outline: 0.004) }
        // The platform.
        block(&d, x: 0, width: w, depth: dp, height: 0.05, tone: wood, grain: .planks, outline: 0.006)
        d.add(d.poly([(-0.03, 0), (0.03, 0), (0.024, 0.012), (-0.024, 0.012)]), Material(wood.scaled(0.8), grain: .planks), outline: 0.003)
        // The front posts and the canopy over all.
        for x in [-w / 2 + 0.008, w / 2 - 0.008] { d.add(d.rect(x - 0.008, 0.05, 0.016, 0.17), Material(timber, grain: .wood), outline: 0.004) }
        let canopy = d.poly([(-w / 2 - 0.02, 0.21), (w / 2 + 0.02, 0.21), (w / 2 + 0.02 + b.0, 0.23 + b.1), (-w / 2 - 0.02 + b.0, 0.23 + b.1)])
        d.add(canopy, Material(shingle, grain: .planks), outline: 0.006)
        d.add(d.rect(-w / 2 - 0.02, 0.2, w + 0.04, 0.016), Material(timber, grain: .wood), outline: 0.004)
        // Comedy and tragedy, gilt, on the canopy's front.
        for (x, smile) in [(-0.03, true), (0.03, false)] as [(CGFloat, Bool)] {
            d.add(d.blob([(x - 0.02, 0.25), (x - 0.017, 0.226), (x, 0.214), (x + 0.017, 0.226), (x + 0.02, 0.25), (x, 0.256)]), Material(gilt, gloss: 0.6),
                  outline: 0.003)
            d.stroke(smile ? [(x - 0.01, 0.232), (x, 0.226), (x + 0.01, 0.232)] : [(x - 0.01, 0.226), (x, 0.232), (x + 0.01, 0.226)], dark,
                     width: 0.003, alpha: 0.8)
        }
    }

    /// An amphitheater: tiers of stone seats in a half bowl opening to the front, a colonnade
    /// round its rim, the orchestra floor, and a low stage hung with a cloth in team paint.
    static func amphitheater(_ d: inout Draft) {
        let k = depth
        let c: P = (0, 0.14)
        let rim: CGFloat = 0.4, inner: CGFloat = 0.13, tiers = 6, height: CGFloat = 0.17
        func at(_ r: CGFloat, _ a: CGFloat, _ z: CGFloat) -> P { (c.0 + r * cos(a), c.1 + r * sin(a) * k + z) }
        let arc = (0...24).map { CGFloat($0) / 24 * .pi }
        func radius(_ i: Int) -> CGFloat { rim - (rim - inner) * CGFloat(i) / CGFloat(tiers) }
        func z(_ i: Int) -> CGFloat { height * (1 - CGFloat(i) / CGFloat(tiers)) }
        // The colonnade round the back of the rim: its back wall, then columns before it.
        let wallTop = z(0) + 0.07
        d.add(d.poly(arc.map { at(rim + 0.02, $0, z(0)) } + arc.reversed().map { at(rim + 0.02, $0, wallTop) }),
              Material(stoneWarm.scaled(0.8), shade: 0.5, grain: .hide), outline: 0.006)
        d.add(d.poly(arc.map { at(rim + 0.02, $0, wallTop) } + arc.reversed().map { at(rim - 0.01, $0, wallTop + 0.004) }),
              Material(tiles.scaled(0.9), shade: 0.5, grain: .planks), outline: 0.005)
        // The tiers, outermost (highest) first.
        for i in 0..<tiers {
            let ro = radius(i), ri = radius(i + 1), zo = z(i), zi = z(i + 1)
            let seat = d.poly(arc.map { at(ro, $0, zo) } + arc.reversed().map { at(ri, $0, zo) })
            d.add(seat, Material(marble.scaled(0.97 - CGFloat(i) * 0.012), shade: 0.4, grain: .cloth), outline: 0.003)
            let riser = d.poly(arc.map { at(ri, $0, zo) } + arc.reversed().map { at(ri, $0, zi) })
            d.add(riser, Material(stoneWarm.scaled(0.78), shade: 0.4, grain: .hide), outline: 0.003)
            if i % 2 == 1 {
                for a in [CGFloat.pi * 0.33, .pi * 0.67] {
                    d.stroke([at(ro, a, zo), at(ri, a, zo)], stoneWarm.shadow, width: 0.006, alpha: 0.5)
                }
            }
        }
        // The orchestra.
        d.add(d.poly(arc.map { at(inner, $0, 0) } + [at(inner, 0, 0)]), Material(sand, grain: .hide), outline: 0.004)
        // The cut ends of the tiers, facing the front.
        for side in [-1, 1] as [CGFloat] {
            var profile: [P] = [(c.0 + side * inner, c.1)]
            for i in stride(from: tiers - 1, through: 0, by: -1) {
                profile.append((c.0 + side * radius(i + 1), c.1 + z(i)))
                profile.append((c.0 + side * radius(i), c.1 + z(i)))
            }
            profile.append((c.0 + side * (rim + 0.02), c.1 + z(0)))
            profile.append((c.0 + side * (rim + 0.02), c.1 + wallTop))
            profile.append((c.0 + side * (rim + 0.02), c.1))
            let end = d.poly(profile)
            d.add(end, Material(stoneWarm.scaled(side < 0 ? 1.0 : 0.82), grain: .hide), outline: 0.006)
            for zz in stride(from: CGFloat(0.035), to: wallTop, by: 0.035) {
                d.stroke([(c.0 + side * inner, c.1 + zz), (c.0 + side * (rim + 0.02), c.1 + zz)], stoneWarm.shadow, width: 0.004, alpha: 0.3, clip: end)
            }
            archOpening(&d, x: c.0 + side * (rim - 0.05), y: c.1, width: 0.045, height: 0.07, sill: nil)
        }
        // Columns along the back of the rim.
        for a in stride(from: CGFloat(0.12), through: .pi - 0.1, by: .pi / 9) {
            let p = at(rim + 0.005, a, z(0))
            d.add(d.rect(p.0 - 0.007, p.1, 0.014, 0.066), Material(marble, grain: .cloth), outline: 0.003)
        }
        // The stage, across the front of the orchestra.
        let sw: CGFloat = 0.28
        block(&d, x: 0, width: sw, depth: 0.07, height: 0.045, base: c.1 - 0.12, tone: wood, grain: .planks, outline: 0.005)
        let cloth = d.poly([(-sw / 2, c.1 - 0.08), (sw / 2, c.1 - 0.08), (sw / 2, c.1 - 0.11), (-sw / 2, c.1 - 0.11)])
        d.add(cloth, Material(team: 1, grain: .cloth), outline: 0.004)
        for t in stride(from: CGFloat(0), through: 1, by: 0.2) {
            d.add(d.ellipse(-sw / 2 + sw * t, c.1 - 0.11, 0.022, 0.012), Material(team: 0.85, grain: .cloth), outline: 0.003)
        }
    }

    /// A museum: a long hall of white stone with tall windows, a portico of six columns under
    /// a pediment, long banners in team paint between them, and a copper dome behind.
    static func museum(_ d: inout Draft) {
        let w: CGFloat = 0.6, h: CGFloat = 0.2
        d.shift = (0, 0.06)
        let front = block(&d, x: 0, width: w, depth: 0.28, height: h, tone: marble, grain: .cloth)
        for x in [-0.26, -0.2, 0.2, 0.26] as [CGFloat] {
            d.add(d.rect(x - 0.015, 0.04, 0.03, 0.1), Material(dark, shade: 0, light: 0), outline: 0.004)
            d.add(d.poly([(x - 0.022, 0.142), (x + 0.022, 0.142), (x, 0.158)]), Material(marble.scaled(1.02)), outline: 0.003)
        }
        d.stroke([(-w / 2, h - 0.02), (w / 2, h - 0.02)], marble.shadow, width: 0.008, alpha: 0.4, clip: front)
        d.add(d.rect(-w / 2 - 0.01, h - 0.008, w + 0.02, 0.016), Material(marble.scaled(1.03)), outline: 0.005)
        // The dome on the middle of the roof.
        let roof = (oblique.0 * 0.14, h + oblique.1 * 0.14)
        dome(&d, x: roof.0, y: roof.1 - 0.035, radius: 0.1, drum: 0.075, rise: 0.1, tone: verdigris, drumTone: marble.scaled(0.95))
        d.shift = (0, 0)
        // The portico: steps, the dark loggia, columns with banners between, the pediment.
        let pw: CGFloat = 0.32, ph: CGFloat = 0.2, base: CGFloat = 0.036
        for (i, y) in [0.0, 0.012, 0.024].enumerated() {
            let inset = CGFloat(i) * 0.012
            d.add(d.rect(-pw / 2 - 0.03 + inset, y, pw + 0.06 - 2 * inset, 0.013), Material(marble.scaled(0.95 - CGFloat(i) * 0.03)), outline: 0.004)
        }
        d.add(d.rect(-pw / 2 + 0.01, base, pw - 0.02, ph - 0.02), Material(dark.scaled(1.8), shade: 0, light: 0), outline: 0.004)
        archOpening(&d, x: 0, y: base, width: 0.05, height: 0.09, sill: nil)
        d.decal(archPath(d, x: 0, y: base, width: 0.05, height: 0.09), glow, alpha: 0.35)
        let cols = 6
        for i in 0..<cols {
            let x = -pw / 2 + 0.02 + CGFloat(i) * (pw - 0.04) / CGFloat(cols - 1)
            column(&d, x: x, base: base, height: ph - 0.03, radius: 0.012, tone: marble)
        }
        for x in [-pw / 2 + 0.02 + (pw - 0.04) * 0.1, pw / 2 - 0.02 - (pw - 0.04) * 0.1] {
            let banner = d.poly([(x - 0.016, base + ph - 0.04), (x + 0.016, base + ph - 0.04), (x + 0.016, base + 0.07), (x, base + 0.058),
                                 (x - 0.016, base + 0.07)])
            d.add(banner, Material(team: 1, grain: .cloth), outline: 0.004)
            d.teamDecal(d.rect(x - 0.016, base + ph - 0.055, 0.032, 0.01), shade: 0.55, alpha: 0.8, clip: banner)
        }
        let top = base + ph - 0.03
        d.add(d.rect(-pw / 2 - 0.012, top, pw + 0.024, 0.026), Material(marble), outline: 0.006)
        let pediment = d.poly([(-pw / 2 - 0.018, top + 0.024), (pw / 2 + 0.018, top + 0.024), (0, top + 0.1)])
        d.add(pediment, Material(marble.scaled(1.02)), outline: 0.007)
        d.decal(d.poly([(-pw / 2 + 0.03, top + 0.034), (pw / 2 - 0.03, top + 0.034), (0, top + 0.078)]), dark, alpha: 0.16, clip: pediment)
        d.add(d.ellipse(0, top + 0.05, 0.016, 0.014), Material(gilt, gloss: 0.7), outline: 0.003)
    }

    // MARK: Arena

    /// The arena quarter's tiltyard: a timber tilt barrier, a little covered stand with a
    /// striped awning in team paint, and pennants.
    static func tiltyard(_ d: inout Draft) {
        // The stand at the back: a raised floor on posts, benches, its awning.
        let sw: CGFloat = 0.22, sb = (oblique.0 * 0.1, oblique.1 * 0.1)
        for x in [-sw / 2 + 0.01, sw / 2 - 0.01] { d.add(d.rect(x - 0.007 + sb.0, 0.08 + sb.1, 0.014, 0.17), Material(timber), outline: 0.003) }
        block(&d, x: 0, width: sw, depth: 0.1, height: 0.06, base: 0.08, tone: wood, grain: .planks, outline: 0.005)
        d.add(d.rect(-sw / 2 + 0.02, 0.14 + sb.1 * 0.5, sw - 0.04, 0.02), Material(wood.scaled(0.8), grain: .planks), outline: 0.003)
        for x in [-sw / 2 + 0.01, sw / 2 - 0.01] { d.add(d.rect(x - 0.007, 0.14, 0.014, 0.1), Material(timber), outline: 0.003) }
        let awning = d.poly([(-sw / 2 - 0.02, 0.23), (sw / 2 + 0.02, 0.23), (sw / 2 + 0.02 + sb.0, 0.27 + sb.1), (-sw / 2 - 0.02 + sb.0, 0.27 + sb.1)])
        d.add(awning, Material(Tone(0.95, 0.91, 0.82), grain: .cloth), outline: 0.006)
        for i in stride(from: 0, to: 6, by: 2) {
            let t0 = CGFloat(i) / 6, t1 = CGFloat(i + 1) / 6, l = -sw / 2 - 0.02, span = sw + 0.04
            d.add(d.poly([(l + span * t0, 0.23), (l + span * t1, 0.23), (l + span * t1 + sb.0, 0.27 + sb.1), (l + span * t0 + sb.0, 0.27 + sb.1)]),
                  Material(team: 1, grain: .cloth), outline: 0)
        }
        for i in 0..<5 {
            d.add(d.ellipse(-sw / 2 - 0.012 + CGFloat(i) * (sw + 0.024) / 4, 0.229, 0.02, 0.012), Material(team: 0.85, grain: .cloth), outline: 0.003)
        }
        pennant(&d, at: (-sw / 2 - 0.01 + sb.0, 0.27 + sb.1), height: 0.06, length: 0.07)
        pennant(&d, at: (sw / 2 + 0.01 + sb.0, 0.27 + sb.1), height: 0.06, length: 0.07)
        // The tilt barrier across the front.
        for x in stride(from: CGFloat(-0.21), through: 0.23, by: 0.0625) {
            d.add(d.rect(x - 0.006, -0.01, 0.012, 0.06), Material(timber), outline: 0.003)
        }
        d.add(d.line([(-0.22, 0.04), (0.24, 0.04)], 0.012), Material(Tone(0.92, 0.88, 0.8)), outline: 0.004)
        d.add(d.line([(-0.22, 0.015), (0.24, 0.015)], 0.009), Material(wood), outline: 0.003)
    }

    /// An arena: an oval of stone in two storeys of arches, its tiers of seats showing over
    /// the far wall round a sanded floor, pennants in team paint along its rim.
    static func arena(_ d: inout Draft) {
        let k = depth
        let R: CGFloat = 0.36, floorR: CGFloat = 0.19, H: CGFloat = 0.19, podium: CGFloat = 0.03
        let c: P = (0, R * k)
        func at(_ r: CGFloat, _ a: CGFloat, _ z: CGFloat, ry: CGFloat = 1) -> P { (c.0 + r * cos(a), c.1 + r * sin(a) * k * ry + z) }
        let back = (0...28).map { CGFloat($0) / 28 * .pi }
        let front = (0...28).map { .pi + CGFloat($0) / 28 * .pi }
        let all = (0...48).map { CGFloat($0) / 48 * 2 * .pi }
        // The seats inside, far half: from the rim down to the podium.
        let bowl = d.poly(back.map { at(R - 0.02, $0, H) } + back.reversed().map { at(floorR, $0, podium) })
        d.add(bowl, Material(stoneWarm.scaled(0.95), shade: 0.4, grain: .cloth), outline: 0.005)
        // Tiers in alternating bands, each with a shadowed riser line.
        let tiers = 6
        for i in 0..<tiers {
            let t0 = CGFloat(i) / CGFloat(tiers), t1 = CGFloat(i + 1) / CGFloat(tiers)
            let r0 = floorR + (R - 0.02 - floorR) * t0, r1 = floorR + (R - 0.02 - floorR) * t1
            let z0 = podium + (H - podium) * t0, z1 = podium + (H - podium) * t1
            if i % 2 == 0 {
                d.decal(d.poly(back.map { at(r0, $0, z0) } + back.reversed().map { at(r1, $0, z1) }), dark, alpha: 0.1, clip: bowl)
            }
            d.stroke(back.map { at(r1, $0, z1) }, stoneWarm.shadow, width: 0.005, alpha: 0.55, clip: bowl)
        }
        for a in [CGFloat.pi * 0.25, .pi * 0.5, .pi * 0.75] {
            d.stroke([at(floorR, a, podium), at(R - 0.02, a, H)], stoneWarm.shadow, width: 0.006, alpha: 0.4, clip: bowl)
        }
        // The floor and its podium wall.
        let floor = d.poly(all.map { at(floorR, $0, podium) })
        d.add(floor, Material(sand, grain: .hide), outline: 0.005)
        d.decal(d.poly(back.map { at(floorR, $0, podium) } + back.reversed().map { at(floorR * 0.85, $0, podium, ry: 0.7) }), dark, alpha: 0.18, clip: floor)
        d.decal(d.ellipse(c.0 - 0.04, c.1 + podium, 0.05, 0.02), Tone(0.6, 0.45, 0.3), alpha: 0.2, clip: floor)
        // The rim's far edge, and the near half's seats (seen only at their top).
        d.add(d.poly(back.map { at(R, $0, H) } + back.reversed().map { at(R - 0.02, $0, H) }), Material(stone, grain: .hide), outline: 0.004)
        // The outer wall, near half: two storeys of arches, a cornice and an attic.
        let wall = d.poly(front.map { at(R, $0, 0) } + front.reversed().map { at(R, $0, H) })
        d.add(wall, Material(stoneWarm, grain: .hide))
        let bays = 9
        for i in 0..<bays {
            let a = .pi + (CGFloat(i) + 0.5) / CGFloat(bays) * .pi
            let p = at(R, a, 0)
            let wBay = 0.034 * max(sin(a - .pi), 0.35)
            for (y, hh) in [(0.012, 0.07), (0.092, 0.055)] as [(CGFloat, CGFloat)] {
                d.add(archPath(d, x: p.0, y: p.1 + y, width: wBay, height: hh), Material(dark, shade: 0, light: 0), outline: 0.003)
            }
        }
        for z in [0.088, 0.157] as [CGFloat] {
            d.stroke(front.map { at(R, $0, z) }, stoneWarm.lit, width: 0.008, alpha: 0.75, clip: wall)
        }
        d.decal(d.poly(front.map { at(R, $0, H - 0.024) } + front.reversed().map { at(R, $0, H) }), dark, alpha: 0.12, clip: wall)
        // Light from the west: the east end of the wall in shade.
        d.decal(d.poly([at(R * 0.2, .pi * 1.5, -0.05), (c.0 + R + 0.02, c.1 - 0.05), (c.0 + R + 0.02, c.1 + H + 0.05), at(R * 0.2, .pi * 1.5, H + 0.05)]),
                dark, alpha: 0.26, clip: wall)
        d.decal(d.poly([(c.0 - R - 0.02, c.1 - 0.05), at(R * 0.55, .pi * 1.5, -0.05), at(R * 0.55, .pi * 1.5, H + 0.05), (c.0 - R - 0.02, c.1 + H + 0.05)]),
                Tone(1, 0.97, 0.9), alpha: 0.12, clip: wall)
        d.stroke(front.map { at(R, $0, H) }, stone.scaled(1.05), width: 0.012, alpha: 0.9)
        // Pennants round the rim.
        for a in [CGFloat.pi * 0.2, .pi * 0.5, .pi * 0.8] { pennant(&d, at: at(R - 0.01, a, H), height: 0.07, length: 0.06) }
        for a in [CGFloat.pi * 1.18, .pi * 1.5, .pi * 1.82] { pennant(&d, at: at(R, a, H), height: 0.07, length: 0.06) }
    }

    // MARK: Aqueduct

    /// An aqueduct: a run of tall stone arches carrying a channel, glinting water in it, a
    /// fountain basin at its foot.
    static func aqueduct(_ d: inout Draft) {
        let x0: CGFloat = -0.42, x1: CGFloat = 0.42, h: CGFloat = 0.27, dp: CGFloat = 0.05, y0: CGFloat = 0.08
        let b = (oblique.0 * dp, oblique.1 * dp)
        // The east end's side and the channel's top.
        d.add(d.poly([(x1, y0), (x1 + b.0, y0 + b.1), (x1 + b.0, y0 + h + b.1), (x1, y0 + h)]), Material(stoneWarm.scaled(shaded), shade: 0.6, grain: .hide))
        d.add(d.poly([(x0, y0 + h), (x1, y0 + h), (x1 + b.0, y0 + h + b.1), (x0 + b.0, y0 + h + b.1)]), Material(stone.scaled(0.95)), outline: 0.005)
        d.add(d.poly([(x0 + 0.01, y0 + h + 0.004), (x1 - 0.004, y0 + h + 0.004), (x1 - 0.004 + b.0 * 0.6, y0 + h + b.1 * 0.6),
                      (x0 + 0.01 + b.0 * 0.6, y0 + h + b.1 * 0.6)]), Material(water, gloss: 0.8), outline: 0)
        // The face, with its arches cut through (sky shows through them: holes in the face).
        let openings = CGMutablePath()
        let arches = 5, bay = (x1 - x0) / CGFloat(arches)
        for i in 0..<arches {
            openings.addPath(archPath(d, x: x0 + bay * (CGFloat(i) + 0.5), y: y0, width: bay * 0.62, height: h * 0.72))
        }
        let solid = d.rect(x0, y0, x1 - x0, h).subtracting(openings)
        d.add(solid, Material(stoneWarm, grain: .hide), outline: 0.006)
        var z = y0 + 0.03
        while z < y0 + h {
            d.stroke([(x0, z), (x1, z)], stoneWarm.shadow, width: 0.004, alpha: 0.3, clip: solid)
            z += 0.035
        }
        d.stroke([(x0, y0 + h * 0.8), (x1, y0 + h * 0.8)], stoneWarm.lit, width: 0.009, alpha: 0.7, clip: solid)
        d.decal(d.rect(x1 - 0.12, y0 - 0.02, 0.14, h + 0.04), dark, alpha: 0.15, clip: solid)
        // The basin at its west foot.
        let bx: CGFloat = -0.2
        let basin = d.blob([(bx - 0.1, 0.0), (bx - 0.1, 0.045), (bx, 0.06), (bx + 0.1, 0.045), (bx + 0.1, 0.0), (bx, -0.022)])
        d.add(basin, Material(stone, grain: .hide))
        d.add(d.ellipse(bx, 0.045, 0.085, 0.016), Material(water, gloss: 0.8), outline: 0.004)
        d.decal(d.rect(bx + 0.03, -0.03, 0.08, 0.09), dark, alpha: 0.22, clip: basin)
        d.stroke([(bx - 0.005, 0.05), (bx - 0.01, 0.075), (bx + 0.006, 0.09)], foam, width: 0.006, alpha: 0.8)
    }

    // MARK: Star fort

    /// The star fort's trace for the quarter from `a0` to `a1` (radians from east, counter-
    /// clockwise), on the ground (tile sizes from the ring's middle, y north), and where its
    /// bastions' points are in it: eight bastions round the ring, two to a quarter, so the
    /// curtain runs straight across the quarters' ends (the gate's in the front one). Each
    /// bastion stands out from the curtain at `starCurtain` on short flanks to a point at
    /// `starPoint`. Edges are cut up so the height can dip toward a breach.
    static func starTrace(from a0: CGFloat, to a1: CGFloat) -> (trace: [P], points: [Int]) {
        let sg: CGFloat = a1 > a0 ? 1 : -1, span = abs(a1 - a0)
        let rc = SettlementPiece.starCurtain, rp = SettlementPiece.starPoint, rs = rc + 0.075
        let neck: CGFloat = 0.26, shoulder: CGFloat = 0.22
        var corners: [(r: CGFloat, a: CGFloat, n: Int)] = [(rc, a0, 0)]
        var points: [Int] = []
        for t in [0.25, 0.75] as [CGFloat] {
            let b = a0 + sg * span * t
            corners += [(rc, b - sg * neck, t == 0.25 ? 2 : 3), (rs, b - sg * shoulder, 1), (rp, b, 3), (rs, b + sg * shoulder, 3), (rc, b + sg * neck, 1)]
        }
        corners.append((rc, a1, 2))
        let pts = corners.map { c -> P in (c.r * cos(c.a), c.r * sin(c.a)) }
        var out: [P] = [pts[0]]
        for i in 1..<pts.count {
            let p = pts[i - 1], q = pts[i]
            for k in 1...max(corners[i].n, 1) {
                let u = CGFloat(k) / CGFloat(max(corners[i].n, 1))
                out.append((p.0 + (q.0 - p.0) * u, p.1 + (q.1 - p.1) * u))
            }
            if corners[i].r == rp { points.append(out.count - 1) }
        }
        return (out, points)
    }

    /// A quarter of a star fort's rampart, its foot the middle of the ring: low, brick-faced
    /// and sloped, its top a turfed walk behind an earthen parapet, a bastion standing out in
    /// the quarter's middle with a gun at its point. Back quarters show the inner face and the
    /// parapet beyond the walk; front quarters the outer faces over a wet ditch. Each face is
    /// lit by which way it looks (the sun in the west). `breach` (an angle) knocks a gap in it.
    static func starWall(_ d: inout Draft, from a0: CGFloat, to a1: CGFloat, back: Bool, breach: CGFloat? = nil) {
        let k = depth, H = SettlementPiece.starWallHeight, lip: CGFloat = 0.022, t: CGFloat = 0.07
        let (outer, points) = starTrace(from: a0, to: a1)
        func scaled(_ p: P, by dr: CGFloat) -> P {
            let r = max(hypot(p.0, p.1), 1e-4)
            return (p.0 * (r + dr) / r, p.1 * (r + dr) / r)
        }
        let inner = outer.map { scaled($0, by: -t) }
        func height(_ p: P) -> CGFloat {
            guard let breach else { return H }
            var da = abs(atan2(p.1, p.0) - breach)
            if da > .pi { da = 2 * .pi - da }
            return H * min(1, 0.22 + max(da - 0.05, 0) * 6)
        }
        func at(_ p: P, _ z: CGFloat) -> P { (p.0, p.1 * k + z) }
        /// Which way a face along `p`–`q` looks, outward from the ring's middle (`out`) or inward.
        func normal(_ p: P, _ q: P, outward: Bool) -> P {
            var n = (q.1 - p.1, -(q.0 - p.0))
            let l = max(hypot(n.0, n.1), 1e-6)
            n = (n.0 / l, n.1 / l)
            let mid = ((p.0 + q.0) / 2, (p.1 + q.1) / 2)
            if (n.0 * mid.0 + n.1 * mid.1 > 0) != outward { n = (-n.0, -n.1) }
            return n
        }
        func light(_ n: P) -> CGFloat { min(max(0.8 - 0.32 * n.0 - 0.08 * n.1, 0.55), 1.08) }
        let walk = d.poly(inner.map { at($0, height($0)) } + outer.reversed().map { at($0, height($0)) })
        if back {
            // The parapet beyond the walk (its inner face), the walk, then the inner face.
            let parapet = d.poly(outer.map { at($0, height($0)) } + outer.reversed().map { at($0, height($0) + lip) })
            d.add(parapet, Material(turf.scaled(0.85), grain: .hide), outline: 0.006)
            d.add(walk, Material(turf, shade: 0.4, grain: .hide), outline: 0.006)
            d.stroke(inner.map { at($0, height($0)) }, turf.lit, width: 0.008, alpha: 0.5)
            for i in 1..<inner.count {
                let p = inner[i - 1], q = inner[i], n = normal(p, q, outward: false)
                guard n.1 < 0.2 else { continue }
                let face = d.poly([at(p, 0), at(q, 0), at(q, height(q)), at(p, height(p))])
                d.add(face, Material(fortBrick.scaled(light(n) * 0.92), shade: 0.5, grain: .hide), outline: 0.004)
            }
            d.stroke(inner.map { at($0, H * 0.5) }, fortBrick.shadow, width: 0.004, alpha: 0.3)
        } else {
            // The wet ditch round the foot.
            let ditch = d.poly(outer.map { at(scaled($0, by: 0.05), 0) } + outer.reversed().map { at(scaled($0, by: 0.1), 0) })
            d.decal(ditch, Tone(0.26, 0.36, 0.34), alpha: 0.45)
            d.add(walk, Material(turf.scaled(0.95), shade: 0.4, grain: .hide), outline: 0.006)
            // The outer faces, sloped out to their foot, back to front.
            var faces: [(y: CGFloat, p: P, q: P, n: P)] = []
            for i in 1..<outer.count {
                let p = outer[i - 1], q = outer[i], n = normal(p, q, outward: true)
                faces.append(((p.1 + q.1) / 2, p, q, n))
            }
            for f in faces.sorted(by: { $0.y > $1.y }) {
                let fp = scaled(f.p, by: 0.05), fq = scaled(f.q, by: 0.05)
                let hp = height(f.p), hq = height(f.q)
                let face = d.poly([at(fp, 0), at(fq, 0), at(f.q, hq), at(f.p, hp)])
                let tone = fortBrick.scaled(light(f.n))
                d.add(face, Material(tone, shade: 0.5, grain: .hide), outline: 0.004)
                for z in [0.33, 0.66] as [CGFloat] {
                    d.stroke([at(scaled(f.p, by: 0.05 * (1 - z)), hp * z), at(scaled(f.q, by: 0.05 * (1 - z)), hq * z)], tone.shadow, width: 0.0035,
                             alpha: 0.4, clip: face)
                }
                // The parapet's outer face, turfed.
                let par = d.poly([at(f.p, hp), at(f.q, hq), at(f.q, hq + (hq > H * 0.9 ? lip : 0)), at(f.p, hp + (hp > H * 0.9 ? lip : 0))])
                d.add(par, Material(turf.scaled(light(f.n) * 0.95), grain: .hide), outline: 0.003)
            }
            // A stone cordon along the top of the faces, broken where they dip to a breach.
            var run: [P] = []
            for (i, p) in outer.enumerated() {
                let whole = height(p) > H * 0.9
                if whole { run.append(at(p, H - 0.004)) }
                if !whole || i == outer.count - 1 {
                    if run.count > 1 { d.stroke(run, stone.lit, width: 0.006, alpha: 0.6) }
                    run = []
                }
            }
        }
        // A gun at each bastion's point, run out through an embrasure on its wooden carriage.
        for point in points.map({ outer[$0] }) where height(point) > H * 0.9 {
            let base = at(scaled(point, by: -0.075), H + lip * 0.5), muzzle = at(scaled(point, by: 0.03), H + lip * 1.1)
            d.add(d.poly([(base.0 - 0.022, base.1 - 0.012), (base.0 + 0.022, base.1 - 0.012), (base.0 + 0.018, base.1 + 0.008),
                          (base.0 - 0.018, base.1 + 0.008)]), Material(wood.scaled(0.75), grain: .planks), outline: 0.004)
            for s in [-1.0, 1.0] as [CGFloat] {
                d.add(d.ellipse(base.0 + s * 0.02, base.1 - 0.01, 0.009, 0.011), Material(wood.scaled(0.55)), outline: 0.003)
            }
            d.add(d.line([(base.0, base.1 + 0.004), muzzle], 0.02, 0.014), Material(iron.scaled(0.85), gloss: 0.5), outline: 0.004)
            d.add(d.ellipse(muzzle.0, muzzle.1, 0.009, 0.008), Material(dark, shade: 0, light: 0), outline: 0.003)
        }
        if let breach {
            // Rubble spilling out of the gap.
            let c = at((cos(breach) * (SettlementPiece.starCurtain + 0.05), sin(breach) * (SettlementPiece.starCurtain + 0.05)), 0)
            let stones: [(CGFloat, CGFloat, CGFloat)] = [(-0.06, 0.0, 0.026), (-0.02, -0.018, 0.03), (0.03, -0.01, 0.026), (0.065, 0.008, 0.022),
                                                          (-0.035, 0.026, 0.024), (0.008, 0.022, 0.028), (0.04, 0.034, 0.02)]
            for (i, st) in stones.enumerated() {
                let x = c.0 + st.0, y = c.1 + st.1
                d.add(d.blob([(x - st.2, y), (x - st.2 * 0.6, y + st.2 * 0.8), (x + st.2 * 0.5, y + st.2 * 0.9), (x + st.2, y + st.2 * 0.1),
                               (x + st.2 * 0.3, y - st.2 * 0.5)]),
                      Material((i % 2 == 0 ? fortBrick : turf).scaled(0.8 + 0.06 * CGFloat(i % 3)), grain: .hide), outline: 0.005)
            }
            d.decal(d.ellipse(c.0, c.1 + 0.05, 0.1, 0.07), dark, alpha: 0.18)
        }
    }

    /// A star fort's gate in its front curtain: a brick-faced gateway with a rusticated stone
    /// arch under a pediment, its doors open, and the owner's flag over it.
    static func fortGate(_ d: inout Draft) {
        let w: CGFloat = 0.27, h: CGFloat = SettlementPiece.starWallHeight + 0.05
        let front = block(&d, x: 0, width: w, depth: 0.1, height: h, tone: fortBrick, grain: .hide, top: true, outline: 0.006)
        for z in [0.035, 0.07, 0.105] as [CGFloat] { d.stroke([(-w / 2, z), (w / 2, z)], fortBrick.shadow, width: 0.004, alpha: 0.4, clip: front) }
        // The stone surround and the opening.
        d.add(archPath(d, x: 0, y: 0, width: 0.11, height: 0.13), Material(stone, grain: .hide), outline: 0.005)
        for (i, a) in stride(from: CGFloat(0.15), to: .pi, by: .pi / 6).enumerated() {
            let p = (0.05 * cos(a), 0.075 + 0.05 * sin(a))
            d.stroke([(p.0 * 0.85, p.1 * 0.97), (p.0 * 1.12, 0.075 + (p.1 - 0.075) * 1.12)], stone.shadow, width: 0.004, alpha: i % 2 == 0 ? 0.5 : 0.3)
        }
        archOpening(&d, x: 0, y: 0, width: 0.074, height: 0.105, sill: nil)
        d.add(d.poly([(-0.037, 0), (-0.052, -0.01), (-0.052, 0.06), (-0.037, 0.068)]), Material(wood.scaled(0.75), grain: .planks), outline: 0.003)
        d.add(d.poly([(0.037, 0), (0.05, -0.008), (0.05, 0.06), (0.037, 0.068)]), Material(wood.scaled(0.65), grain: .planks), outline: 0.003)
        // The pediment and the flag.
        d.add(d.rect(-0.09, h - 0.006, 0.18, 0.016), Material(stone.scaled(1.04)), outline: 0.004)
        let ped = d.poly([(-0.085, h + 0.01), (0.085, h + 0.01), (0, h + 0.055)])
        d.add(ped, Material(stone, grain: .hide), outline: 0.005)
        d.decal(d.poly([(-0.055, h + 0.016), (0.055, h + 0.016), (0, h + 0.042)]), dark, alpha: 0.16, clip: ped)
        banner(&d, pole: (0.0, h + 0.05), height: 0.16, width: 0.11, drop: 0.07)
    }
}
