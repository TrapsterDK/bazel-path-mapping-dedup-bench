# Path mapped spawn deduplication without a cache

A/B benchmark for a Bazel change that deduplicates path mapped spawns
(`--experimental_output_paths=strip`) when no remote or disk cache is configured.

`//app` uses a protobuf message from C++. A minimal host gcc toolchain in `//toolchain` marks its
compiles with `supports-path-mapping`.

- multi-config build: protoc is built from source in the exec configuration, so protobuf, abseil
  and zlib are compiled in both the target and the exec configuration, with equal command lines
  after path mapping.
- single-config build: protoc is downloaded, so everything is compiled in the target configuration
  only and nothing can be deduplicated.

The `A/B` workflow builds Bazel at two commits, then builds `//app` from scratch with each, without
any cache, six times on separate runners, and prints the medians.
