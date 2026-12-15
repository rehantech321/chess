# Modifications to stockfish 1.8.1

This is a local copy of the `stockfish` Flutter package (1.8.1, by Arjan Aswal),
which bundles the Stockfish chess engine (GPLv3, see LICENSE). It was changed to
make the app much smaller:

- **Only the small NNUE network (`nn-37f18f62d772.nnue`, 3.5 MB) is embedded.**
  The big network (`nn-c288c895ea92.nnue`, 109 MB) is no longer embedded. It
  made `libstockfish.so` about 114 MB for each CPU type.
- `android/CMakeLists.txt`: the big net is not fetched. The small net is
  downloaded on the first build into `android/` and checked against its
  SHA-256. Later builds reuse it offline. It is not stored in git.
- `ios/Stockfish/src/nnue/network.cpp`: the big net's embedded data is an empty
  placeholder.
- `ios/Stockfish/src/evaluate.cpp`: every position is evaluated with the small
  network, and the big-network re-evaluation was removed.
- `ios/Stockfish/src/engine.cpp`: the big network is not verified at startup,
  because verifying a network that is not loaded terminates the engine.

The engine is weaker at full strength (roughly 3000+ Elo instead of about 3600).
This app limits its strength with Skill Level anyway.

Stockfish is free software under the GNU GPL v3. If you distribute the app, you
must also make the source of this modified engine available.
