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

# Prints the CPU time spent by the whole machine, in clock ticks, excluding idle and iowait.
busy_ticks() {
  awk '/^cpu / { print $2 + $3 + $4 + $7 + $8 + $9 }' /proc/stat
}

if [[ "${WARM_UP:-0}" == 1 ]]; then
  "$bazel_bin" "${startup[@]}" build "${common[@]}" --nobuild //app
else
  # The build event protocol reports a deduplicated spawn with the CPU time of the execution it
  # reused, so the CPU time actually spent is measured for the whole machine instead.
  start=$(busy_ticks)
  "$bazel_bin" "${startup[@]}" build "${common[@]}" \
    --build_event_json_file="$out_dir/$variant-$scenario.json" //app
  end=$(busy_ticks)
  awk -v start="$start" -v end="$end" -v hz="$(getconf CLK_TCK)" \
    'BEGIN { print (end - start) / hz }' > "$out_dir/$variant-$scenario.cpu"
fi
"$bazel_bin" "${startup[@]}" shutdown
rm -rf "$RUNNER_TEMP/output-base-$variant-$scenario"
