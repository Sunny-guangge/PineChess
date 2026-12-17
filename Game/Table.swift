import SwiftUI

private enum Panel: String, Identifiable {
    case newGame, settings, history
    var id: String { rawValue }
}

struct TableView: View {
    @Bindable var game: Match
    var back: () -> Void = {}
    @Environment(\.scenePhase) private var phase
    @State private var panel: Panel?

    var body: some View {
        GeometryReader { box in
            let w = box.size.width, h = box.size.height
            let wide = (w >= h * 1.08 && w >= 570) || (h < 455 && w >= 475)
            ZStack {
                Color.paper.ignoresSafeArea()
                if wide { horizontal(w, h) }
                else { vertical(w, h) }
                if game.resultVisible || !game.choices.isEmpty {
                    overlay
                }
            }.frame(width: w, height: h)
        }
        .foregroundStyle(Color.ink)
        .tint(.pine)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .onAppear { if phase == .active { game.resume() } }
        .onChange(of: phase) { refresh() }
        .onChange(of: panel) { refresh() }
        .sheet(item: $panel) { item in
            Group {
                switch item {
                case .newGame: Setup(game: game)
                case .settings: Preferences(variant: game.variant)
                case .history: Scoresheet(game: game)
                }
            }
            .preferredColorScheme(.light)
            .foregroundStyle(Color.ink)
            .tint(.pine)
            .presentationDragIndicator(.visible)
            .presentationBackground(Color.paper)
        }
        .alert("无法启动 " + game.variant.engine, isPresented: $game.engineError) {
            Button("重试") { game.retry() }
            Button("新对局") { panel = .newGame }
        } message: {
            Text("请检查安装包里的棋力模型。也可以切换为双人对弈。")
        }
    }

    private func refresh() {
        if phase == .active && panel == nil { game.resume() }
        else { game.pause() }
    }

    private func vertical(_ w: CGFloat, _ h: CGFloat) -> some View {
        let compact = h < 680
        let margin: CGFloat = w >= 620 ? 34 : (w < 380 ? 12 : 16)
        let side = max(100, min((w-2*margin)/game.variant.aspect, h - (compact ? (h > 545 ? 250 : 206) : (w >= 620 ? 342 : 322)), 815))
        let playerHeight: CGFloat = compact ? 42 : (w >= 620 ? 64 : 54)
        let gap: CGFloat = compact ? 5 : 12
        return VStack(spacing: 0) {
            header(small: compact)
            Spacer(minLength: 4)
            VStack(spacing: gap) {
                player(game.bottom.opposite, height: playerHeight)
                board(side)
                player(game.bottom, height: playerHeight)
            }
            Spacer(minLength: 5)
            controls(compact: compact, record: h > 545)
        }
        .frame(width: min(w-2*margin, max(side * game.variant.aspect, min(360, w-2*margin))))
        .padding(.vertical, compact ? 6 : 14)
    }

    private func horizontal(_ w: CGFloat, _ h: CGFloat) -> some View {
        let compact = h < 525 || w < 720
        let gap: CGFloat = compact ? 18 : 32
        let side = min(h - (compact ? 16 : 56), w - gap*3 - (compact ? 255 : 310))
        return HStack(spacing: gap) {
            board(side)
            VStack(spacing: compact ? 5 : 14) {
                header(small: compact)
                Spacer(minLength: 0)
                player(game.bottom.opposite, height: compact ? 40 : 58)
                if !compact {
                    Button { panel = .history } label: {
                        RecentMoves(position: game.position)
                    }.buttonStyle(.plain)
                } else { Divider() }
                player(game.bottom, height: compact ? 40 : 58)
                Spacer(minLength: 0)
                controls(compact: compact, record: compact && h > 325)
            }
            .frame(width: min(410, w-side*game.variant.aspect-gap*3), height: side)
        }
    }

    private func header(small: Bool) -> some View {
        HStack(spacing: small ? 6 : 10) {
            Button {
                game.leave()
                back()
            } label: {
                Image(systemName: "chevron.backward").font(.system(size: 17, weight: .bold))
                    .frame(width: small ? 34 : 40, height: small ? 34 : 40)
                    .background(Color.card, in: Circle()).overlay(Circle().stroke(Color.line))
            }.accessibilityLabel("返回首页")
            Text(game.variant.title)
                .font(.system(size: small ? 21 : 26, weight: .heavy, design: .serif))
                .tracking(0.8).lineLimit(1).minimumScaleFactor(0.78)
            Spacer(minLength: 0)
            Button { panel = .newGame } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus").font(.system(size: 14, weight: .bold))
                    Text("新对局").font(.system(size: small ? 13 : 15, weight: .semibold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, small ? 11 : 15)
                .frame(height: small ? 34 : 40)
                .background(Color.pine, in: Capsule())
            }
            Button { panel = .settings } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: small ? 19 : 22, weight: .medium))
                    .frame(width: small ? 34 : 40, height: small ? 34 : 40)
                    .background(Color.card, in: Circle())
                    .overlay(Circle().stroke(Color.line))
            }.accessibilityLabel("设置")
        }.buttonStyle(.plain)
    }

    private func board(_ side: CGFloat) -> some View {
        GameBoard(position: game.position, flipped: game.flipped, game: game)
            .frame(width: side * game.variant.aspect, height: side)
    }

    private func player(_ side: Side, height: CGFloat) -> some View {
        let bot = game.options.solo && game.human != side
        let position = game.position
        let active = position.turn == side && !position.status.ended
        let taken = position.taken.filter { $0.side != side }
        let compact = height < 48
        return HStack(spacing: compact ? 8 : 11) {
            Avatar(robot: bot, side: side).frame(width: height-3, height: height-3)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text(game.name(side))
                        .font(.system(size: compact ? 16 : 19, weight: .bold, design: .rounded))
                    if bot {
                        Text(game.options.level.name)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.pine)
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(Color.mist, in: Capsule())
                    }
                }
                HStack(spacing: 5) {
                    Circle().fill(side == .white ? (game.variant == .xiangqi ? Color.red : .card) : .ink)
                        .overlay(Circle().stroke(Color.ink.opacity(0.45), lineWidth: 0.8))
                        .frame(width: 10, height: 10)
                    Text(game.variant.name(side))
                    if active {
                        Text("·")
                        Text(game.canFinish ? (game.variant == .gomoku ? "可连五获胜" : "可一步将死") : position.status == .check ? "被将军" : bot ? "思考中…" : game.options.solo ? "轮到你了" : "走棋中")
                            .foregroundStyle(position.status == .check ? Color.red : .pine)
                    }
                    if !taken.isEmpty {
                        HStack(spacing: -5) {
                            ForEach(Array(taken.enumerated()), id: \.offset) { _, c in
                                if game.variant == .xiangqi {
                                    Disc(piece: c).frame(width: 16, height: 16)
                                } else {
                                    Piece(c).frame(width: 16, height: 16)
                                }
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading).clipped()
                    }
                }.font(.system(size: compact ? 11 : 13, weight: .medium)).foregroundStyle(Color.muted)
            }.lineLimit(1).minimumScaleFactor(0.75)
            Spacer(minLength: 0)
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let total = game.elapsed(side, at: context.date)
                HStack(spacing: 6) {
                    Image(systemName: "clock").font(.system(size: compact ? 13 : 16, weight: .medium))
                    Text(String(format: "%02d:%02d", total / 60, total % 60))
                        .font(.system(size: compact ? 16 : 20, weight: .bold, design: .rounded).monospacedDigit())
                }.foregroundStyle(active ? Color.white : .muted)
                    .padding(.horizontal, compact ? 9 : 13)
                    .frame(height: compact ? 32 : 40)
                    .background(active ? Color.pine : Color(hex: 0xECEDE5), in: RoundedRectangle(cornerRadius: 12))
            }.layoutPriority(1)
        }.frame(height: height)
    }

    private func controls(compact: Bool, record: Bool) -> some View {
        VStack(spacing: 0) {
            if record {
                Button { panel = .history } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "list.number").foregroundStyle(Color.muted)
                        if game.position.status.ended {
                            Text(game.position.result + " · " + game.position.status.reason)
                        } else if game.hint != nil {
                            Text(game.suggestion)
                        } else if game.line.isEmpty {
                            Text(game.options.solo ? "人机对弈" : "双人对弈")
                            Text("·  " + (game.variant == .gomoku ? "黑方先行，可按住选点" : game.variant.opening)).foregroundStyle(Color.muted)
                        } else {
                            let san = game.position.san
                            ForEach(max(0, san.count-(game.variant == .xiangqi ? 2 : 4))..<san.count, id: \.self) { i in
                                if i.isMultiple(of: 2) {
                                    Text("\(i/2 + 1).").foregroundStyle(Color.muted)
                                }
                                Text(san[i]).fontWeight(i == san.count-1 ? .bold : .regular)
                            }
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(Color.muted)
                    }
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.65)
                    .padding(.horizontal, compact ? 12 : 18)
                    .frame(height: compact ? 34 : 44)
                    .contentShape(Rectangle())
                }
                Divider().padding(.horizontal, 15)
            }
            HStack(spacing: 0) {
                action("arrow.uturn.backward", "悔棋", compact, disabled: !game.canUndo) { game.undo() }
                action(game.hint == nil ? "lightbulb" : "lightbulb.fill",
                       game.findingHint ? "分析中" : "提示", compact,
                       disabled: !game.playable || game.findingHint) { game.requestHint() }
                action("arrow.triangle.2.circlepath", "翻转", compact) { game.flip() }
                action("book.pages", "棋谱", compact) { panel = .history }
            }.padding(.vertical, compact ? 6 : 13)
        }
        .buttonStyle(.plain)
        .background(Color.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.line))
        .shadow(color: Color.ink.opacity(0.045), radius: 6, y: 3)
    }

    private func action(_ icon: String, _ title: String, _ compact: Bool, disabled: Bool = false,
                        task: @escaping () -> Void) -> some View {
        Button(action: task) {
            VStack(spacing: compact ? 3 : 6) {
                Image(systemName: icon).font(.system(size: compact ? 19 : 22, weight: .medium)).frame(height: 24)
                Text(title).font(.system(size: compact ? 11 : 13, weight: .medium))
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(disabled ? Color.muted.opacity(0.48) : .ink)
            .contentShape(Rectangle())
        }.disabled(disabled)
    }

    private var overlay: some View {
        ZStack {
            Color.black.opacity(0.32).ignoresSafeArea()
                .onTapGesture { game.clearSelection(); game.resultVisible = false }
            VStack(spacing: 17) {
                if game.resultVisible {
                    Image(systemName: game.position.winner != nil ? "trophy.fill" : "equal.circle.fill")
                        .font(.system(size: 42)).foregroundStyle(Color.amber)
                    Text(game.position.result).font(.title.bold())
                    Text(game.position.status.reason).foregroundStyle(Color.muted)
                    HStack {
                        Button("查看棋局") { game.resultVisible = false }.frame(maxWidth: .infinity)
                        Button("再来一局") { game.new(game.options) }.buttonStyle(Primary())
                    }
                } else {
                    Text("选择升变棋子").font(.title3.bold())
                    HStack {
                        ForEach(["q", "r", "b", "n"], id: \.self) { value in
                            Button { game.promote(Character(value)) } label: {
                                VStack {
                                    Piece(Character(game.position.turn == .white ? value.uppercased() : value))
                                    Text(Character(value).localized)
                                }
                                .padding(5).background(Color.mist, in: RoundedRectangle(cornerRadius: 12))
                            }.buttonStyle(.plain)
                        }
                    }.frame(height: 91)
                    Button("取消") { game.clearSelection() }
                }
            }.padding(24).frame(maxWidth: 335)
                .background(Color.card, in: RoundedRectangle(cornerRadius: 26)).padding(14)
        }
    }
}
