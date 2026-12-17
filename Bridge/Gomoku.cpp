#include "Chess.h"
#include "../Vendor/Rapfi/Rapfi/command/command.h"
#include "../Vendor/Rapfi/Rapfi/game/board.h"
#include "../Vendor/Rapfi/Rapfi/search/searchthread.h"
#include <cstdlib>
#include <filesystem>
#include <mutex>
#include <pthread.h>
#include <sstream>

namespace {
std::mutex engineLock;
bool ready = false;
struct Request {
    const char* network;
    const int* moves;
    int count, strength, depth, ms, result = -1;
};

bool setup(const std::filesystem::path& weights) {
    if (!std::filesystem::is_regular_file(weights) ||
        !std::filesystem::is_regular_file(weights.parent_path() / "model210901.bin")) return false;
    Command::CommandLine::binaryDirectory = weights.parent_path();
    std::istringstream config(R"(
[general]
message_mode = "none"
default_thread_num = 1
default_tt_size_kb = 8192
[model]
binary_file = "model210901.bin"
[model.evaluator]
type = "mix9svq"
[[model.evaluator.weights]]
weight_file = "mix9svqfreestyle_bsmix.bin.lz4"
[search]
aspiration_window = true
num_iteration_after_mate = 0
num_iteration_after_singular_root = 0
)");
    if (!Config::loadConfig(config)) return false;
    Search::Threads.setNumThreads(1);
    return true;
}

int best(const Request& request) {
    std::lock_guard<std::mutex> guard(engineLock);
    if (!ready) ready = setup(request.network);
    if (!ready) return -1;
    auto board = std::make_unique<Board>(15);
    board->newGame(Rule::FREESTYLE);
    for (int i = 0; i < request.count; ++i) {
        const int n = request.moves[i];
        if (n < 0 || n >= 225) return -1;
        Pos p(n % 15, n / 15);
        if (!board->isEmpty(p)) return -1;
        board->move(Rule::FREESTYLE, p);
    }
    auto& pool = Search::Threads;
    Search::SearchOptions options;
    options.rule = {Rule::FREESTYLE, GameRule::FREEOPEN};
    options.disableOpeningQuery = true;
    options.strengthLevel = request.strength;
    options.maxDepth = request.depth;
    options.setTimeControl(request.ms, 0);
    pool.clear(true);
    pool.startThinking(*board, options, false);
    pool.waitForIdle();
    // The evaluator owns references into a lazily constructed weight cache.
    // Release it before that cache is destroyed on normal process exit.
    static const int cleanup = std::atexit(gomoku_release);
    auto move = pool.main()->bestMove;
    // Do not silently substitute the classical evaluator when NNUE failed.
    if (!pool.main()->evaluator || !board->isInBoard(move) || !board->isEmpty(move)) return -1;
    return move.y() * 15 + move.x();
}
}

// Dispatch workers on iOS have small stacks. Run Rapfi synchronously on one
// explicitly sized search stack, then return ownership of the input to Swift.
int gomoku_search(const char* network, const int* moves, int count, int strength, int depth, int ms) {
    if (count < 0 || count >= 225 || (count && !moves)) return -1;
    Request request {network, moves, count, strength, depth, ms};
    pthread_t thread;
    pthread_attr_t attr;
    pthread_attr_init(&attr);
    pthread_attr_setstacksize(&attr, 8 * 1024 * 1024);
    int error = pthread_create(&thread, &attr, [](void* ptr) -> void* {
        auto& input = *static_cast<Request*>(ptr);
        try { input.result = best(input); } catch (...) { input.result = -1; }
        return nullptr;
    }, &request);
    pthread_attr_destroy(&attr);
    if (error) return -1;
    pthread_join(thread, nullptr);
    return request.result;
}

void gomoku_release() {
    std::lock_guard<std::mutex> guard(engineLock);
    if (ready) Search::Threads.setNumThreads(0);
    ready = false;
}
