#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
make -s -j4 -f Tests/Makefile
swiftc -module-cache-path .build/cache -import-objc-header Bridge/Chess.h Game/*.swift Tools/Preview.swift .build/libchess.a -lc++ -o .build/preview
.build/preview
