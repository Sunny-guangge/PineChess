import Foundation

@main struct Rules {
    static func position(_ line: String) -> Position {
        Position(line.split(separator: " ").map(String.init))!
    }

    static func perft(_ line: [String], _ depth: Int) -> Int {
        let next = Position(line)!.legal
        if depth == 1 { return next.count }
        return next.reduce(0) { $0 + perft(line + [$1.uci], depth - 1) }
    }

    @MainActor static func main() async throws {
        precondition(perft([], 3) == 8902)
        precondition(perft([], 4) == 197281)
        precondition(Position(["e2e5"]) == nil)
        let mate = position("f2f3 e7e5 g2g4 d8h4")
        precondition(mate.status == .mate && mate.san.last == "Qh4#")
        let castled = position("e2e4 e7e5 g1f3 b8c6 f1b5 a7a6 b5a4 g8f6 e1g1")
        precondition(castled.san.last == "O-O" && castled.board[5] == "R" && castled.board[6] == "K")
        let ep = position("e2e4 h7h6 e4e5 d7d5 e5d6")
        precondition(ep.san.last == "exd6" && ep.taken == ["p"] && ep.board[35] == ".")
        let promotion = "a2a4 h7h5 a4a5 h5h4 a5a6 h4h3 a6b7 h3g2"
        precondition(position(promotion).legal.filter { $0.from == 49 && $0.to == 56 }.count == 4)
        precondition(position(promotion + " b7a8n").board[56] == "N")
        precondition(position("g1f3 g8f6 f3g1 f6g8 g1f3 g8f6 f3g1 f6g8").status == .repeat)
        precondition(position("e2e3 a7a5 d1h5 a8a6 h5a5 h7h5 h2h4 a6h6 a5c7 f7f6 c7d7 e8f7 d7b7 d8d3 b7b8 d3h7 b8c8 f7g6 c8e6").status == .stalemate)
        print("✓ Perft(3/4), illegal move, mate, castling, en passant, promotion, repetition, stalemate")

        let path = CommandLine.arguments[1]
        precondition(Difficulty.allCases.map(\.name) == ["启蒙", "入门", "休闲", "进阶", "高手", "大师"])
        let originalLevels: [Difficulty] = [.first, .casual, .club, .expert, .master]
        for (raw, level) in originalLevels.enumerated() {
            let v1 = Data(#"{"solo":true,"level":\#(raw),"side":"白方","rotate":false}"#.utf8)
            let decoded = try JSONDecoder().decode(Options.self, from: v1)
            precondition(decoded.level == level)
        }
        let valid = position("e2e4").legal.map(\.uci)
        for level in Difficulty.allCases {
            let result = Bot.bestMove(position("e2e4"), level: level, path: path)!
            precondition(valid.contains(result))
            print("✓ Stockfish", level.name, result)
        }

        let forced = "f2f3 e7e5 g2g4"
        precondition(Bot.bestMove(position(forced), level: .master, path: path) == "d8h4")
        let trap = position(forced)
        precondition(trap.mates.map(\.uci) == ["d8h4"])
        let opportunity = position("e2e4 e7e5 g1f3 b8c6 f1c4 d7d6")
        precondition(opportunity.legal.contains(Move("f3e5")))
        precondition(!opportunity.quiet.contains(Move("f3e5")))
        precondition(!opportunity.quiet.contains(Move("c4f7")))
        for roll in 0..<15 {
            let chosen = Bot.practiceMove(trap, roll: roll) { "d8h4" }!
            precondition(chosen != "d8h4" && trap.legal.contains(Move(chosen)))
            let practice = Bot.practiceMove(opportunity, roll: roll) { "f3e5" }!
            precondition(opportunity.legal.contains(Move(practice)))
            if roll < 3 { precondition(practice == "f3e5") }
            if (3..<11).contains(roll) { precondition(opportunity.quiet.contains(Move(practice))) }
        }
        precondition(Bot.practiceMove(mate, search: { nil }) == nil)
        let check = position("e2e4 e7e5 d1h5 b8c6 h5e5")
        precondition(check.status == .check)
        for roll in 0..<15 {
            let move = Bot.practiceMove(check, roll: roll) { nil }!
            precondition(check.legal.contains(Move(move)))
        }
        print("✓ Old save mapping, all 15 starter choices, early mate protection, forced replies, master mate")
        let id = "ChessTest." + UUID().uuidString
        let store = UserDefaults(suiteName: id)!
        defer { store.removePersistentDomain(forName: id) }
        let oldSave = #"{"options":{"solo":true,"level":0,"side":"白方","rotate":false},"human":"白方","flipped":false,"plies":[{"uci":"e2e4","seconds":3}],"thinking":1}"#
        store.set(Data(oldSave.utf8), forKey: "match.v1")
        let game = Match(storage: store, networkPath: path)
        precondition(game.options.level == .first && game.line == ["e2e4"] && game.aiTurn)
        let starterSave = #"{"options":{"solo":true,"level":-1,"side":"黑方","rotate":false},"human":"黑方","flipped":true,"plies":[{"uci":"f2f3","seconds":1},{"uci":"e7e5","seconds":2},{"uci":"g2g4","seconds":3}],"thinking":0}"#
        store.set(Data(starterSave.utf8), forKey: "match.v1")
        let ready = Match(storage: store, networkPath: path)
        precondition(ready.canFinish)
        ready.requestHint()
        try await Task.sleep(for: .seconds(1))
        precondition(ready.hint?.uci == "d8h4")
        ready.move(from: 59, to: 31)
        precondition(ready.position.status == .mate && !ready.canFinish)
        print("✓ v1 match restored, starter mate reminder, hint and win")
        game.resume()
        game.new(Options(solo: false, rotate: true))
        game.tap(12)
        precondition(game.targets == [20, 28])
        game.tap(28)
        precondition(game.flipped && game.position.turn == .black)
        game.pause()
        let restored = Match(storage: store)
        precondition(restored.line == ["e2e4"] && restored.flipped)
        game.undo()
        precondition(!game.flipped && game.line.isEmpty)
        game.resume()
        for move in promotion.split(separator: " ").map({ Move(String($0)) }) {
            game.move(from: move.from, to: move.to)
        }
        game.move(from: 49, to: 56)
        precondition(game.choices.count == 4)
        game.promote("q")
        precondition(game.position.board[56] == "Q")
        game.new(Options(level: .first, side: .black))
        try await Task.sleep(for: .seconds(1))
        precondition(game.flipped && !game.canUndo && game.line.count == 1 && !game.aiTurn)
        let reply = game.position.legal.first!
        game.move(from: reply.from, to: reply.to)
        try await Task.sleep(for: .seconds(1))
        precondition(game.line.count == 3)
        game.undo()
        precondition(game.line.count == 1 && game.position.turn == .black)
        game.new(Options())
        game.move(from: 12, to: 28)
        game.undo()
        try await Task.sleep(for: .seconds(1))
        precondition(game.line.isEmpty)
        game.requestHint()
        try await Task.sleep(for: .seconds(3))
        precondition(game.hint != nil && game.line.isEmpty)
        game.new(Options(solo: false))
        for move in "f2f3 e7e5 g2g4 d8h4".split(separator: " ").map({ Move(String($0)) }) {
            game.move(from: move.from, to: move.to)
        }
        precondition(game.resultVisible && !game.playable && game.position.result == "黑方获胜")
        game.undo()
        precondition(!game.resultVisible && game.playable && game.line.count == 3)
        game.new(Options(level: .first, side: .black))
        game.pause()
        try await Task.sleep(for: .seconds(1))
        precondition(game.line.isEmpty)
        game.resume()
        try await Task.sleep(for: .seconds(1))
        precondition(game.line.count == 1)
        print("✓ Game over, undo mate, pause/resume during engine turn")
        print("✓ Two players, auto flip, save & resume, underpromotion choices, black AI opening, undo, stale search, hint")
        game.leave()
        try await variants(store, assets: URL(fileURLWithPath: path).deletingLastPathComponent())
    }

    @MainActor static func variants(_ store: UserDefaults, assets: URL) async throws {
        func board(_ line: String, _ variant: Variant = .gomoku) -> Position {
            Position(line.split(separator: " ").map(String.init), variant: variant)!
        }
        for kind in [Variant.xiangqi, .gomoku] {
            for width: CGFloat in [276, 361, 412, 765] {
                for rotated in [false, true] {
                    let g = GridGeometry(variant: kind, flipped: rotated, width: width)
                    for square in 0..<(g.cols * g.rows) {
                        let point = g.center(square)
                        precondition(g.index(point) == square)
                        precondition(g.index(CGPoint(x:point.x + g.step*0.47, y:point.y - g.step*0.47)) == square)
                        let opposite = GridGeometry(variant: kind, flipped: !rotated, width: width).center(square)
                        precondition(abs(point.x+opposite.x-width) < 0.001 && abs(point.y+opposite.y-g.height) < 0.001)
                    }
                    precondition(g.index(CGPoint(x: 0, y: 0)) == nil)
                }
            }
        }
        print("✓ Every intersection and flipped hit target on phone and tablet")
        let opening = board("", .xiangqi)
        precondition(opening.legal.count == 44 && opening.board[4] == "K" && opening.board[85] == "k")
        let replies = opening.legal.reduce(0) { $0 + Position([$1.uci], variant: .xiangqi)!.legal.count }
        precondition(replies == 1920)
        precondition(Position(["a0a9"], variant: .xiangqi) == nil)
        precondition(board("h2e2 h9g7", .xiangqi).san == ["炮二平五", "马8进7"])
        let repetition = board("b0c2 b9c7 c2b0 c7b9 b0c2 b9c7 c2b0 c7b9", .xiangqi)
        precondition(repetition.status == .draw)
        let cannon = board("h2h9", .xiangqi)
        precondition(cannon.taken == ["n"] && cannon.board[88] == "C")
        print("✓ Pikafish perft(1/2), blocked rook, notation and cannon capture")
        let empty = board("")
        precondition(empty.turn == .black && empty.legal.count == 225)
        for invalid in [["a1","a1"],["o16"],["p1"],["a0"],["a01"],["a"],[""],["a-1"]] {
            precondition(Position(invalid, variant: .gomoku) == nil)
        }
        for line in ["a1 a3 b1 b3 c1 c3 d1 d3 e1", "a1 b2 a2 b3 a3 b4 a4 b5 a5",
                     "a1 b1 b2 c1 c3 d1 d4 e1 e5", "o1 a2 n2 b2 m3 c2 l4 d2 k5",
                     "a1 a3 b1 b3 c1 c3 e1 d3 f1 g5 d1"] {
            let five = board(line)
            precondition(five.status == .five && five.legal.isEmpty && five.winning.count >= 5 && five.winner == .black)
            precondition(Position((line+" h9").split(separator: " ").map(String.init), variant: .gomoku) == nil)
        }
        precondition(board("a3 a1 c4 b1 e5 c1 g5 d1 g7 e1").result == "白方获胜")
        precondition(!board("m1 a6 n1 a7 o1 a8 a2 b6 b2").status.ended)
        precondition(board("h8 i8 h7 i7 h6 i6 h5 i5").mates.count == 2)
        print("✓ Gomoku four axes, edges, illegal cells, extra moves, overline and both winners")
        for kind in [Variant.xiangqi, .gomoku] {
            let path = assets.appendingPathComponent(kind.resource).path
            let start = kind == .xiangqi ? board("h2e2", kind) : board("h8")
            for level in Difficulty.allCases {
                let reply = Bot.bestMove(start, level: level, path: path)
                precondition(start.legal.contains { $0.uci == reply })
                print("✓", kind.engine, level.name, reply!)
            }
            if kind == .gomoku {
                let forced = board("h8 i8 h7 i7 h6 i6 h5 i5")
                let reply = Bot.bestMove(forced, level: .master, path: path)
                precondition(forced.mates.contains { $0.uci == reply })
                precondition(Bot.bestMove(empty, level: .first, path: path) == "h8")
            }
            let game = Match(variant: kind, storage: store, networkPath: path)
            precondition(game.position.turn == kind.first && game.human == kind.first)
            game.new(Options(solo: false, rotate: true))
            if kind == .xiangqi { game.tap(25); game.tap(22) } else { game.tap(112); game.tap(112) }
            precondition(game.line == (kind == .xiangqi ? ["h2e2"] : ["h8"]) && game.flipped)
            game.leave()
            let copy = Match(variant: kind, storage: store, networkPath: path)
            precondition(copy.line == game.line && copy.flipped)
            copy.undo()
            precondition(copy.line.isEmpty && !copy.flipped)
            copy.resume()
            copy.new(Options(level: .first, side: kind.first.opposite))
            try await Task.sleep(for: .seconds(2))
            precondition(copy.line.count == 1 && !copy.canUndo && copy.flipped)
            copy.requestHint()
            try await Task.sleep(for: .seconds(3))
            precondition(copy.hint != nil && copy.line.count == 1)
            copy.move(from: copy.hint!.from, to: copy.hint!.to)
            copy.undo()
            try await Task.sleep(for: .seconds(1))
            precondition(copy.line.count == 1)
            copy.leave()
            print("✓", kind.engine, "AI opening, two players, rotation, reload, hint, undo and stale reply")
        }
        for kind in Variant.allCases {
            let restored = Match(variant: kind, storage: store)
            precondition(restored.line.count == 1 && restored.position.variant == kind)
        }
        print("✓ Three independent save slots")
    }
}
