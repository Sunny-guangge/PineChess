#include "Chess.h"
#include "../Vendor/Stockfish/src/attacks.h"
#include "../Vendor/Stockfish/src/engine.h"
#include "../Vendor/Stockfish/src/movegen.h"
#include "../Vendor/Stockfish/src/uci.h"
#include <mutex>
#include <sstream>

namespace {
using namespace Stockfish;
using std::string;
std::mutex engineLock;
std::unique_ptr<Engine> engine;

void initialize() {
    static std::once_flag flag;
    std::call_once(flag, [] {
        Attacks::init();
        Position::init();
    });
}

constexpr char pieces[] = ".PNBRQK..pnbrqk";

// Build SAN before playing the move. Only legal alternatives count for disambiguation.
string notation(const Position& pos, Move m) {
    if (m.type_of() == CASTLING)
        return m.to_sq() > m.from_sq() ? "O-O" : "O-O-O";
    string san;
    auto from = m.from_sq();
    auto type = type_of(pos.piece_on(from));
    auto source = UCIEngine::square(from);
    if (type == PAWN) {
        if (pos.capture(m)) san += source[0];
    } else {
        san += pieces[type];
        bool ambiguous = false, sameFile = false, sameRank = false;
        for (Move other : MoveList<LEGAL>(pos)) {
            if (other == m || other.to_sq() != m.to_sq() ||
                pos.piece_on(other.from_sq()) != pos.piece_on(from)) continue;
            ambiguous = true;
            sameFile |= file_of(from) == file_of(other.from_sq());
            sameRank |= rank_of(from) == rank_of(other.from_sq());
        }
        if (ambiguous) {
            if (!sameFile || sameRank) san += source[0];
            if (sameFile) san += source[1];
        }
    }
    if (pos.capture(m)) san += 'x';
    san += UCIEngine::square(m.to_sq());
    if (m.type_of() == PROMOTION) {
        san += '=';
        san += pieces[m.promotion_type()];
    }
    return san;
}

bool insufficient(const Position& p) {
    if (p.pieces(PAWN, ROOK, QUEEN)) return false;
    if (!more_than_one(p.pieces(BISHOP, KNIGHT))) return true;
    constexpr Bitboard dark = 0xAA55AA55AA55AA55ULL;
    const auto bishops = p.pieces(BISHOP);
    return !p.pieces(KNIGHT) && (!(bishops & dark) || !(bishops & ~dark));
}
}

const char* chess_position(const char* moves) {
    initialize();
    Position p;
    std::deque<StateInfo> states(1);
    p.set(StartFEN, false, &states.back());
    std::istringstream input(moves);
    string text, history, taken;
    while (input >> text) {
        Move m = UCIEngine::to_move(p, text);
        if (m == Move::none()) return nullptr;
        if (p.capture(m)) {
            taken += m.type_of() == EN_PASSANT ? (p.side_to_move() == WHITE ? 'p' : 'P')
                                               : pieces[p.piece_on(m.to_sq())];
        }
        if (!history.empty()) history += ' ';
        history += notation(p, m);
        states.emplace_back();
        p.do_move(m, states.back());
        if (p.checkers()) history += MoveList<LEGAL>(p).size() ? '+' : '#';
    }

    MoveList<LEGAL> legal(p);
    string status = p.checkers() ? "check" : "play";
    if (!legal.size()) status = p.checkers() ? "mate" : "stalemate";
    else if (insufficient(p)) status = "material";
    else if (p.is_repetition(0)) status = "repeat";
    else if (p.rule50_count() >= 100) status = "fifty";

    thread_local string result;
    result.clear();
    for (int i = 0; i < 64; ++i) result += pieces[p.piece_on(Square(i))];
    result += "|" + status + "|" + history + "|" + taken + "|";
    // One flag per legal move. The practice player can miss tactics without
    // having to duplicate Stockfish's rules for check, captures or promotions.
    string flags;
    for (Move m : legal) {
        result += UCIEngine::move(m) + " ";
        if (p.gives_check(m)) {
            StateInfo next;
            p.do_move(m, next);
            flags += MoveList<LEGAL>(p).size() ? '+' : '#';
            p.undo_move(m);
        } else {
            flags += p.capture(m) || m.type_of() == PROMOTION ? 'x' : '.';
        }
    }
    result += "|" + flags;
    return result.c_str();
}

const char* chess_search(const char* network, const char* moves, int skill, int depth, int milliseconds) {
    initialize();
    std::lock_guard<std::mutex> guard(engineLock);
    // Stockfish looks for its default NNUE file next to the given executable path.
    if (!engine) {
        if (!std::filesystem::is_regular_file(network)) return nullptr;
        engine = std::make_unique<Engine>(std::filesystem::path(network));
        engine->set_on_start([] {});
        engine->set_on_iter([](const auto&) {});
        engine->set_on_update_full([](const auto&) {});
        engine->set_on_update_no_moves([](const auto&) {});
        engine->set_on_verify_network([](auto) {});
        engine->get_options().add_info_listener([](auto) {});
    }
    if (!engine->network_ready()) return nullptr;
    std::istringstream input(moves);
    std::vector<string> line;
    for (string m; input >> m;) line.push_back(m);
    if (engine->set_position(StartFEN, line)) return nullptr;
    std::istringstream options("name Skill Level value " + std::to_string(skill));
    engine->get_options().setoption(options);
    // A hint at full strength must not give the next beginner search a deep cache.
    engine->search_clear();
    string best;
    engine->set_on_bestmove([&best](auto move, auto) { best = move; });
    Search::LimitsType limits;
    limits.depth = depth;
    limits.movetime = milliseconds;
    limits.startTime = now();
    engine->go(limits);
    engine->wait_for_search_finished();
    engine->set_on_bestmove([](auto, auto) {});
    thread_local string result;
    result = best;
    return result.c_str();
}

void chess_release() {
    std::lock_guard<std::mutex> guard(engineLock);
    engine.reset();
}
