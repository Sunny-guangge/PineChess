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
    }
}
