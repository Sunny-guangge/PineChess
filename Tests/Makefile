# Run from the project root with make -f Tests/Makefile -j4
SF := Vendor/Stockfish/src
SRC := $(filter-out $(SF)/main.cpp,$(wildcard $(SF)/*.cpp $(SF)/nnue/*.cpp $(SF)/nnue/features/*.cpp $(SF)/syzygy/*.cpp)) Bridge/Chess.cpp
OBJ := $(patsubst %.cpp,.build/%.o,$(SRC))
FLAGS := -std=c++17 -O2 -DNDEBUG -DNNUE_EMBEDDING_OFF -DUSE_POPCNT -DUSE_NEON=8
.build/libchess.a: $(OBJ)
	libtool -static -o $@ $^
.build/%.o: %.cpp
	@mkdir -p $(@D)
	clang++ $(FLAGS) -MMD -c $< -o $@
-include $(OBJ:.o=.d)
