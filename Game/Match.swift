import Foundation
import Observation
#if os(iOS)
import UIKit
import AudioToolbox
#endif

enum Side: String, Codable, CaseIterable {
    case white = "白方", black = "黑方"
    var opposite: Side { self == .white ? .black : .white }
}

enum Difficulty: Int, Codable, CaseIterable {
    // The original five raw values belong to saved games. Keep them stable.
    case starter = -1, first = 0, casual, club, expert, master
    var name: String {
        switch self {
        case .starter: return "启蒙"
        case .first: return "入门"
        case .casual: return "休闲"
        case .club: return "进阶"
        case .expert: return "高手"
        case .master: return "大师"
        }
    }
    var limits: (skill: Int32, depth: Int32, time: Int32) {
        switch self {
        case .starter, .first: return (0, 1, 80)
        case .casual: return (3, 4, 180)
        case .club: return (8, 8, 400)
        case .expert: return (14, 14, 850)
        case .master: return (20, 22, 1800)
        }
    }
}

struct Options: Codable {
    var solo = true
    var level = Difficulty.starter
    var side: Side? = .white
    var rotate = false
}

struct Ply: Codable {
    let uci: String
    let seconds: TimeInterval
}

private struct Save: Codable {
    var options = Options()
    var human = Side.white
    var flipped = false
    var plies = [Ply]()
    var thinking: TimeInterval = 0
}

struct Move: Hashable {
    let uci: String
    let from, to: Int
    var promotion: Character? { uci.count == 5 ? uci.last : nil }

    init(_ text: String) {
        self.init(text, variant: .chess)
    }

    init(_ text: String, variant: Variant) {
        uci = text
        if variant == .gomoku {
            from = Gomoku.index(text) ?? -1
            to = from
        } else {
            let bytes = Array(text.utf8)
            let zero = variant == .xiangqi ? 48 : 49
            from = Int(bytes[0]) - 97 + variant.columns * (Int(bytes[1]) - zero)
            to = Int(bytes[2]) - 97 + variant.columns * (Int(bytes[3]) - zero)
        }
    }

    static func square(_ index: Int, _ variant: Variant = .chess) -> String {
        String(UnicodeScalar(97 + index % variant.columns)!) + String(index / variant.columns + (variant == .xiangqi ? 0 : 1))
    }
}

extension Character {
    var side: Side? { self == "." ? nil : (isUppercase ? .white : .black) }
    var localized: String {
        ["p": "兵", "r": "车", "n": "马", "b": "象", "q": "后", "k": "王"][lowercased()] ?? "空格"
    }
}

struct Position {
    enum Status: String {
        case play, check, mate, stalemate, material, `repeat`, fifty, blocked, ruleWin, ruleLoss, sixty, draw, five, full
        var ended: Bool { self != .play && self != .check }
        var reason: String {
            switch self {
            case .mate: return "将死"
            case .blocked: return "困毙"
            case .ruleWin, .ruleLoss: return "长将或长捉判负"
            case .sixty: return "六十回合规则"
            case .draw: return "象棋规则判和"
            case .five: return "五子连珠"
            case .full: return "棋盘已满"
            case .stalemate: return "无子可动"
            case .material: return "子力不足"
            case .repeat: return "三次重复局面"
            case .fifty: return "五十回合规则"
            case .check: return "将军"
            default: return ""
            }
        }
    }
    let variant: Variant
    let winning: [Int]
    let board: [Character]
    let status: Status
    let uciLine: String
    let san: [String]
    let taken: [Character]
    let legal: [Move]
    let quiet: [Move]
    let mates: [Move]
    let last: Move?
    struct Token: Identifiable {
        let id, square: Int
        let piece: Character
    }
    let tokens: [Token]
    var turn: Side { san.count.isMultiple(of: 2) ? variant.first : variant.first.opposite }
    var winner: Side? {
        switch status {
        case .mate, .blocked, .ruleLoss, .five: return turn.opposite
        case .ruleWin: return turn
        default: return nil
        }
    }
    var result: String { winner.map { variant.name($0) + "获胜" } ?? "和棋" }
    var checked: Int? {
        guard status == .check || status == .mate else { return nil }
        return board.firstIndex(of: turn == .white ? "K" : "k")
    }

    // Replaying the history also restores en passant, castling and repetition state.
    init?(_ line: [String], variant: Variant = .chess) {
        self.variant = variant
        uciLine = line.joined(separator: " ")
        if variant == .gomoku {
            guard let state = Gomoku(line) else { return nil }
            board = state.board
            winning = state.winning
            status = !winning.isEmpty ? .five : line.count == 225 ? .full : .play
            san = line.map { $0.uppercased() }
            taken = []
            legal = state.legal
            quiet = state.quiet
            mates = state.mates
            last = line.last.map { Move($0, variant: variant) }
            tokens = board.enumerated().compactMap { i, c in c == "." ? nil : Token(id: i, square: i, piece: c) }
            return
        }
        winning = []
        guard line.allSatisfy({ !$0.isEmpty && $0.utf8.count == $0.count && $0.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) } }),
              let ptr = variant == .chess ? chess_position(uciLine) : xiangqi_position(uciLine) else { return nil }
        let fields = String(cString: ptr).components(separatedBy: "|")
        guard fields.count == 6, fields[0].count == variant.columns * variant.rows,
              let state = Status(rawValue: fields[1]) else { return nil }
        board = Array(fields[0])
        status = state
        san = fields[2].split(separator: " ").map(String.init)
        guard san.count == line.count else { return nil }
        taken = Array(fields[3])
        legal = fields[4].split(separator: " ").map { Move(String($0), variant: variant) }
        guard fields[5].count == legal.count else { return nil }
        quiet = zip(legal, fields[5]).compactMap { $1 == "." ? $0 : nil }
        mates = zip(legal, fields[5]).compactMap { $1 == "#" ? $0 : nil }
        last = line.last.map { Move($0, variant: variant) }

        // Stable identities for a moving piece, including the rook in castling.
        var ids = Array(board.indices)
        for (i, uci) in line.enumerated() {
            let move = Move(uci, variant: variant)
            ids.swapAt(move.from, move.to)
            if san[i].hasPrefix("O-O") {
                let rank = move.from - 4
                let short = move.to > move.from
                ids.swapAt(rank + (short ? 7 : 0), rank + (short ? 5 : 3))
            }
        }
        tokens = board.enumerated().compactMap { index, piece in
            piece == "." ? nil : Token(id: ids[index], square: index, piece: piece)
        }
    }
}

enum Bot {
    static let network = "nn-1a298aa575a0"
    static func bestMove(_ position: Position, level: Difficulty, path: String) -> String? {
        guard !position.status.ended else { return nil }
        func search() -> String? {
            let limit = level.limits
            let raw: UnsafePointer<CChar>?
            switch position.variant {
            case .chess:
                raw = chess_search(path, position.uciLine, limit.skill, limit.depth, limit.time)
            case .xiangqi:
                raw = xiangqi_search(path, position.uciLine, limit.depth, limit.time)
            case .gomoku:
                let cells = position.san.map { Int32(Gomoku.index($0.lowercased())!) }
                let n = cells.withUnsafeBufferPointer {
                    gomoku_search(path, $0.baseAddress, Int32($0.count), limit.skill * 5, max(2, limit.depth), limit.time)
                }
                return (0..<225).contains(n) ? Move.square(Int(n), .gomoku) : nil
            }
            guard let raw else { return nil }
            return String(cString: raw)
        }
        if position.variant == .gomoku && position.san.isEmpty { return search() }
        return level == .starter ? practiceMove(position, search: search) : search()
    }

    // 3/15 shallow engine search, 8/15 quiet moves and 4/15 free choice.
    // Protect against early traps only if a legal alternative exists.
    static func practiceMove(_ p: Position, roll: Int = Int.random(in: 0..<15),
                             search: () -> String?) -> String? {
        guard !p.status.ended else { return nil }
        let early = p.san.count < 20 && !p.mates.isEmpty && p.legal.count > p.mates.count
        let pool = early ? p.legal.filter { !p.mates.contains($0) } : p.legal
        if roll < 3, let reply = search(), pool.contains(where: { $0.uci == reply }) {
            return reply
        }
        if roll < 11, let quiet = p.quiet.randomElement() { return quiet.uci }
        return pool.randomElement()?.uci
    }
}

@MainActor @Observable
final class Match {
    private var saved: Save
    private(set) var position: Position
    private(set) var selected: Int?
    private(set) var hint: Move?
    private(set) var findingHint = false
    private(set) var choices = [Move]()
    var resultVisible = false
    var engineError = false
    private var started: Date?
    private var active = false
    private var ticket = UUID()
    private let storage: UserDefaults
    let variant: Variant
    private let networkPath: String?
    private static let worker = DispatchQueue(label: "pinechess.engines", qos: .userInitiated)

    init(variant: Variant = .chess, storage: UserDefaults = .standard, networkPath: String? = nil) {
        self.variant = variant
        self.storage = storage
        self.networkPath = networkPath ?? Bundle.main.path(forResource: variant.resource, ofType: nil)
        if let data = storage.data(forKey: variant.saveKey),
           let game = try? JSONDecoder().decode(Save.self, from: data),
           let current = Position(game.plies.map(\.uci), variant: variant) {
            saved = game
            position = current
        } else {
            saved = Save(options: Options(side: variant.first), human: variant.first)
            position = Position([], variant: variant)!
        }
    }

    func leave() {
        pause()
        let kind = variant
        Self.worker.async {
            switch kind {
            case .chess: chess_release()
            case .xiangqi: xiangqi_release()
            case .gomoku: gomoku_release()
            }
        }
    }

    var bottom: Side { flipped ? variant.first.opposite : variant.first }
    var continuation: String? {
        guard !line.isEmpty else { return nil }
        if position.status.ended { return position.result }
        let mode = options.solo ? options.level.name : "双人"
        return mode + " · 第" + String(line.count / 2 + 1) + "回合"
    }
    var suggestion: String {
        guard let hint else { return "" }
        if variant == .gomoku { return "建议落子  " + hint.uci.uppercased() }
        if variant == .xiangqi { return "建议走法  " + (Position(line + [hint.uci], variant: variant)?.san.last ?? hint.uci) }
        return "建议走法  " + Move.square(hint.from) + " → " + Move.square(hint.to)
    }

    var options: Options { saved.options }
    var human: Side { saved.human }
    var flipped: Bool { saved.flipped }
    var line: [String] { saved.plies.map(\.uci) }
    var aiTurn: Bool { options.solo && position.turn != human && !position.status.ended }
    var playable: Bool { !aiTurn && !position.status.ended && choices.isEmpty }
    var canFinish: Bool { options.solo && options.level == .starter && playable && !position.mates.isEmpty }
    var canUndo: Bool {
        saved.plies.count > (options.solo && human != variant.first ? 1 : 0)
    }
    var targets: Set<Int> {
        Set(position.legal.filter { $0.from == selected }.map(\.to))
    }

    func name(_ side: Side) -> String {
        if options.solo { return side == human ? "我" : variant.engine }
        return side == variant.first ? "玩家一" : "玩家二"
    }

    func elapsed(_ side: Side, at date: Date) -> Int {
        var seconds = 0.0
        for (i, ply) in saved.plies.enumerated() where i % 2 == (side == variant.first ? 0 : 1) {
            seconds += ply.seconds
        }
        if side == position.turn {
            seconds += saved.thinking + max(0, date.timeIntervalSince(started ?? date))
        }
        return Int(seconds)
    }

    func resume() {
        guard !active else { return }
        active = true
        beginTurn()
    }

    func pause() {
        active = false
        stopSearch()
        if let started { saved.thinking += max(0, -started.timeIntervalSinceNow) }
        started = nil
        persist()
    }

    func new(_ options: Options) {
        clearSelection()
        resultVisible = false
        let color = options.side ?? (Bool.random() ? .white : .black)
        saved = Save(options: options, human: color, flipped: options.solo && color != variant.first)
        position = Position([], variant: variant)!
        beginTurn()
    }

    func flip() {
        saved.flipped.toggle()
        persist()
    }

    func undo() {
        guard canUndo else { return }
        clearSelection()
        resultVisible = false
        repeat {
            saved.plies.removeLast()
        } while options.solo && !saved.plies.isEmpty &&
            (saved.plies.count.isMultiple(of: 2) ? variant.first : variant.first.opposite) != human
        saved.thinking = 0
        position = Position(line, variant: variant)!
        if !options.solo && options.rotate { saved.flipped = position.turn != variant.first }
        beginTurn()
    }

    func tap(_ square: Int) {
        guard playable else { return }
        guard position.board.indices.contains(square) else { return }
        if variant == .gomoku { move(from: square, to: square); return }
        if let selected, targets.contains(square) { move(from: selected, to: square); return }
        hint = nil
        self.selected = square != selected && position.board[square].side == position.turn ? square : nil
    }

    func move(from: Int, to: Int) {
        guard playable else { return }
        let matches = position.legal.filter { $0.from == from && $0.to == to }
        if matches.count > 1 { choices = matches }
        else if let only = matches.first { play(only) }
    }

    func promote(_ piece: Character) {
        if let choice = choices.first(where: { $0.promotion == piece }) { play(choice) }
    }

    func clearSelection() {
        selected = nil
        choices = []
        hint = nil
    }

    func requestHint() {
        guard playable, !findingHint else { return }
        if hint != nil { clearSelection(); return }
        findingHint = true
        search(forHint: true)
    }

    func retry() { search(forHint: !aiTurn) }

    private func play(_ move: Move) {
        guard position.legal.contains(move),
              let next = Position(line + [move.uci], variant: variant) else { return }
        let elapsed = saved.thinking + max(0, -(started ?? Date()).timeIntervalSinceNow)
        saved.plies.append(Ply(uci: move.uci, seconds: elapsed))
        saved.thinking = 0
        clearSelection()
        position = next
        if !options.solo && options.rotate { saved.flipped = position.turn != variant.first }
        #if os(iOS)
        if storage.object(forKey: "haptics") as? Bool ?? true {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        if storage.bool(forKey: "sound") { AudioServicesPlaySystemSound(1104) }
        #endif
        resultVisible = next.status.ended
        beginTurn()
    }

    private func beginTurn() {
        stopSearch()
        persist()
        started = nil
        guard active, !position.status.ended else { return }
        started = Date()
        if aiTurn { search(forHint: false) }
    }

    private func stopSearch() {
        ticket = UUID()
        findingHint = false
        engineError = false
    }

    private func search(forHint: Bool) {
        let id = UUID()
        ticket = id
        findingHint = forHint
        let level: Difficulty = forHint ? .master : options.level
        let current = position
        let path = networkPath
        Self.worker.async { [weak self] in
            let reply = path.flatMap { Bot.bestMove(current, level: level, path: $0) }
            DispatchQueue.main.asyncAfter(deadline: .now() + (forHint ? 0 : 0.32)) { [weak self] in
                guard let self, self.ticket == id else { return }
                self.findingHint = false
                guard let move = self.position.legal.first(where: { $0.uci == reply }) else {
                    self.engineError = true
                    return
                }
                if forHint {
                    self.selected = self.variant == .gomoku ? nil : move.from
                    self.hint = move
                } else {
                    self.play(move)
                }
            }
        }
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(saved) { storage.set(data, forKey: variant.saveKey) }
    }
}
