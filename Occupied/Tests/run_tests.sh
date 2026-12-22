#!/usr/bin/env bash
# Builds and runs the tests that do not need Unreal.
# Same restrictions as Unreal: no exceptions, no RTTI, hidden variables are errors.
set -euo pipefail
Root="$(cd "$(dirname "$0")/.." && pwd)"
Out="${OCC_TEST_OUT:-$Root/Intermediate/Tests}"
mkdir -p "$Out"
"${CXX:-g++}" -std=c++20 -g -fno-rtti -fno-exceptions -fsanitize=address,undefined \
	-Wall -Wextra -Wshadow -Wconversion -Wpedantic -Werror \
	-DOCC_PROJECT_DIR="\"$Root\"" -I"$Root/Source/Occupied" \
	"$Root"/Source/Occupied/Rules/*.cpp "$Root"/Tests/OccTests.cpp -o "$Out/occ_tests"
"$Out/occ_tests"
