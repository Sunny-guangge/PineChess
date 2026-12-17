# Run from the project root with make -f Tests/Makefile -j4
SF := Vendor/Stockfish/src
PF := Vendor/Pikafish/src
RF := Vendor/Rapfi/Rapfi
fish = $(filter-out $(1)/main.cpp,$(wildcard $(1)/*.cpp $(1)/nnue/*.cpp $(1)/nnue/features/*.cpp $(1)/syzygy/*.cpp $(1)/external/*/*.cpp))
RAPFI := $(wildcard $(RF)/core/*.cpp $(RF)/game/*.cpp $(RF)/search/*.cpp $(RF)/search/*/*.cpp $(RF)/database/*.cpp) $(addprefix $(RF)/,config.cpp internalConfig.cpp command/command.cpp eval/eval.cpp eval/evaluator.cpp eval/mix9svqnnue.cpp eval/mix10nnue.cpp)
SRC := $(call fish,$(SF)) $(call fish,$(PF)) $(RAPFI) $(wildcard Bridge/*.cpp)
C := $(wildcard $(RF)/external/lz4/src/*.c)
OBJ := $(patsubst %.cpp,.build/%.o,$(SRC)) $(patsubst %.c,.build/%.o,$(C))
FLAGS := -std=c++17 -O2 -DNDEBUG -DNNUE_EMBEDDING_OFF -DUSE_POPCNT -DUSE_NEON=8
INCLUDE := $(addprefix -I$(RF)/external/,simde/include cpptoml/include lz4/include)
.build/$(PF)/%.o .build/Bridge/Xiangqi.o: FLAGS += -DStockfish=Pikafish -DIS_64BIT
.build/$(RF)/%.o .build/Bridge/Gomoku.o: FLAGS += $(INCLUDE)
.build/libchess.a: $(OBJ)
	libtool -static -o $@ $^
.build/%.o: %.cpp
	@mkdir -p $(@D)
	clang++ $(FLAGS) -MMD -c $< -o $@
.build/%.o: %.c
	@mkdir -p $(@D)
	clang -O2 -DNDEBUG $(INCLUDE) -MMD -c $< -o $@
-include $(OBJ:.o=.d)
