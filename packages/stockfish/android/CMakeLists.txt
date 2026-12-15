cmake_minimum_required(VERSION 3.4.1)

# Enable 16KB page size support for Android (required for Google Play)
add_link_options(-Wl,-z,max-page-size=16384)
add_link_options(-Wl,-z,common-page-size=16384)

file(GLOB_RECURSE cppPaths "../ios/Stockfish/src/*.cpp")
add_library(
  stockfish
  SHARED
  ../ios/FlutterStockfish/ffi.cpp
  ${cppPaths}
)

if(ANDROID_ABI STREQUAL arm64-v8a)
  if (CMAKE_BUILD_TYPE STREQUAL "Debug")
    target_compile_options(stockfish PRIVATE -DUSE_PTHREADS -DIS_64BIT -DUSE_POPCNT -DUSE_NEON=8)
  else()
    target_compile_options(stockfish PRIVATE -fno-exceptions -DUSE_PTHREADS -DNDEBUG -O3 -DIS_64BIT -DUSE_POPCNT -DUSE_NEON=8)
  endif()
else()
  if (CMAKE_BUILD_TYPE STREQUAL "Debug")
    target_compile_options(stockfish PRIVATE -DUSE_PTHREADS)
  else()
    target_compile_options(stockfish PRIVATE -fno-exceptions -DUSE_PTHREADS -DNDEBUG -O3)
  endif()
endif()

# Offline Chess modification: only the small NNUE network (3.5 MB) is
# embedded. The big network (109 MB) made the library ~114 MB per ABI.
# The net is not kept in git (too large to push over a slow link): it is
# downloaded once into this folder, checked against its SHA-256, and reused
# by later (offline) builds.
set(SMALL_NET ${CMAKE_CURRENT_SOURCE_DIR}/nn-37f18f62d772.nnue)
set(SMALL_NET_SHA256 37f18f62d772f3107e1d6aaca3898c130c3c86f2ab63e6555fbbca20635a899d)
if(NOT EXISTS ${SMALL_NET})
  file(DOWNLOAD https://tests.stockfishchess.org/api/nn/nn-37f18f62d772.nnue ${SMALL_NET}
       EXPECTED_HASH SHA256=${SMALL_NET_SHA256} SHOW_PROGRESS)
endif()
file(COPY ${SMALL_NET} DESTINATION ${CMAKE_BINARY_DIR})
