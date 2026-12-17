import SwiftUI

struct Board: View {
    let position: Position
    let flipped: Bool
    var game: Match? = nil
    @AppStorage("palette") private var palette = Palette.garden
    @AppStorage("coordinates") private var coordinates = true
    @AppStorage("guides") private var guides = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragging: Int?
    @State private var pointer = CGPoint.zero
    @GestureState private var touching = false

    private func square(_ cell: Int) -> Int { cell ^ (flipped ? 7 : 56) }

    private func index(_ point: CGPoint, _ unit: CGFloat) -> Int? {
        guard point.x >= 0, point.y >= 0, point.x < unit * 8, point.y < unit * 8 else { return nil }
        return square(Int(point.x / unit) + 8 * Int(point.y / unit))
    }

    private func center(_ index: Int, _ unit: CGFloat) -> CGPoint {
        let cell = square(index)
        return CGPoint(x: (CGFloat(cell % 8) + 0.5) * unit, y: (CGFloat(cell / 8) + 0.5) * unit)
    }

    var body: some View {
        GeometryReader { proxy in
            let unit = min(proxy.size.width, proxy.size.height) / 8
            let targets = game?.targets ?? []
            let hint = game?.hint
            let hover = dragging == nil ? nil : index(pointer, unit)
            ZStack(alignment: .topLeading) {
                Canvas { ctx, _ in
                    for cell in 0..<64 {
                        let i = square(cell)
                        let col = cell % 8, row = cell / 8
                        let light = (col + row).isMultiple(of: 2)
                        let rect = CGRect(x: CGFloat(col)*unit, y: CGFloat(row)*unit, width: unit, height: unit)
                        let area = Path(rect)
                        ctx.fill(Path(rect.insetBy(dx: -0.35, dy: -0.35)), with: .color(light ? palette.light : palette.dark))
                        if i == position.last?.from || i == position.last?.to {
                            ctx.fill(area, with: .color(Color(hex: 0xFCE345).opacity(0.47)))
                        }
                        if i == position.checked { ctx.fill(area, with: .color(Color(hex: 0xF46652).opacity(0.78))) }
                        if i == game?.selected || i == hover {
                            ctx.fill(area, with: .color(Color(hex: 0xEAB346).opacity(0.72)))
                        }
                        if guides && targets.contains(i) {
                            let mark = Color(hex: 0x102F27).opacity(0.30)
                            if position.board[i] == "." {
                                ctx.fill(Path(ellipseIn: rect.insetBy(dx: unit*0.35, dy: unit*0.35)), with: .color(mark))
                            } else {
                                ctx.stroke(Path(ellipseIn: rect.insetBy(dx: unit*0.06, dy: unit*0.06)), with: .color(mark), lineWidth: unit*0.095)
                            }
                        }
                        if coordinates {
                            let color = light ? palette.dark : palette.light
                            let font = Font.system(size: min(unit*0.185, 14), weight: .bold, design: .rounded)
                            if col == 0 {
                                ctx.draw(Text("\(i/8 + 1)").font(font).foregroundColor(color),
                                         at: CGPoint(x: rect.minX+2.2, y: rect.minY+1), anchor: .topLeading)
                            }
                            if row == 7 {
                                ctx.draw(Text(String(Move.square(i).prefix(1))).font(font).foregroundColor(color),
                                         at: CGPoint(x: rect.maxX-(cell == 63 ? unit*0.055 : 1.6), y: rect.maxY-(cell == 63 ? unit*0.04 : 0.7)), anchor: .bottomTrailing)
                            }
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: unit * 0.20))
                ForEach(position.tokens) { token in
                    let held = token.square == dragging
                    Piece(token.piece)
                        .frame(width: unit * 0.91, height: unit * 0.91)
                        .shadow(color: .black.opacity(held ? 0.32 : 0.17), radius: held ? 6 : 0.7, y: held ? 6 : 1.4)
                        .scaleEffect(held ? 1.22 : 1)
                        .position(held ? CGPoint(x: pointer.x, y: pointer.y - unit * 0.42) : center(token.square, unit))
                        .animation(reduceMotion || held ? nil : .easeOut(duration: 0.19), value: token.square)
                        .zIndex(held ? 3 : token.square == position.last?.to ? 1 : 0)
                }
                if let hint {
                    Canvas { ctx, _ in
                        let a = center(hint.from, unit), b = center(hint.to, unit)
                        let angle = atan2(b.y - a.y, b.x - a.x)
                        var arrow = Path()
                        arrow.move(to: a); arrow.addLine(to: b)
                        for offset in [-0.62, 0.62] {
                            arrow.move(to: b)
                            arrow.addLine(to: CGPoint(x: b.x - unit*0.36*cos(angle+offset),
                                                      y: b.y - unit*0.36*sin(angle+offset)))
                        }
                        ctx.stroke(arrow, with: .color(Color(hex: 0xEB752D)),
                                   style: StrokeStyle(lineWidth: unit*0.12, lineCap: .round, lineJoin: .round))
                    }.shadow(color: .white.opacity(0.7), radius: 1).zIndex(2)
                }
            }
            .frame(width: unit*8, height: unit*8)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .updating($touching) { _, down, _ in down = true }
                .onChanged { value in
                    guard let game, game.playable, let start = index(value.startLocation, unit),
                          position.board[start].side == position.turn,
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
                    guard let end = index(value.location, unit) else { return }
                    if let start = dragging { game?.move(from: start, to: end) }
                    else { game?.tap(end) }
                })
            .onChange(of: touching) { if !touching { dragging = nil } }
            .allowsHitTesting(game != nil)
            .accessibilityRepresentation {
                VStack(spacing: 0) {
                    ForEach(0..<8, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<8, id: \.self) { col in
                                let i = square(row*8+col)
                                let piece = position.board[i]
                                Button(Move.square(i) + (piece.side?.rawValue ?? "") + piece.localized) { game?.tap(i) }
                                    .accessibilityAddTraits(game?.selected == i ? .isSelected : [])
                                    .frame(width: unit, height: unit)
                            }
                        }
                    }
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .shadow(color: .ink.opacity(0.12), radius: 7, y: 5)
    }
}
