#!/bin/sh
# Host build of ViPERDSP + bridge test (Linux/macOS). Usage: tests/build.sh [clang target triple]
set -e
cd "$(dirname "$0")/.."
T=${1:+--target=$1}
FI="-include cstdint -include cstring -include cstddef -include cmath -include cstdlib"
OUT=build-test${1:+-$1}; mkdir -p $OUT
SRCS=$(sed -n '/set(VIPERDSP_SOURCES/,/)/p' ViPERDSP/CMakeLists.txt | grep -E '\.(c|cpp)$' | sed 's|^ *|ViPERDSP/|')
for f in $SRCS Engine/ViperBridge.cpp tests/bridge_test.cpp; do
  o=$OUT/$(echo $f | tr / _).o
  case $f in *.c) clang $T -O2 -c $f -o $o ;; *) clang++ $T -std=c++17 -O2 $FI -IViPERDSP -IViPERDSP/include -IEngine -c $f -o $o ;; esac &
done; wait
clang++ $T -fuse-ld=lld $OUT/*.o -o $OUT/bridge_test
echo $OUT/bridge_test
