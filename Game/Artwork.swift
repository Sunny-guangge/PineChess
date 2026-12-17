import SwiftUI

extension Color {
    init(hex n: Int) {
        self.init(.sRGB, red: Double(n >> 16 & 255)/255,
                  green: Double(n >> 8 & 255)/255, blue: Double(n & 255)/255)
    }
    static let paper = Color(hex: 0xF7F5ED)
    static let ink = Color(hex: 0x1B302C)
    static let pine = Color(hex: 0x175948)
    static let mist = Color(hex: 0xE2ECE3)
    static let muted = Color(hex: 0x697771)
    static let line = Color(hex: 0xE5E5DC)
    static let card = Color(hex: 0xFFFFFC)
    static let amber = Color(hex: 0xF9BD57)
}

enum Palette: String, CaseIterable {
    case garden = "松林", ocean = "海湾", amber = "胡桃"
    var dark: Color { Color(hex: self == .garden ? 0x61907C : self == .ocean ? 0x64839B : 0xB17E5C) }
    var light: Color { Color(hex: self == .garden ? 0xF2EAD3 : self == .ocean ? 0xE7ECE8 : 0xF6E0BF) }
}

// Each piece is drawn in a 100-unit square, from a shared base up to its crown.
private extension Path {
    mutating func m(_ x: CGFloat, _ y: CGFloat) { move(to: CGPoint(x: x, y: y)) }
    mutating func l(_ x: CGFloat, _ y: CGFloat) { addLine(to: CGPoint(x: x, y: y)) }
    mutating func q(_ a: CGFloat, _ b: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: a, y: b))
    }
    mutating func c(_ a: CGFloat, _ b: CGFloat, _ d: CGFloat, _ e: CGFloat, _ x: CGFloat, _ y: CGFloat) {
        addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: a, y: b), control2: CGPoint(x: d, y: e))
    }
    mutating func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        addEllipse(in: CGRect(x: x-r, y: y-r, width: 2*r, height: 2*r))
    }
}

struct Piece: View {
    let code: Character
    init(_ code: Character) { self.code = code }

    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width/100, y: size.height/100)
            let black = code.isLowercase
            let kind = code.lowercased()
            let edge = Color(hex: 0x142323)
            let line = black ? Color(hex: 0xE6E6D6) : edge
            let shade = black ? [Color(hex: 0x394948), Color(hex: 0x182525)] :
                                [Color.white, Color(hex: 0xFFF6DC)]
            let fill = GraphicsContext.Shading.linearGradient(Gradient(colors: shade),
                startPoint: .init(x: 29, y: 14), endPoint: .init(x: 65, y: 86))
            func stroke(_ p: Path, _ width: CGFloat = 3.4, _ color: Color? = nil) {
                ctx.stroke(p, with: .color(color ?? line),
                           style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            func shape(_ p: Path) { ctx.fill(p, with: fill); stroke(p, 4.1, edge) }
            let pawn = kind == "p"
            var p = Path(), detail = Path()
            switch kind {
            case "p":
                p.m(26, 78); p.q(28, 70, 34, 66); p.q(41, 57, 40, 48)
                p.c(24, 36, 34, 18, 50, 18); p.c(66, 18, 76, 36, 60, 48)
                p.q(59, 57, 66, 66); p.q(72, 70, 74, 78); p.closeSubpath()
                shape(p)
                detail.m(37, 50); detail.q(50, 53, 63, 50)
            case "r":
                p.m(22, 78); p.l(27, 68); p.l(33, 63); p.l(33, 42); p.l(22, 34)
                p.l(22, 15); p.l(34, 15); p.l(34, 25); p.l(44, 25); p.l(44, 15)
                p.l(56, 15); p.l(56, 25); p.l(66, 25); p.l(66, 15); p.l(78, 15)
                p.l(78, 34); p.l(67, 42); p.l(67, 63); p.l(73, 68); p.l(78, 78)
                p.closeSubpath(); shape(p)
                detail.m(33, 42); detail.l(67, 42); detail.m(32, 64); detail.l(68, 64)
            case "n":
                p.m(22, 77); p.c(24, 62, 48, 58, 47, 41)
                p.q(42, 48, 33, 49); p.l(24, 58); p.q(16, 59, 13, 49)
                p.l(24, 30); p.l(31, 24); p.l(30, 12); p.q(40, 12, 45, 19)
                p.l(53, 10); p.l(56, 20); p.c(81, 26, 81, 59, 78, 77)
                p.closeSubpath(); shape(p)
                detail.m(55, 29); detail.q(69, 37, 68, 62)
                detail.m(32, 35); detail.l(36, 33)
                detail.m(22, 49); detail.l(22.5, 48)
            case "b":
                p.m(19, 78); p.q(23, 69, 37, 65); p.l(39, 57)
                p.c(16, 40, 40, 26, 50, 15); p.c(60, 26, 84, 40, 61, 57)
                p.l(63, 65); p.q(77, 69, 81, 78); p.closeSubpath(); shape(p)
                var tip = Path(); tip.dot(50, 13, 5.3); shape(tip)
                detail.m(59, 25); detail.l(47, 40)
                detail.m(34, 55); detail.q(50, 58, 66, 55)
                detail.m(34, 65); detail.q(50, 62, 66, 65)
            case "q":
                p.m(20, 78); p.q(32, 65, 27, 54)
                p.l(15, 28); p.l(36, 43); p.l(32, 19); p.l(46, 39)
                p.l(50, 13); p.l(54, 39); p.l(68, 19); p.l(64, 43)
                p.l(85, 28); p.l(73, 54); p.q(68, 65, 80, 78)
                p.closeSubpath(); shape(p)
                for (x,y) in [(15,27),(32,18),(50,12),(68,18),(85,27)] {
                    var tip = Path(); tip.dot(CGFloat(x), CGFloat(y), 4.6); shape(tip)
                }
                detail.m(28, 55); detail.q(50, 49, 72, 55)
                detail.m(29, 65); detail.q(50, 59, 71, 65)
            default:
                var cross = Path()
                cross.m(50, 7); cross.l(50, 31); cross.m(41, 15); cross.l(59, 15)
                stroke(cross, 6, edge)
                p.m(20, 78); p.q(32, 65, 24, 55)
                p.c(4, 31, 31, 19, 43, 33); p.q(50, 18, 57, 33)
                p.c(69, 19, 96, 31, 76, 55); p.q(68, 65, 80, 78); p.closeSubpath()
                shape(p)
                detail.m(25, 55); detail.q(50, 47, 75, 55)
                detail.m(28, 65); detail.q(50, 58, 72, 65)
                detail.m(43, 33); detail.l(50, 51); detail.l(57, 33)
            }
            stroke(detail)
            let inset: CGFloat = pawn ? 21 : 15
            var base = Path()
            base.m(inset, 86); base.q(inset, 74, inset+9, 74)
            base.l(91-inset, 74); base.q(100-inset, 74, 100-inset, 86)
            base.q(100-inset, 89, 96-inset, 89); base.l(inset+4, 89)
            base.q(inset, 89, inset, 86); base.closeSubpath(); shape(base)
            if black {
                var band = Path(); band.m(inset+10, 75); band.l(90-inset, 75)
                stroke(band, 3)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

struct Avatar: View {
    var robot: Bool
    var side: Side
    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width/80, y: size.height/80)
            let dark = Color(hex: 0x1C3533)
            let green = Color(hex: 0x70C5A3)
            func draw(_ p: Path, _ color: Color, _ outline: Bool = true) {
                ctx.fill(p, with: .color(color))
                if outline {
                    ctx.stroke(p, with: .color(dark), style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
                }
            }
            func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> Path {
                Path(roundedRect: CGRect(x:x, y:y, width:w, height:h), cornerRadius:r)
            }
            func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color) {
                var p = Path(); p.dot(x, y, r); draw(p, color, false)
            }
            if robot {
                draw(box(21, 60, 38, 30, 15), .card)
                draw(box(9, 35, 62, 18, 6), green)
                draw(box(39, 13, 2, 10, 1), dark)
                dot(40, 12, 5, dark); dot(40, 12, 2.6, .amber)
                draw(box(15, 22, 50, 40, 14), .card)
                draw(box(21, 31, 38, 22, 10), dark, false)
                for x in [CGFloat(32), 48] { draw(box(x-2.5, 38, 5, 8, 2.5), green, false) }
                draw(box(33, 67, 14, 4, 2), green, false)
            } else {
                let skin = Color(hex: 0xFFD2A1)
                draw(box(12, 60, 56, 40, 23), side == .white ? .pine : .amber)
                draw(box(32, 50, 16, 17, 8), skin)
                draw(box(13, 34, 54, 14, 7), skin)
                draw(box(19, 17, 42, 43, 19), skin)
                var hair = Path()
                hair.m(19, 37); hair.q(7, 16, 31, 14); hair.q(45, 2, 55, 15)
                hair.q(70, 18, 61, 38); hair.q(54, 34, 52, 25)
                hair.q(42, 35, 31, 32); hair.l(35, 25); hair.q(28, 35, 19, 37)
                draw(hair, side == .white ? dark : Color(hex: 0x9C513B))
                dot(31, 41, 2.4, dark); dot(49, 41, 2.4, dark)
                dot(26, 46, 3, Color(hex: 0xF7A27D)); dot(54, 46, 3, Color(hex: 0xF7A27D))
                var smile = Path(); smile.m(36, 48); smile.q(40, 52, 44, 48)
                ctx.stroke(smile, with: .color(dark), style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .background(robot ? Color(hex: 0xC5E6D7) : side == .white ? Color(hex: 0xFFE3A9) : Color(hex: 0xCBDFF7))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityHidden(true)
    }
}

struct Emblem: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width/100, y: size.height/100)
            var p = Path()
            p.m(20, 77); p.c(24, 64, 52, 55, 48, 38); p.q(42, 48, 32, 48)
            p.l(23, 57); p.q(14, 57, 11, 47); p.l(23, 26); p.l(31, 20)
            p.l(29, 7); p.q(41, 8, 46, 15); p.l(54, 5); p.l(56, 16)
            p.c(83, 26, 82, 56, 80, 77); p.closeSubpath()
            p.addRoundedRect(in: CGRect(x: 13, y: 82, width: 73, height: 11), cornerSize: CGSize(width: 5, height: 5))
            p.dot(34, 31, 3.6)
            p.m(55, 24); p.q(75, 31, 70, 67); p.q(67, 39, 55, 24)
            ctx.fill(p, with: .foreground, style: FillStyle(eoFill: true))
            var star = Path()
            star.m(83, 2); star.q(85, 13, 95, 15); star.q(85, 17, 83, 28)
            star.q(81, 17, 71, 15); star.q(81, 13, 83, 2)
            ctx.fill(star, with: .color(.amber))
        }.aspectRatio(1, contentMode: .fit)
    }
}
