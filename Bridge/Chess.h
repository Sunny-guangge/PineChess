#ifndef PINE_CHESS_H
#define PINE_CHESS_H
#ifdef __cplusplus
extern "C" {
#endif
// Results live until the next call to the same function on the calling thread.
// Moves are space-separated long algebraic UCI moves.
const char *chess_position(const char *moves);
const char *chess_search(const char *network, const char *moves, int skill, int depth, int milliseconds);
#ifdef __cplusplus
}
#endif
#endif
