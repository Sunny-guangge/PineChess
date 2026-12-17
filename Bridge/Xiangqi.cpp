#include "Chess.h"
#include "../Vendor/Pikafish/src/attacks.h"
#include "../Vendor/Pikafish/src/engine.h"
#include "../Vendor/Pikafish/src/movegen.h"
#include "../Vendor/Pikafish/src/uci.h"
#include <mutex>
#include <sstream>

// This translation unit and the Pikafish sources use -DStockfish=Pikafish.
namespace {
using namespace Pikafish;
using std::string;
std::mutex engineLock;
std::unique_ptr<Engine> engine;

void initialize() {
    static std::once_flag once;
    std::call_once(once, [] { Attacks::init(); Position::init(); });
}
constexpr char pieces[] = ".RACPNBK.racpnbk";

string notation(const Position& pos, Move m) {
    const bool red = pos.side_to_move() == WHITE;
    const auto from = m.from_sq(), to = m.to_sq();
    const Piece pc = pos.piece_on(from);
    static const char* names[] = {"","车","仕","炮","兵","马","相","帅","","车","士","炮","卒","马","象","将"};
    static const char* numerals[] = {"","一","二","三","四","五","六","七","八","九"};
    auto number = [red](int i) -> string { return red ? string(numerals[i]) : std::to_string(i); };
    auto file = [&](Square s) { return number(red ? 9 - int(file_of(s)) : int(file_of(s)) + 1); };
    const int delta = (red ? 1 : -1) * (int(rank_of(to)) - int(rank_of(from)));
    int ahead = 0, behind = 0;
    for (int i = int(file_of(from)); i < 90; i += 9) {
        if (i == int(from) || pos.piece_on(Square(i)) != pc) continue;
        ((i > int(from)) == red ? ahead : behind)++;
    }
    string san = string(names[pc]) + file(from);
    if (ahead + behind && type_of(pc) != BISHOP && type_of(pc) != ADVISOR) {
        const string prefix = !ahead ? "前" : !behind ? "后" : ahead + behind == 2 ? "中" : number(ahead + 1);
        san = prefix + names[pc];
    }
    san += delta > 0 ? "进" : delta < 0 ? "退" : "平";
    return san + (file_of(from) == file_of(to) ? number(std::abs(delta)) : file(to));
}
}

const char* xiangqi_position(const char* moves) {
    initialize();
    auto board = std::make_unique<Position>();
    auto& p = *board;
    std::deque<StateInfo> states(1);
    p.set(StartFEN, &states.back());
    std::istringstream input(moves);
    string text, history, taken;
    while (input >> text) {
        Move m = UCIEngine::to_move(p, text);
        if (m == Move::none()) return nullptr;
        if (p.capture(m)) taken += pieces[p.piece_on(m.to_sq())];
        if (!history.empty()) history += ' ';
        history += notation(p, m);
        states.emplace_back();
        p.do_move(m, states.back());
    }

    MoveList<LEGAL> legal(p);
    string status = p.checkers() ? "check" : "play";
    Value verdict = VALUE_DRAW;
    if (!legal.size()) status = p.checkers() ? "mate" : "blocked";
    else if (p.rule_judge(verdict)) {
        if (verdict != VALUE_DRAW) status = verdict > VALUE_DRAW ? "ruleWin" : "ruleLoss";
        else if (p.rule60_count() >= 120) status = "sixty";
        else status = "draw";
    }
    thread_local string result;
    result.clear();
    for (int i=0; i<90; i++) result += pieces[p.piece_on(Square(i))];
    result += "|" + status + "|" + history + "|" + taken + "|";
    string flags;
    for (Move m : legal) {
        result += UCIEngine::move(m) + " ";
        if (p.gives_check(m)) {
            StateInfo next;
            p.do_move(m, next);
            flags += MoveList<LEGAL>(p).size() ? '+' : '#';
            p.undo_move(m);
        } else flags += p.capture(m) ? 'x' : '.';
    }
    result += "|" + flags;
    return result.c_str();
}

const char* xiangqi_search(const char* network, const char* moves, int depth, int milliseconds) {
    initialize();
    std::lock_guard<std::mutex> guard(engineLock);
    // Pikafish looks for its default NNUE file next to the given executable path.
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

void xiangqi_release() {
    std::lock_guard<std::mutex> guard(engineLock);
    engine.reset();
}
