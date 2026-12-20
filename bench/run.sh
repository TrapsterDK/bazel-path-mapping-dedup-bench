#!/usr/bin/env bash
# Builds //app once from scratch without any cache and writes its build event protocol file.
#
# Usage: bench/run.sh <bazel binary> <variant> <scenario> <output dir>
#   scenario "multi":  protoc is built from source in the exec configuration, so protobuf, abseil
#                      and zlib are compiled in both the target and the exec configuration.
#   scenario "single": protoc is downloaded, so everything is compiled in the target
#                      configuration only.
set -euo pipefail

bazel_bin=$1
variant=$2
scenario=$3
out_dir=$4

case "$scenario" in
  multi) flags=(--@protobuf//bazel/flags:prefer_prebuilt_protoc=false) ;;
  single) flags=(--@protobuf//bazel/flags:prefer_prebuilt_protoc=true) ;;
  *) echo "unknown scenario: $scenario" >&2; exit 1 ;;
esac

startup=(--nohome_rc --nosystem_rc --output_base="$RUNNER_TEMP/output-base-$variant-$scenario")
# The repository cache, and with it the repository contents cache, is shared by all builds so
# that they don't download or extract external repositories. It caches no actions.
common=(--repository_cache="$RUNNER_TEMP/repository-cache" "${flags[@]}")

if [[ "${WARM_UP:-0}" == 1 ]]; then
  "$bazel_bin" "${startup[@]}" build "${common[@]}" --nobuild //app
else
  "$bazel_bin" "${startup[@]}" build "${common[@]}" \
    --build_event_json_file="$out_dir/$variant-$scenario.json" //app
fi
"$bazel_bin" "${startup[@]}" shutdown
rm -rf "$RUNNER_TEMP/output-base-$variant-$scenario"
