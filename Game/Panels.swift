import SwiftUI

struct Primary: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline).frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(.white)
            .background(Color.pine.opacity(configuration.isPressed ? 0.75 : 1), in: RoundedRectangle(cornerRadius: 16))
    }
}

private struct Heading: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    init(_ title: String) { self.title = title }
    var body: some View {
        HStack {
            Text(title).font(.system(size: 25, weight: .bold))
            Spacer()
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 15, weight: .bold))
                    .frame(width: 34, height: 34).background(Color.ink.opacity(0.07), in: Circle())
            }.accessibilityLabel("关闭").buttonStyle(.plain)
        }.padding(.bottom, 4)
    }
}

private struct Selection: ViewModifier {
    let selected: Bool
    func body(content: Content) -> some View {
        content.frame(maxWidth: .infinity, minHeight: 66)
            .background(selected ? Color.mist : Color.card, in: RoundedRectangle(cornerRadius: 15))
            .overlay(RoundedRectangle(cornerRadius: 15).stroke(selected ? Color.pine : .line, lineWidth: selected ? 2 : 1))
            .foregroundStyle(selected ? Color.pine : .ink)
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

struct Setup: View {
    let game: Match
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Options
    init(game: Match) {
        self.game = game
        _draft = State(initialValue: game.options)
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 21) {
                Heading(game.variant.title + " · 新对局")
                HStack(spacing: 12) {
                    ForEach([true, false], id: \.self) { solo in
                        Button { draft.solo = solo } label: {
                            HStack(spacing: 7) {
                                Avatar(robot: solo, side: .black).frame(width: 35)
                                Text(solo ? "人机对弈" : "双人对弈").font(.system(size: 15, weight: .semibold)).lineLimit(1)
                            }.modifier(Selection(selected: draft.solo == solo))
                        }
                    }
                }
                if draft.solo {
                    Text("对手难度").font(.headline)
                    HStack(spacing: 6) {
                        ForEach(Array(Difficulty.allCases.enumerated()), id: \.element) { rank, level in
                            Button { draft.level = level } label: {
                                VStack(spacing: 8) {
                                    HStack(alignment: .bottom, spacing: 2) {
                                        ForEach(0..<Difficulty.allCases.count, id: \.self) { i in
                                            Capsule().fill(i <= rank ? Color.pine : Color.pine.opacity(0.15))
                                                .frame(width: 3, height: CGFloat(5+i*3))
                                        }
                                    }
                                    Text(level.name).font(.system(size: 14, weight: .medium))
                                }.modifier(Selection(selected: draft.level == level))
                            }
                        }
                    }
                    if draft.level == .starter {
                        Label(game.variant == .gomoku ? "对手会留出连五机会。点「提示」查看推荐落点。" : "对手常会错过吃子机会。你能一步将死时，点「提示」就能看走法。", systemImage: "lightbulb")
                            .font(.subheadline).foregroundStyle(Color.pine)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12).background(Color.mist, in: RoundedRectangle(cornerRadius: 14))
                    }
                    Text("我方执子").font(.headline)
                    HStack(spacing: 10) {
                        ForEach([game.variant.first, game.variant.first.opposite, nil], id: \.self) { color in
                            Button { draft.side = color } label: {
                                VStack(spacing: 4) {
                                    if let color {
                                        switch game.variant {
                                        case .chess: Piece(color == .white ? "K" : "k").frame(width: 34)
                                        case .xiangqi: Disc(piece: color == .white ? "K" : "k").frame(width: 34)
                                        case .gomoku: Disc(piece: color == .white ? "O" : "o").frame(width: 34)
                                        }
                                    } else {
                                        Image(systemName: "shuffle").font(.system(size: 23, weight: .medium)).frame(height: 34)
                                    }
                                    Text(color.map { game.variant.name($0) } ?? "随机").font(.subheadline)
                                }.padding(.vertical, 10).modifier(Selection(selected: color == draft.side))
                            }
                        }
                    }
                } else {
                    Toggle("每步自动翻转棋盘", isOn: $draft.rotate)
                        .padding().background(Color.card, in: RoundedRectangle(cornerRadius: 16))
                    Text("两人在同一台设备上轮流走棋。面对面坐时可以保持棋盘方向，传递设备时可以开启自动翻转。")
                        .font(.subheadline).foregroundStyle(Color.muted)
                }
                if !game.line.isEmpty && !game.position.status.ended {
                    Text("开始后将替换当前对局。").font(.footnote).foregroundStyle(Color.muted)
                }
                Button("开始对局") { game.new(draft); dismiss() }.buttonStyle(Primary())
            }
            .buttonStyle(.plain).padding(22).padding(.top, 9)
        }
        .presentationDetents([.height(665), .large])
    }
}

struct Preferences: View {
    var variant: Variant? = nil
    @AppStorage("palette") private var palette = Palette.garden
    @AppStorage("guides") private var guides = true
    @AppStorage("coordinates") private var coordinates = true
    @AppStorage("haptics") private var haptics = true
    @AppStorage("sound") private var sound = false
    @State private var showLicense = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Heading("设置")
                if variant == nil || variant == .chess {
                    Text("国际象棋配色").font(.headline)
                    HStack(spacing: 10) {
                        ForEach(Palette.allCases, id: \.self) { p in
                            Button { palette = p } label: {
                                VStack(spacing: 6) {
                                    VStack(spacing: 0) {
                                        HStack(spacing: 0) { p.light; p.dark; p.light; p.dark }
                                        HStack(spacing: 0) { p.dark; p.light; p.dark; p.light }
                                    }.frame(width: 60, height: 30).clipShape(RoundedRectangle(cornerRadius: 6))
                                    Text(p.rawValue).font(.subheadline)
                                }.padding(.vertical, 11).modifier(Selection(selected: palette == p))
                            }.buttonStyle(.plain)
                        }
                    }
                }
                VStack(spacing: 13) {
                    if variant != .gomoku {
                        Toggle("显示合法走法", isOn: $guides)
                        Divider()
                    }
                    Toggle("显示棋盘坐标", isOn: $coordinates)
                    Divider()
                    Toggle("落子振动", isOn: $haptics)
                    Divider()
                    Toggle("落子音效", isOn: $sound)
                }.toggleStyle(.switch).padding().background(Color.card, in: RoundedRectangle(cornerRadius: 18))
                Text(variant?.rules ?? "所有对局均在本机运行。三种棋分别保存进度，时钟只记录思考时间。")
                    .font(.footnote).foregroundStyle(Color.muted)
                Button { showLicense = true } label: {
                    HStack {
                        Emblem().frame(width: 25)
                        Text("本地引擎与开源许可").font(.subheadline)
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption)
                    }.foregroundStyle(Color.pine)
                }.buttonStyle(.plain)
            }.padding(22).padding(.top, 9)
        }
        .sheet(isPresented: $showLicense) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Heading("开源许可")
                    Text("Stockfish © 2004–2026 The Stockfish developers")
                    Link("Stockfish 官网", destination: URL(string: "https://stockfishchess.org/")!)
                    Link("Pikafish · 中国象棋", destination: URL(string: "https://github.com/official-pikafish/Pikafish")!)
                    Text("Pikafish 神经网络权重未经许可不得商用。")
                    Link("Rapfi · 五子棋", destination: URL(string: "https://github.com/dhbloo/rapfi")!)
                    ForEach(["AUTHORS", "Pikafish-Authors.txt", "Rapfi-Authors.txt", "NNUE-License.md", "Networks-CC0.txt", "Copying.txt"], id: \.self) { name in
                        if let file = Bundle.main.url(forResource: name, withExtension: nil),
                           let text = try? String(contentsOf: file, encoding: .utf8) {
                            Text(verbatim: text).font(.caption).textSelection(.enabled)
                        }
                    }
                }.padding(22)
            }
        }.presentationDetents([.height(610), .large])
    }
}

struct RecordList: View {
    let position: Position
    var jump: ((Int) -> Void)?
    var cursor: Int?
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                if position.san.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "book.pages").font(.title2)
                        Text(position.variant.opening).font(.subheadline)
                    }.foregroundStyle(Color.muted).frame(maxWidth: .infinity).padding(.top, 30)
                } else {
                    VStack(spacing: 3) {
                        ForEach(0..<((position.san.count+1)/2), id: \.self) { row in
                            HStack {
                                Text("\(row+1).").foregroundStyle(Color.muted).frame(width: 42)
                                ForEach(0..<2) { offset in
                                    let index = row*2+offset
                                    if index < position.san.count {
                                        Button { jump?(index+1) } label: {
                                            Text(position.san[index]).frame(maxWidth: .infinity, minHeight: 36)
                                                .background(cursor == index+1 ? Color.mist : Color.clear, in: RoundedRectangle(cornerRadius: 8))
                                        }.buttonStyle(.plain).disabled(jump == nil)
                                    } else { Color.clear.frame(maxWidth: .infinity) }
                                }
                            }.id(row)
                        }
                    }.font(.system(.body, design: .rounded).monospacedDigit()).padding(10)
                }
            }
            .onAppear { if !position.san.isEmpty { proxy.scrollTo((position.san.count-1)/2, anchor: .bottom) } }
            .onChange(of: cursor ?? position.san.count) { _, ply in proxy.scrollTo(max(0, ply-1)/2) }
        }
    }
}

struct Scoresheet: View {
    let game: Match
    @State private var ply: Int
    init(game: Match) {
        self.game = game
        _ply = State(initialValue: game.line.count)
    }
    var body: some View {
        GeometryReader { box in
            let width = box.size.width-40
            let available = box.size.height-167
            let wide = width > available * 1.24
            let side = max(80, wide ? min(width*0.55/game.variant.aspect, available) : min(width/game.variant.aspect, available*0.68))
            VStack(spacing: 14) {
                Heading("对局棋谱")
                let layout = wide ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 16))
                layout {
                    GameBoard(position: Position(Array(game.line.prefix(ply)), variant: game.variant)!, flipped: game.flipped)
                        .frame(width: side * game.variant.aspect, height: side)
                    RecordList(position: game.position, jump: { ply = $0 }, cursor: ply)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.card, in: RoundedRectangle(cornerRadius: 16))
                }
                HStack {
                    step("backward.end.fill", "开局", 0)
                    step("chevron.backward", "上一步", ply-1)
                    Text("\(ply) / \(game.line.count)").font(.headline.monospacedDigit()).frame(minWidth: 75)
                    step("chevron.forward", "下一步", ply+1)
                    step("forward.end.fill", "当前局面", game.line.count)
                }.buttonStyle(.plain)
            }.padding(20).padding(.top, 8)
        }
    }
    private func step(_ icon: String, _ label: String, _ to: Int) -> some View {
        Button { ply = to } label: {
            Image(systemName: icon).frame(maxWidth: .infinity, minHeight: 44)
        }.disabled(to == ply || to < 0 || to > game.line.count).accessibilityLabel(label)
    }
}

// Show the most recent complete rows without scrolling the landscape board.
struct RecentMoves: View {
    let position: Position
    var body: some View {
        GeometryReader { proxy in
            let rows = (position.san.count + 1) / 2
            let capacity = max(0, Int((proxy.size.height - 62) / 39))
            VStack(spacing: 0) {
                HStack {
                    Image(systemName: "list.number")
                    Text("对局记录").fontWeight(.semibold)
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption.bold())
                }.padding(.horizontal, 17).frame(height: 48)
                Divider().padding(.horizontal, 14)
                if rows == 0 {
                    Spacer()
                    Text(position.variant.opening).font(.subheadline).foregroundStyle(Color.muted)
                    Spacer()
                } else {
                    ForEach(max(0, rows-capacity)..<rows, id: \.self) { i in
                        HStack {
                            Text("\(i+1).").frame(width: 45).foregroundStyle(Color.muted)
                            ForEach(0..<2) { offset in
                                let index = i*2+offset
                                let last = index == position.san.count-1
                                Text(index < position.san.count ? position.san[index] : "")
                                    .fontWeight(last ? .bold : .medium)
                                    .foregroundStyle(last ? Color.pine : .ink)
                                    .frame(maxWidth: .infinity, minHeight: 31)
                                    .background(last ? Color.mist : .clear, in: RoundedRectangle(cornerRadius: 9))
                            }
                        }.padding(.horizontal, 14).frame(height: 39)
                    }
                    Spacer(minLength: 0)
                }
            }
            .font(.system(size: 16, design: .rounded))
            .frame(width: proxy.size.width, height: proxy.size.height)
            .background(Color.card, in: RoundedRectangle(cornerRadius: 18))
        }
    }
}
