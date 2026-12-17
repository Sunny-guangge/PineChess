#ifndef PINE_CHESS_H
#define PINE_CHESS_H
#ifdef __cplusplus
extern "C" {
#endif
void chess_release(void);
void xiangqi_release(void);
void gomoku_release(void);
// Results live until the next call to the same function on the calling thread.
// Moves are space-separated long algebraic UCI moves.
const char *chess_position(const char *moves);
const char *chess_search(const char *network, const char *moves, int skill, int depth, int milliseconds);
const char *xiangqi_position(const char *moves);
const char *xiangqi_search(const char *network, const char *moves, int depth, int milliseconds);
// Freestyle 15x15. Positions are zero-based row * 15 + column, in play order.
int gomoku_search(const char *network, const int *moves, int count, int strength, int depth, int milliseconds);
#ifdef __cplusplus
}
#endif
#endif
