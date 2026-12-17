import SwiftUI

struct GameBoard: View {
    let position: Position
    let flipped: Bool
    var game: Match? = nil

    var body: some View {
        if position.variant == .chess {
            Board(position: position, flipped: flipped, game: game)
        } else {
            IntersectionBoard(position: position, flipped: flipped, game: game)
        }
    }
}

struct Disc: View {
    let piece: Character
    var body: some View {
        Canvas { ctx, size in
            let red = piece.isUppercase
            let ink = Color(hex: red ? 0xAD3020 : 0x30221A)
            ctx.scaleBy(x: size.width/100, y: size.height/100)
            func circle(_ inset: CGFloat, _ y: CGFloat = 0) -> Path {
                Path(ellipseIn: CGRect(x: inset, y: inset+y, width: 100-2*inset, height: 100-2*inset))
            }
            if piece.lowercased() == "o" {
                let shades = red ? [0xFFFFFF,0xFCFBF4,0xDFDFD9,0xACB0B1] : [0x555962,0x282D34,0x11141B,0x080A10]
                ctx.fill(circle(1), with: .radialGradient(Gradient(colors: shades.map { Color(hex: $0) }),
                    center: CGPoint(x: 34, y: 25), startRadius: 1, endRadius: 81))
                ctx.stroke(circle(1), with: .color(.black.opacity(0.24)), lineWidth: 1.4)
                return
            }
            ctx.fill(circle(3, 3), with: .color(Color(hex: 0x83441F)))
            ctx.fill(circle(3,-2), with: .linearGradient(Gradient(colors: [Color(hex: 0xFFF1C8), Color(hex: 0xEDB565)]),
                startPoint: CGPoint(x: 34,y: 10), endPoint: CGPoint(x: 65,y: 95)))
            ctx.stroke(circle(4,-2), with: .color(Color(hex: 0xBB7537)), lineWidth: 2)
            ctx.stroke(circle(9,-2), with: .color(ink), lineWidth: 3.2)
            ctx.stroke(circle(13,-2), with: .color(ink.opacity(0.7)), lineWidth: 1)
            let glyph = Text(piece.xiangqiName).font(.custom("Songti SC", size: 56).weight(.black))
            ctx.draw(glyph.foregroundColor(Color.white.opacity(0.6)), at: CGPoint(x:50, y:49.5))
            ctx.draw(glyph.foregroundColor(ink), at: CGPoint(x:50, y:48))
        }
        .aspectRatio(1, contentMode: .fit)
        .shadow(color: Color.black.opacity(0.26), radius: 1.1, y: 1.6)
    }
}

private struct Wood: View {
    let grid: GridGeometry
    let coordinates: Bool

    var body: some View {
        Canvas { c, size in
            let g = grid, s = g.step, xiangqi = g.variant == .xiangqi
            let ink = Color(hex: xiangqi ? 0x72421E : 0x68492D)
            let shape = Path(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: 13)
            c.clip(to: shape)
            let shades = xiangqi ? [0xE8B274,0xFAD79B,0xF1C382] : [0xE2AA63,0xF1CA8A,0xE7B66F]
            c.fill(shape, with: .linearGradient(Gradient(colors: shades.map { Color(hex: $0) }),
                startPoint: .zero, endPoint: CGPoint(x: size.width*0.65, y: size.height)))
            for i in 0..<136 {
                let y = CGFloat(i)*size.height/135
                var grain = Path()
                grain.move(to: CGPoint(x:0,y:y))
                grain.addQuadCurve(to: CGPoint(x:size.width,y:y+cos(y)*2), control: CGPoint(x:size.width*0.7,y:y+sin(y/14)*6))
                c.stroke(grain, with: .color((i%3 == 0 ? ink : .white).opacity(0.055)), lineWidth: 0.8)
            }
            c.stroke(shape, with: .color(ink.opacity(0.4)), lineWidth: 3)
            var lines = Path()
            func link(_ a: Int,_ b: Int,_ x: Int,_ y: Int) {
                lines.move(to: g.point(a,b))
                lines.addLine(to: g.point(x,y))
            }
            for y in 0..<g.rows { link(0,y,g.cols-1,y) }
            for x in 0..<g.cols {
                if xiangqi && x > 0 && x < 8 { link(x,0,x,4); link(x,5,x,9) }
                else { link(x,0,x,g.rows-1) }
            }
            let area = CGRect(x:g.left, y:g.top, width:size.width-2*g.left, height:size.height-2*g.top)
            if xiangqi {
                for row in [0,7] { link(3,row,5,row+2); link(5,row,3,row+2) }
                c.stroke(Path(area.insetBy(dx:-s*0.085, dy:-s*0.085)), with: .color(ink), lineWidth: s*0.042)
                for y in [2,3,6,7] {
                    for x in y == 2 || y == 7 ? [1,7] : [0,2,4,6,8] {
                        let p = g.point(x,y)
                        for dx in [-s*0.08,s*0.08] where (x>0 || dx>0) && (x<8 || dx<0) {
                            for dy in [-s*0.08,s*0.08] {
                                lines.move(to: CGPoint(x:p.x+dx*2.5, y:p.y+dy))
                                lines.addLine(to: CGPoint(x:p.x+dx, y:p.y+dy))
                                lines.addLine(to: CGPoint(x:p.x+dx, y:p.y+dy*2.5))
                            }
                        }
                    }
                }
                for i in [0,1] {
                    let label = Text(i == 0 ? "楚  河" : "汉  界").font(.custom("Songti SC", size: s*0.54).bold()).foregroundColor(ink)
                    c.draw(label, at: CGPoint(x:g.point(2+i*4,4).x,y:size.height/2))
                }
            } else {
                c.stroke(Path(area), with: .color(ink), lineWidth: s*0.066)
                for (x,y) in [(3,3),(11,3),(7,7),(3,11),(11,11)] {
                    let pt = g.point(x,y), r = s*0.125
                    c.fill(Path(ellipseIn: CGRect(x:pt.x-r, y:pt.y-r, width:r*2, height:r*2)), with: .color(ink))
                }
            }
            c.stroke(lines, with: .color(ink), lineWidth: max(0.65,s*0.026))
            if coordinates {
                let font = Font.system(size: s*(xiangqi ? 0.23 : 0.36), weight: .semibold, design: .rounded)
                func label(_ text: String, _ x: CGFloat, _ y: CGFloat) {
                    c.draw(Text(text).font(font).foregroundColor(ink), at: CGPoint(x:x,y:y))
                }
                for i in 0..<g.cols {
                    let x = g.point(i,0).x
                    if xiangqi {
                        let file = g.flipped ? 8-i : i
                        let red = String(Array("九八七六五四三二一")[file]), black = String(file+1)
                        label(g.flipped ? red : black, x, s*0.176)
                        label(g.flipped ? black : red, x, size.height-s*0.176)
                    } else {
                        let n = g.cell(i,i)
                        label(String(Move.square(n,.gomoku).prefix(1)).uppercased(), x, size.height-s*0.265)
                        label(String(n/15+1), s*0.265, g.point(0,i).y)
                    }
                }
            }
        }
    }
}

private struct IntersectionBoard: View {
    let position: Position
    let flipped: Bool
    let game: Match?
    @AppStorage("coordinates") private var coordinates = true
    @AppStorage("guides") private var guides = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragging: Int?
    @GestureState private var touching = false
    @State private var pointer = CGPoint.zero
    @GestureState private var hover: Int?
    private var stones: Bool { position.variant == .gomoku }

    var body: some View {
        GeometryReader { box in
            let g = GridGeometry(variant: position.variant, flipped: flipped, width: box.size.width)
            let size = g.step * (stones ? 0.9 : 0.96)
            ZStack(alignment: .topLeading) {
                Wood(grid: g, coordinates: coordinates)
                ForEach(position.tokens) { token in
                    let held = dragging == token.square
                    Disc(piece: token.piece)
                        .frame(width: size, height: size)
                        .scaleEffect(held ? 1.2 : 1)
                        .position(held ? CGPoint(x:pointer.x, y:pointer.y-size*0.48) : g.center(token.square))
                        .animation(held || reduceMotion ? nil : .easeOut(duration: 0.17), value: token.square)
                        .zIndex(held ? 3 : 0)
                }
                if let hover, stones, position.board[hover] == ".", game?.playable == true {
                    Disc(piece: position.turn == .black ? "o" : "O").frame(width: size, height: size)
                        .opacity(0.6).position(g.center(hover))
                    let pt = g.center(hover)
                    Text(Move.square(hover,.gomoku).uppercased())
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white).padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Color.pine, in: Capsule())
                        .position(x: max(25, min(g.width-25, pt.x)), y:pt.y-56).zIndex(3)
                }
                marks(g).zIndex(1)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .updating($touching) { _, down, _ in down = true }
                .updating($hover) { value, cell, _ in
                    if stones { cell = g.index(value.location) }
                }
                .onChanged { value in
                    guard let game, game.playable, !stones,
                          let start = g.index(value.startLocation), position.board[start].side == position.turn,
                          hypot(value.translation.width, value.translation.height) > 6 else { return }
                    if dragging == nil {
                        if game.selected != start { game.tap(start) }
                        dragging = start
                    }
                    pointer = value.location
                }
                .onEnded { value in
                    defer { dragging = nil }
                    if position.status.ended { game?.resultVisible = true; return }
                    guard let end = g.index(value.location) else { return }
                    if let start = dragging { game?.move(from: start, to: end) }
                    else { game?.tap(end) }
                })
            .onChange(of: touching) { if !touching { dragging = nil } }
            .allowsHitTesting(game != nil)
            .accessibilityRepresentation {
                VStack(spacing: 0) {
                    ForEach(0..<g.rows, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<g.cols, id: \.self) { col in
                                let i = g.cell(col,row)
                                let piece = position.board[i]
                                let name = piece.side.map { position.variant.name($0) + piece.xiangqiName } ?? "空位"
                                Button(Move.square(i,position.variant) + name) { game?.tap(i) }
                                    .frame(width: g.step, height: g.step)
                                    .accessibilityAddTraits(game?.selected == i ? .isSelected : [])
                            }
                        }
                    }
                }
            }
        }
        .aspectRatio(position.variant.aspect, contentMode: .fit)
        .shadow(color: .ink.opacity(0.14), radius: 7, y: 5)
    }

    private func marks(_ g: GridGeometry) -> some View {
        let targets = game?.targets ?? [], hint = game?.hint, selected = game?.selected
        return Canvas { c, _ in
            let s = g.step, red = Color(hex: 0xE53827), teal = Color(hex: 0x00634E)
            func circle(_ index: Int, _ scale: CGFloat) -> Path {
                let p = g.center(index), r = s*scale
                return Path(ellipseIn: CGRect(x:p.x-r,y:p.y-r,width:r*2,height:r*2))
            }
            func ring(_ index: Int, _ color: Color, _ radius: CGFloat = 0.455) {
                c.stroke(circle(index,radius), with: .color(.white.opacity(0.65)), lineWidth: s*0.115)
                c.stroke(circle(index,radius), with: .color(color), lineWidth: s*0.075)
            }
            func line(_ a: Int, _ b: Int, arrow: Bool) {
                let p = g.center(a), q = g.center(b)
                var path = Path()
                path.move(to:p); path.addLine(to:q)
                if arrow {
                    let angle = atan2(q.y-p.y, q.x-p.x)
                    for delta in [-0.6, 0.6] {
                        path.move(to:q)
                        path.addLine(to:CGPoint(x:q.x-cos(angle+delta)*s*0.31,y:q.y-sin(angle+delta)*s*0.31))
                    }
                }
                c.stroke(path, with:.color(.white.opacity(0.65)), style:StrokeStyle(lineWidth:s*0.17,lineCap:.round))
                c.stroke(path, with:.color(arrow ? teal : red), style:StrokeStyle(lineWidth:s*0.11,lineCap:.round))
            }
            if let last = position.last {
                if stones {
                    c.fill(circle(last.to,0.14), with:.color(red))
                } else {
                    ring(last.from, .pine.opacity(0.65), 0.16)
                    ring(last.to, .pine.opacity(0.8))
                }
            }
            if let a = position.winning.first, let b = position.winning.last { line(a,b,arrow:false) }
            if let checked = position.checked { ring(checked, red) }
            if let selected { ring(selected, Color(hex:0x0277AB)) }
            if guides {
                for i in targets {
                    if position.board[i] == "." { c.fill(circle(i,0.135), with:.color(teal)) }
                    else { ring(i,red) }
                }
            }
            if let hint {
                if stones { ring(hint.to,teal,0.38); c.fill(circle(hint.to,0.17),with:.color(teal)) }
                else { line(hint.from,hint.to,arrow:true) }
            }
        }
    }
}
