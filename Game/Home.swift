import SwiftUI

struct Lobby: View {
    @State private var selected: Variant?
    @State private var settings = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var matches: [Match]
    init(storage: UserDefaults = .standard) {
        _matches = State(initialValue: Variant.allCases.map { Match(variant: $0, storage: storage) })
    }

    var body: some View {
        ZStack {
            Color.paper.ignoresSafeArea()
            if let game = matches.first(where: { $0.variant == selected }) {
                TableView(game: game) { selected = nil }
                    .transition(reduceMotion ? .opacity : .move(edge: .trailing))
            } else {
                GeometryReader { proxy in
                    let size = proxy.size
                    let wide = size.width > size.height
                    let compact = size.height < 590
                    let margin: CGFloat = wide ? (compact ? 14 : 38) : (size.width < 360 ? 14 : 22)
                    let gap: CGFloat = compact ? 10 : (wide ? 22 : 16)
                    let stack = wide ? AnyLayout(HStackLayout(spacing: gap)) : AnyLayout(VStackLayout(spacing: gap))
                    VStack(spacing: compact ? 10 : 24) {
                        HStack(spacing: 11) {
                            Emblem().foregroundStyle(Color.pine).frame(width: compact ? 35 : 46)
                            Text("松弈").font(.custom("Songti SC", size: compact ? 28 : 37).weight(.black)).tracking(2)
                            Spacer()
                            Button { settings = true } label: {
                                Image(systemName: "gearshape").font(.system(size: 21, weight: .medium))
                                    .frame(width:44, height:44).background(Color.card, in: Circle())
                                    .overlay(Circle().stroke(Color.line))
                            }.buttonStyle(.plain).accessibilityLabel("设置")
                        }
                        stack {
                            ForEach(matches, id: \.variant) { game in
                                Button { selected = game.variant } label: {
                                    GameTile(game: game, tall: wide, compact: compact)
                                        .contentShape(Rectangle())
                                }.buttonStyle(TilePress())
                            }
                        }
                        .frame(maxHeight: wide ? min(size.width*0.53, 520) : 885)
                        if !compact && size.height > 655 {
                            Label("离线对弈  ·  进度自动保存", systemImage: "checkmark.circle")
                                .font(.system(size: 13, weight: .medium)).foregroundStyle(Color.muted)
                        }
                    }
                    .frame(maxWidth: wide ? 1120 : 635)
                    .padding(.horizontal,margin).padding(.vertical,compact ? 8 : 20)
                    .frame(width:size.width,height:size.height)
                }
                .foregroundStyle(Color.ink)
                .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.24), value: selected)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .sheet(isPresented: $settings) {
            Preferences().foregroundStyle(Color.ink).tint(.pine)
                .presentationDragIndicator(.visible).presentationBackground(Color.paper)
        }
    }
}

private struct TilePress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.easeOut(duration:0.15), value: configuration.isPressed)
    }
}

private struct GameTile: View {
    let game: Match
    let tall: Bool
    let compact: Bool
    private var kind: Variant { game.variant }
    private var colors: [Color] {
        switch kind {
        case .chess: return [Color(hex:0x10483E),Color(hex:0x287663)]
        case .xiangqi: return [Color(hex:0x8B3427),Color(hex:0xD26B43)]
        case .gomoku: return [Color(hex:0x223653),Color(hex:0x526D97)]
        }
    }
    private var subtitle: String { kind == .chess ? "CHESS" : kind == .xiangqi ? "XIANGQI" : "GOMOKU" }

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width, h = proxy.size.height
            let u = min(1.22, min(w/(tall ? 277 : 345), h/(tall ? 390 : 172)))
            let inset = max(14, 24*u)
            let scale = min(tall ? w/220 : w/390, h/(tall ? 352 : 174))
            ZStack(alignment: .topLeading) {
                LinearGradient(colors: colors, startPoint:.topLeading,endPoint:.bottomTrailing)
                TileArt(kind:kind)
                    .frame(width:220,height:190)
                    .allowsHitTesting(false)
                    .scaleEffect(scale)
                    .position(x:tall ? w*0.48 : w-111*scale, y:tall ? h*0.55 : h*0.50)
                VStack(alignment:.leading,spacing:0) {
                    Text(subtitle).font(.system(size:max(10,12*u), weight:.bold, design:.rounded))
                        .tracking(2.5).foregroundStyle(Color.white.opacity(0.72))
                    Text(kind.title).font(.custom("Songti SC", size:max(23,32*u)).weight(.black))
                        .tracking(1.2).padding(.top,max(3,5*u))
                    Spacer()
                    HStack(spacing: 9) {
                        Image(systemName:"arrow.right").font(.system(size: max(13,15*u),weight:.bold))
                            .frame(width:max(26,32*u),height:max(26,32*u))
                            .background(Color.white.opacity(0.17),in:Circle())
                            .overlay(Circle().stroke(Color.white.opacity(0.25)))
                        Text(game.continuation ?? "开始对弈")
                            .font(.system(size:max(12,15*u),weight:.medium)).lineLimit(1).minimumScaleFactor(0.76)
                    }
                }
                .padding(inset).foregroundStyle(Color.white)
            }
            .clipShape(RoundedRectangle(cornerRadius: compact ? 19 : 26,style:.continuous))
            .shadow(color:colors[0].opacity(0.17),radius:7,y:5)
        }
        .accessibilityElement(children:.ignore)
        .accessibilityLabel(kind.title + "，" + (game.continuation ?? "开始对弈"))
    }
}

private struct TileArt: View {
    private let stones = [(-1,0),(0,0),(1,0),(0,-1),(-1,1),(1,-1),(0,1),(1,1)]
    let kind: Variant
    var body: some View {
        ZStack {
            Canvas { context, _ in
                context.translateBy(x:120,y:100)
                context.rotate(by:.degrees(-17))
                let step: CGFloat = kind == .gomoku ? 44 : 37
                for row in -6...6 {
                    for col in -3...6 {
                        let x = CGFloat(col)*step, y = CGFloat(row)*step
                        let cell = Path(CGRect(x:x,y:y,width:step,height:step))
                        if kind == .chess {
                            if (row+col).isMultiple(of:2) { context.fill(cell,with:.color(.white.opacity(0.13))) }
                        } else {
                            context.stroke(cell,with:.color(.white.opacity(0.16)),lineWidth:0.65)
                            if kind == .xiangqi && abs(row) == 1 {
                                var diagonal = Path()
                                diagonal.move(to:CGPoint(x:x,y:y))
                                diagonal.addLine(to:CGPoint(x:x+step,y:y+step))
                                context.stroke(diagonal,with:.color(.white.opacity(0.23)),lineWidth:1)
                            }
                        }
                    }
                }
            }
            .mask(LinearGradient(colors:[.clear,.white,.white],startPoint:.leading,endPoint:.trailing))
            .frame(width:310,height:450)
            Group {
                switch kind {
                case .chess:
                    Piece("r").frame(width:109,height:109).position(x:161,y:79)
                    Piece("N").frame(width:144,height:144).rotationEffect(.degrees(-8)).position(x:88,y:96)
                case .xiangqi:
                    Disc(piece:"n").frame(width:91,height:91).rotationEffect(.degrees(14)).position(x:156,y:61)
                    Disc(piece:"K").frame(width:110,height:110).rotationEffect(.degrees(-11)).position(x:87,y:112)
                case .gomoku:
                    ZStack {
                        ForEach(stones.indices, id:\.self) { i in
                            let point = stones[i]
                            Disc(piece: i < 3 || i == 6 ? "o" : "O").frame(width:41,height:41)
                                .position(x:120+CGFloat(point.0)*44,y:100+CGFloat(point.1)*44)
                        }
                        Circle().fill(Color.amber).frame(width:9,height:9).position(x:76,y:100)
                    }.rotationEffect(.degrees(-17),anchor:UnitPoint(x:120/220,y:100/190))
                }
            }
            .frame(width:220,height:190)
            .shadow(color:.black.opacity(0.29),radius:6,x:2,y:8)
        }.frame(width:220,height:190).accessibilityHidden(true)
    }
}
