import Foundation

enum Variant: String, CaseIterable, Identifiable {
    case chess, xiangqi, gomoku
    var id: String { rawValue }
    var title: String {
        switch self {
        case .chess: return "国际象棋"
        case .xiangqi: return "中国象棋"
        case .gomoku: return "五子棋"
        }
    }
    var engine: String {
        switch self {
        case .chess: return "Stockfish"
        case .xiangqi: return "Pikafish"
        case .gomoku: return "Rapfi"
        }
    }
    var resource: String {
        switch self {
        case .chess: return Bot.network + ".nnue"
        case .xiangqi: return "pikafish.nnue"
        case .gomoku: return "mix9svqfreestyle_bsmix.bin.lz4"
        }
    }
    var rules: String {
        switch self {
        case .chess: return "白方先行。点选棋子再点目标格，或直接拖动。三次重复局面或达到五十回合规则时自动判和。"
        case .xiangqi: return "红方先行。点选或拖动棋子，马不蹩腿，象不越河，炮隔一子吃子。将死或困毙对方即可获胜。"
        case .gomoku: return "黑方先行。点交叉点落子，或按住滑动、松手确认。红点标记上一手。横、竖或斜向先连成五颗或更多棋子的一方获胜，双方均无禁手。"
        }
    }
    var saveKey: String { self == .chess ? "match.v1" : "match." + rawValue + ".v1" }
    var columns: Int { self == .chess ? 8 : self == .xiangqi ? 9 : 15 }
    var rows: Int { self == .xiangqi ? 10 : columns }
    var aspect: CGFloat { CGFloat(columns) / CGFloat(rows) }
    // Pikafish encodes the red pieces as WHITE. The old save format uses these same two values.
    var first: Side { self == .gomoku ? .black : .white }
    func name(_ side: Side) -> String { self == .xiangqi && side == .white ? "红方" : side.rawValue }
    var opening: String { name(first) + "先行" }
}

extension Character {
    var xiangqiName: String {
        let glyphs: [Character: String] = ["K":"帅","A":"仕","B":"相","N":"马","R":"车","C":"炮","P":"兵",
                                            "k":"将","a":"士","b":"象","n":"马","r":"车","c":"炮","p":"卒"]
        return glyphs[self] ?? ""
    }
}

// All boards use a bottom-left origin. Only the presentation changes on flip.
struct Gomoku {
    private(set) var board = Array(repeating: Character("."), count: 225)
    private(set) var winning = [Int]()
    private(set) var legal = [Move]()
    private(set) var quiet = [Move]()
    private(set) var mates = [Move]()

    init?(_ line: [String]) {
        guard line.count <= 225 else { return nil }
        for (i, text) in line.enumerated() {
            guard winning.isEmpty, let square = Self.index(text), board[square] == "." else { return nil }
            let piece: Character = i.isMultiple(of: 2) ? "o" : "O"
            board[square] = piece
            winning = chain(at: square, color: piece)
        }
        guard winning.isEmpty else { return }
        let next: Character = line.count.isMultiple(of: 2) ? "o" : "O"
        for n in board.indices where board[n] == "." {
            let move = Move(Move.square(n, .gomoku), variant: .gomoku)
            legal.append(move)
            if !chain(at: n, color: next).isEmpty {
                mates.append(move)
            } else if nearby(n) {
                quiet.append(move)
            }
        }
    }

    static func index(_ text: String) -> Int? {
        guard (2...3).contains(text.utf8.count), let first = text.utf8.first, (97...111).contains(first),
              let rank = Int(text.dropFirst()), (1...15).contains(rank) else { return nil }
        let index = (rank - 1) * 15 + Int(first) - 97
        return text == Move.square(index, .gomoku) ? index : nil
    }

    private func nearby(_ n: Int) -> Bool {
        let x = n % 15, y = n / 15
        for j in max(0,y-2)...min(14,y+2) {
            for i in max(0,x-2)...min(14,x+2) where board[j*15+i] != "." { return true }
        }
        return false
    }

    private func chain(at n: Int, color: Character) -> [Int] {
        for (dx, dy) in [(1,0),(0,1),(1,1),(1,-1)] {
            var line = [n]
            for sign in [-1, 1] {
                var x = n % 15 + sign*dx, y = n / 15 + sign*dy
                while (0..<15).contains(x) && (0..<15).contains(y) && board[15*y+x] == color {
                    if sign == 1 { line.append(15*y+x) } else { line.insert(15*y+x, at: 0) }
                    x += sign*dx
                    y += sign*dy
                }
            }
            if line.count >= 5 { return line }
        }
        return []
    }
}

struct GridGeometry {
    let variant: Variant
    let flipped: Bool
    let width: CGFloat
    var cols: Int { variant.columns }
    var rows: Int { variant.rows }
    var step: CGFloat { width / (CGFloat(cols) + (variant == .xiangqi ? 0.53 : 0.9)) }
    var height: CGFloat { width / variant.aspect }
    var left: CGFloat { (width-CGFloat(cols-1)*step)/2 }
    var top: CGFloat { (height-CGFloat(rows-1)*step)/2 }
    func point(_ x: Int, _ y: Int) -> CGPoint {
        CGPoint(x: left+CGFloat(x)*step, y: top+CGFloat(y)*step)
    }
    func cell(_ col: Int, _ row: Int) -> Int {
        flipped ? row * cols + cols-1-col : (rows-1-row)*cols + col
    }
    func center(_ square: Int) -> CGPoint {
        let i = cell(square % cols, square / cols)
        return point(i % cols, i / cols)
    }
    func index(_ p: CGPoint) -> Int? {
        let x = Int(((p.x-left)/step).rounded()), y = Int(((p.y-top)/step).rounded())
        return (0..<cols).contains(x) && (0..<rows).contains(y) ? cell(x,y) : nil
    }
}
