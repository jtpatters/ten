import CoreGraphics
import Foundation

// The granary and the well in each era (ART.md §11 "Eras"): the Ancient beehive store on
// staddle stones (`granary`) and a shaduf, a Classical horreum and a marble wellhead, a
// Medieval tithe barn and the roofed well (`well`), a Renaissance corn house and a fountain;
// and a Fort's powder magazine (`MapRenderer+Forts.swift`).

extension SettlementSprite {
    /// A grain sack slumped on the ground at `x`.
    static func sack(_ d: inout Draft, x: CGFloat, size s: CGFloat = 1) {
        let body = d.blob([(x - 0.018 * s, 0), (x - 0.02 * s, 0.022 * s), (x - 0.01 * s, 0.036 * s), (x + 0.012 * s, 0.034 * s),
                           (x + 0.02 * s, 0.02 * s), (x + 0.017 * s, 0)])
        d.add(body, Material(straw.scaled(0.92), grain: .cloth), outline: 0.004)
        d.stroke([(x - 0.008 * s, 0.031 * s), (x + 0.008 * s, 0.03 * s)], straw.shadow, width: 0.004, alpha: 0.6)
    }

    /// The Classical granary, a horreum: a long store of warm stone under a low tiled roof,
    /// buttressed against the weight of the grain, its floor raised over vents, high slit
    /// windows, an arched door up two steps and amphorae beside it.
    static func horreum(_ d: inout Draft) {
        let w: CGFloat = 0.32, h: CGFloat = 0.13, x0 = -w / 2
        box(&d, width: w, depth: 0.2, height: h, roof: 0.06, wall: stoneWarm, roofTone: tiles, ridgeAlong: false, coursed: true)
        for x in [-0.115, -0.05, 0.05, 0.115] as [CGFloat] {
            d.add(d.rect(x - 0.012, 0.008, 0.024, 0.01), Material(dark, shade: 0, light: 0), outline: 0.003)
            d.add(d.rect(x - 0.006, 0.082, 0.012, 0.03), Material(dark, shade: 0, light: 0), outline: 0.003)
        }
        for x in [x0 + 0.006, -0.083, 0.083, -x0 - 0.006] {
            d.add(d.poly([(x - 0.014, 0), (x + 0.014, 0), (x + 0.012, h - 0.03), (x, h - 0.012), (x - 0.012, h - 0.03)]),
                  Material(stoneWarm.scaled(1.06), grain: .hide), outline: 0.004)
        }
        for (i, y) in [0.0, 0.012].enumerated() {
            let ins = CGFloat(i) * 0.008
            d.add(d.rect(-0.042 + ins, y, 0.084 - 2 * ins, 0.012), Material(stone.scaled(1.02 - CGFloat(i) * 0.04)), outline: 0.003)
        }
        archOpening(&d, x: 0, y: 0.024, width: 0.044, height: 0.07)
        for (x, s) in [(0.033, 1.0), (0.05, 0.85)] as [(CGFloat, CGFloat)] {
            let jar = d.blob([(x - 0.004 * s, 0), (x - 0.012 * s, 0.022 * s), (x - 0.008 * s, 0.04 * s), (x - 0.004 * s, 0.05 * s),
                              (x + 0.004 * s, 0.05 * s), (x + 0.008 * s, 0.04 * s), (x + 0.012 * s, 0.022 * s), (x + 0.004 * s, 0)])
            d.add(jar, Material(tiles.scaled(0.95), gloss: 0.2), outline: 0.004)
        }
    }

    /// The Medieval granary, a tithe barn: plank walls under a deep thatch, a wagon door
    /// standing open in its middle, sacks at the threshold.
    static func barn(_ d: inout Draft) {
        let h: CGFloat = 0.1
        box(&d, width: 0.32, depth: 0.2, height: h, roof: 0.15, wall: wood.scaled(0.95), roofTone: thatch, ridgeAlong: false, thatched: true,
            planked: true)
        // The wagon porch: a gabled bay with tall doors folded back.
        let bay = d.poly([(-0.05, 0), (0.05, 0), (0.05, h + 0.02), (0, h + 0.07), (-0.05, h + 0.02)])
        d.add(bay, Material(wood.scaled(1.04), grain: .planks), outline: 0.006)
        let porchRoof = d.poly([(-0.068, h + 0.012), (0, h + 0.085), (0.068, h + 0.012), (0.06, h + 0.004), (0, h + 0.068), (-0.06, h + 0.004)])
        d.add(porchRoof, Material(thatch.scaled(0.95), grain: .hide), outline: 0.005)
        d.add(d.rect(-0.034, 0, 0.068, 0.095), Material(dark, shade: 0, light: 0), outline: 0.004)
        d.add(d.poly([(-0.034, 0), (-0.058, -0.012), (-0.058, 0.088), (-0.034, 0.095)]), Material(wood.scaled(0.72), grain: .planks), outline: 0.004)
        d.add(d.poly([(0.034, 0), (0.054, -0.01), (0.054, 0.088), (0.034, 0.095)]), Material(wood.scaled(0.62), grain: .planks), outline: 0.004)
        for x in [-0.1, 0.1] as [CGFloat] { d.add(d.rect(x - 0.004, 0.05, 0.008, 0.03), Material(dark, shade: 0, light: 0), outline: 0.002) }
        sack(&d, x: 0.078)
        sack(&d, x: 0.1, size: 0.85)
    }

    /// The Renaissance granary, a corn house: a broad plastered store with stone quoins, rows of
    /// small shuttered vents, an arched cart door, and a steep hipped roof of red tiles with vent
    /// dormers and a hoist loft in its middle, a sack going up on the rope.
    static func storehouse(_ d: inout Draft) {
        let w: CGFloat = 0.34, h: CGFloat = 0.19, dp: CGFloat = 0.22, x0 = -w / 2, x1 = w / 2, rise: CGFloat = 0.17
        let front = block(&d, x: 0, width: w, depth: dp, height: h, tone: plaster, top: false)
        quoins(&d, x: x0 + 0.01, height: h, clip: front)
        quoins(&d, x: x1 - 0.01, height: h, clip: front)
        d.stroke([(x0, 0.1), (x1, 0.1)], stone.lit, width: 0.008, alpha: 0.85, clip: front)
        // The vents, two rows of them, shuttered; the cart door in the middle.
        for (row, y) in [0.06, 0.14].enumerated() {
            for i in 0..<6 {
                let x = x0 + 0.045 + CGFloat(i) * (w - 0.09) / 5
                if row == 0, abs(x) < 0.05 { continue }
                d.add(d.rect(x - 0.011, y - 0.012, 0.022, 0.024), Material(dark, shade: 0, light: 0), outline: 0.003)
                d.add(d.rect(x - 0.011, y - 0.012, 0.022, 0.012), Material(Tone(0.36, 0.44, 0.34), grain: .planks), outline: 0.002)
            }
        }
        d.add(archPath(d, x: 0, y: 0, width: 0.085, height: 0.095), Material(stone, grain: .hide), outline: 0.005)
        d.add(archPath(d, x: 0, y: 0, width: 0.064, height: 0.082), Material(wood.scaled(0.6), grain: .planks), outline: 0.004)
        d.stroke([(0, 0), (0, 0.05)], dark, width: 0.003, alpha: 0.5)
        hipRoof(&d, x0: x0, x1: x1, h: h, rise: rise, depth: dp, tone: tiles)
        // Vent dormers in a row along the slope.
        for x in [-0.105, -0.055, 0.055, 0.105] as [CGFloat] {
            let y = h + 0.045
            d.add(d.rect(x - 0.012, y, 0.024, 0.016), Material(dark, shade: 0, light: 0), outline: 0.003)
            d.add(d.poly([(x - 0.019, y + 0.014), (x + 0.019, y + 0.014), (x, y + 0.03)]), Material(tiles.scaled(0.9), grain: .planks), outline: 0.003)
        }
        // The hoist loft: a gabled bay rising from the eaves, its doors open under the beam.
        let lx0: CGFloat = -0.04, lx1: CGFloat = 0.04, ly = h - 0.012, lh: CGFloat = 0.085
        let loft = d.poly([(lx0, ly), (lx1, ly), (lx1, ly + lh), (0, ly + lh + 0.04), (lx0, ly + lh)])
        d.add(loft, Material(plaster.scaled(1.02), grain: .hide), outline: 0.006)
        d.add(d.poly([(lx0 - 0.012, ly + lh - 0.004), (0, ly + lh + 0.052), (lx1 + 0.012, ly + lh - 0.004), (lx1 + 0.004, ly + lh - 0.012),
                      (0, ly + lh + 0.036), (lx0 - 0.004, ly + lh - 0.012)]), Material(tiles, grain: .planks), outline: 0.004)
        d.add(d.rect(-0.022, ly + 0.012, 0.044, 0.058), Material(dark, shade: 0, light: 0), outline: 0.004)
        d.add(d.poly([(-0.022, ly + 0.012), (-0.036, ly + 0.006), (-0.036, ly + 0.066), (-0.022, ly + 0.07)]), Material(wood.scaled(0.7), grain: .planks),
              outline: 0.003)
        let beam = (CGFloat(0.006), ly + lh + 0.006)
        d.add(d.line([(beam.0 - 0.01, beam.1), (beam.0 + 0.014, beam.1 - 0.012)], 0.015, 0.012), Material(timber), outline: 0.004)
        d.stroke([(beam.0 + 0.014, beam.1 - 0.014), (beam.0 + 0.014, 0.14)], Tone(0.5, 0.42, 0.3), width: 0.004)
        d.shift = (beam.0 + 0.014, 0.105)
        sack(&d, x: 0, size: 0.9)
        d.shift = (0, 0)
        sack(&d, x: 0.065)
        sack(&d, x: 0.087, size: 0.85)
    }

    /// A Fort's powder magazine: a low brick store with thick walls and buttresses under a
    /// stone roof, an iron-bound door, a powder keg and a stack of shot beside it.
    static func magazine(_ d: inout Draft) {
        let w: CGFloat = 0.26, h: CGFloat = 0.1, dp: CGFloat = 0.18, x0 = -w / 2, x1 = w / 2
        let front = block(&d, x: 0, width: w, depth: dp, height: h, tone: fortBrick, top: false)
        for y in stride(from: CGFloat(0.025), to: h, by: 0.025) {
            d.stroke([(x0, y), (x1, y)], fortBrick.shadow, width: 0.003, alpha: 0.35, clip: front)
        }
        hipRoof(&d, x0: x0, x1: x1, h: h, rise: 0.075, depth: dp, tone: stone.scaled(0.82))
        for x in [x0 + 0.004, x1 - 0.004] {
            d.add(d.poly([(x - 0.018, 0), (x + 0.018, 0), (x + 0.012, h * 0.75), (x - 0.012, h * 0.75)]), Material(fortBrick.scaled(1.06), grain: .hide),
                  outline: 0.004)
        }
        d.add(archPath(d, x: 0, y: 0, width: 0.07, height: 0.085), Material(stone, grain: .hide), outline: 0.004)
        d.add(archPath(d, x: 0, y: 0, width: 0.046, height: 0.07), Material(wood.scaled(0.55), grain: .planks), outline: 0.004)
        for y in [0.018, 0.045] as [CGFloat] { d.stroke([(-0.023, y), (0.023, y)], iron, width: 0.005, alpha: 0.9) }
        // A keg to the west, shot piled to the east.
        let kx = x0 - 0.035
        let keg = d.blob([(kx - 0.02, 0), (kx - 0.025, 0.025), (kx - 0.02, 0.05), (kx + 0.02, 0.05), (kx + 0.025, 0.025), (kx + 0.02, 0)])
        d.add(keg, Material(wood, grain: .planks), outline: 0.004)
        for y in [0.012, 0.038] as [CGFloat] { d.stroke([(kx - 0.023, y), (kx + 0.023, y)], iron, width: 0.004, alpha: 0.8, clip: keg) }
        let r: CGFloat = 0.011
        for (row, n) in [3, 2, 1].enumerated() {
            for i in 0..<n {
                let x = x1 + 0.03 + (CGFloat(i) - CGFloat(n - 1) / 2) * 2 * r, y = r + CGFloat(row) * r * 1.6
                d.add(d.ellipse(x, y, r, r), Material(iron.scaled(0.8), gloss: 0.5), outline: 0.003)
            }
        }
    }

    // MARK: Wells

    /// A leafy tree standing behind a well, to the east.
    static func wellTree(_ d: inout Draft, tone: Tone = leaf) {
        d.add(d.line([(0.1, 0.02), (0.11, 0.12)], 0.016, 0.01), Material(timber, grain: .wood), outline: 0.004)
        let crown = d.blob([(0.04, 0.12), (0.06, 0.2), (0.11, 0.23), (0.17, 0.2), (0.18, 0.13), (0.12, 0.09)])
        d.add(crown, Material(tone, grain: .hide))
        d.decal(d.blob([(0.12, 0.1), (0.17, 0.14), (0.16, 0.19), (0.13, 0.13)]), Tone(0.15, 0.25, 0.12), alpha: 0.35, clip: crown)
    }

    /// The Ancient well, a shaduf: a low ring of rough stones round the shaft, a forked post
    /// and the sweep pole across it, a stone weight at its short end and a skin bucket on a rope
    /// from its long end, a water jar on the ground.
    static func shaduf(_ d: inout Draft) {
        let r: CGFloat = 0.06
        for (i, a) in stride(from: CGFloat(0.15), to: .pi * 2, by: .pi / 4).enumerated() where sin(a) > -0.2 {
            let x = r * cos(a), y = 0.012 + r * 0.32 * sin(a)
            d.add(d.ellipse(x, y + 0.008, 0.017, 0.012), Material(stone.scaled(0.9 + 0.05 * CGFloat(i % 3)), grain: .hide), outline: 0.004)
        }
        d.add(d.ellipse(0, 0.022, r * 0.72, 0.014), Material(dark, shade: 0, light: 0), outline: 0.003)
        for (i, a) in stride(from: CGFloat(0.15), to: .pi * 2, by: .pi / 4).enumerated() where sin(a) <= -0.2 {
            let x = r * cos(a), y = 0.012 + r * 0.32 * sin(a)
            d.add(d.ellipse(x, y + 0.008, 0.018, 0.013), Material(stone.scaled(0.92 + 0.05 * CGFloat(i % 3)), grain: .hide), outline: 0.004)
        }
        // The post to the west, forked at its head, and the sweep pole.
        let px: CGFloat = -0.1, top: CGFloat = 0.15
        d.add(d.line([(px, 0), (px + 0.004, top)], 0.016, 0.012), Material(timber, grain: .wood), outline: 0.004)
        for s in [-1.0, 1.0] as [CGFloat] { d.add(d.line([(px + 0.004, top - 0.01), (px + 0.004 + s * 0.012, top + 0.02)], 0.008), Material(timber), outline: 0.003) }
        let tip = (CGFloat(0.02), CGFloat(0.21)), tail = (CGFloat(-0.17), CGFloat(0.1))
        d.add(d.line([tail, tip], 0.011, 0.007), Material(wood, grain: .wood), outline: 0.004)
        d.add(d.blob([(tail.0 - 0.025, tail.1 - 0.02), (tail.0 - 0.028, tail.1 + 0.012), (tail.0, tail.1 + 0.02), (tail.0 + 0.022, tail.1 + 0.006),
                      (tail.0 + 0.016, tail.1 - 0.024)]), Material(stone.scaled(0.85), grain: .hide), outline: 0.005)
        d.stroke([tip, (tip.0, 0.07)], Tone(0.5, 0.42, 0.3), width: 0.004)
        d.add(d.blob([(tip.0 - 0.014, 0.07), (tip.0 - 0.012, 0.045), (tip.0, 0.04), (tip.0 + 0.012, 0.045), (tip.0 + 0.014, 0.07)]),
              Material(wood.scaled(0.8), grain: .hide), outline: 0.004)
        // A water jar beside it.
        let jx: CGFloat = 0.09
        d.add(d.blob([(jx - 0.008, 0), (jx - 0.022, 0.022), (jx - 0.012, 0.045), (jx - 0.008, 0.055), (jx + 0.008, 0.055), (jx + 0.012, 0.045),
                      (jx + 0.022, 0.022), (jx + 0.008, 0)]), Material(adobe.scaled(0.95), gloss: 0.15), outline: 0.004)
    }

    /// The Classical well: a round marble wellhead (a puteal) carved with a garland, an iron
    /// arch over it with a pulley and a bronze bucket, a cypress behind.
    static func puteal(_ d: inout Draft) {
        let crown = d.blob([(0.09, 0.02), (0.08, 0.12), (0.09, 0.22), (0.105, 0.27), (0.12, 0.22), (0.13, 0.12), (0.12, 0.02)])
        d.add(crown, Material(cypress, grain: .hide))
        d.decal(d.rect(0.11, 0.0, 0.03, 0.3), dark, alpha: 0.25, clip: crown)
        let r: CGFloat = 0.06, h: CGFloat = 0.06
        for (y, w, t) in [(0.0, 1.12, 0.95), (0.008, 1.0, 1.0)] as [(CGFloat, CGFloat, CGFloat)] {
            let rr = r * w
            d.add(d.blob([(-rr, y), (-rr, y + (y == 0 ? 0.01 : h)), (0, y + (y == 0 ? 0.01 : h) + 0.014), (rr, y + (y == 0 ? 0.01 : h)), (rr, y),
                          (0, y - 0.016)]), Material(marble.scaled(t), grain: .cloth), outline: 0.005)
        }
        d.decal(d.rect(r * 0.3, -0.01, r, h + 0.03), dark, alpha: 0.18)
        // The garland band.
        var garland: [P] = []
        for i in 0...12 {
            let u = CGFloat(i) / 12, x = -r + 2 * r * u
            garland.append((x, 0.044 - 0.012 * abs(sin(u * .pi * 3)) - 0.008 * sin(u * .pi)))
        }
        d.stroke(garland, Tone(0.46, 0.56, 0.32), width: 0.007, alpha: 0.9)
        d.add(d.ellipse(0, h + 0.008, r * 0.98, 0.016), Material(marble.scaled(1.04)), outline: 0.004)
        d.add(d.ellipse(0, h + 0.008, r * 0.72, 0.011), Material(dark, shade: 0, light: 0), outline: 0.003)
        // The iron arch and its pulley.
        var arch: [P] = []
        for i in 0...12 {
            let a = CGFloat(i) / 12 * .pi
            arch.append((-r * 0.85 * cos(a), h + 0.008 + 0.09 * sin(a)))
        }
        d.stroke(arch, iron, width: 0.008)
        d.add(d.ellipse(0, h + 0.088, 0.012, 0.012), Material(iron.scaled(1.2), gloss: 0.5), outline: 0.003)
        d.stroke([(0.008, h + 0.085), (0.008, h + 0.04)], Tone(0.5, 0.42, 0.3), width: 0.004)
        d.add(d.blob([(-0.006, h + 0.04), (-0.004, h + 0.022), (0.02, h + 0.022), (0.022, h + 0.04)]),
              Material(Tone(0.66, 0.48, 0.26), gloss: 0.6), outline: 0.003)
    }

    /// The Renaissance well, a town fountain: an octagonal stone basin brimming with water, a
    /// column rising from it to a smaller bowl that spills back into it, a gilt finial on top.
    static func fountain(_ d: inout Draft) {
        wellTree(&d)
        let r: CGFloat = 0.1, h: CGFloat = 0.04
        let rim = d.poly([(-r, 0.0), (-r, h), (-r * 0.7, h + 0.016), (r * 0.7, h + 0.016), (r, h), (r, 0.0), (r * 0.7, -0.016), (-r * 0.7, -0.016)])
        d.add(rim, Material(stone, grain: .hide), outline: 0.006)
        for x in [-r * 0.7, r * 0.7] { d.stroke([(x, -0.016), (x, h - 0.008)], stone.shadow, width: 0.004, alpha: 0.5, clip: rim) }
        d.decal(d.rect(r * 0.7, -0.02, r * 0.4, h + 0.04), dark, alpha: 0.2, clip: rim)
        d.add(d.ellipse(0, h + 0.004, r * 0.86, 0.017), Material(water, gloss: 0.8), outline: 0.003)
        // The column and the upper bowl.
        d.add(d.rect(-0.011, h, 0.022, 0.07), Material(stone.scaled(1.04), grain: .cloth), outline: 0.004)
        let by = h + 0.07
        d.add(d.blob([(-0.045, by), (-0.02, by - 0.018), (0.02, by - 0.018), (0.045, by), (0, by + 0.008)]), Material(stone.scaled(1.02)),
              outline: 0.004)
        d.add(d.ellipse(0, by, 0.045, 0.009), Material(water.scaled(1.1), gloss: 0.8), outline: 0.003)
        for s in [-1.0, 1.0] as [CGFloat] {
            d.stroke([(s * 0.044, by), (s * 0.056, by - 0.03), (s * 0.06, h + 0.006)], foam, width: 0.005, alpha: 0.85)
        }
        d.add(d.rect(-0.006, by, 0.012, 0.03), Material(stone), outline: 0.003)
        d.add(d.ellipse(0, by + 0.036, 0.01, 0.01), Material(Tone(0.9, 0.74, 0.36), gloss: 0.7), outline: 0.003)
        d.stroke([(0, by + 0.046), (-0.004, by + 0.064)], foam, width: 0.004, alpha: 0.7)
    }
}
