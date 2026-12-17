#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
make -s -j4 -f Tests/Makefile
swiftc -module-cache-path .build/cache -import-objc-header Bridge/Chess.h Game/Variant.swift Game/Match.swift Tests/Rules.swift .build/libchess.a -lc++ -o .build/rules
.build/rules "$PWD"/Assets/nn-1a298aa575a0.nnue
