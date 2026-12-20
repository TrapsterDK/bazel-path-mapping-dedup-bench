"""Prints the medians of the build metrics of all runs as a Markdown table.

Usage: python3 bench/summarize.py <directory with run-*/<variant>-<scenario>.json files>
"""

import json
import pathlib
import statistics
import sys


def seconds(duration):
    return float(duration.removesuffix("s"))


def metrics(bep_file):
    for line in bep_file.read_text().splitlines():
        event = json.loads(line)
        if "buildMetrics" not in event:
            continue
        build_metrics = event["buildMetrics"]
        summary = build_metrics["actionSummary"]
        runners = {r["name"]: r["count"] for r in summary["runnerCount"]}
        return {
            "wall time (s)": int(build_metrics["timingMetrics"]["wallTimeInMs"]) / 1000,
            "actions executed": int(summary["actionsExecuted"]),
            "spawns run (linux-sandbox)": runners.get("linux-sandbox", 0),
            "spawns deduplicated": runners.get("deduplicated", 0),
            "action CPU (s)": sum(
                seconds(d.get("userTime", "0s")) + seconds(d.get("systemTime", "0s"))
                for d in summary["actionData"]
            ),
            "Bazel server CPU (s)": int(build_metrics["timingMetrics"]["cpuTimeInMs"]) / 1000,
        }
    raise ValueError(f"no buildMetrics event in {bep_file}")


def main():
    runs = {}
    for bep_file in sorted(pathlib.Path(sys.argv[1]).glob("run-*/*.json")):
        variant, scenario = bep_file.stem.split("-")
        runs.setdefault((scenario, variant), []).append(metrics(bep_file))

    for scenario in ("multi", "single"):
        base, head = runs[(scenario, "base")], runs[(scenario, "head")]
        print(f"### {scenario}-config build ({len(base)} base runs, {len(head)} head runs)\n")
        print("| median | base | head | change |")
        print("| --- | ---: | ---: | ---: |")
        for name in base[0]:
            b = statistics.median(r[name] for r in base)
            h = statistics.median(r[name] for r in head)
            change = f"{(h - b) / b:+.1%}" if b else ""
            print(f"| {name} | {b:g} | {h:g} | {change} |")
        print()
    print("<details><summary>All runs</summary>\n")
    print("```json")
    print(json.dumps({f"{s}-{v}": r for (s, v), r in sorted(runs.items())}, indent=1))
    print("```\n</details>")


if __name__ == "__main__":
    main()
