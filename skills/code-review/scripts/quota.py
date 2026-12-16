"""Print model groups with enough included Antigravity quota for one review."""

import json
import subprocess


def eligible_groups(usage):
    if usage.get("status") != "SUCCESS":
        return []
    groups = usage["command"]["data"]["groups"]
    eligible = []
    for group in groups:
        buckets = group["buckets"]
        windows = {bucket["window"] for bucket in buckets}
        if not {"weekly", "5h"} <= windows:
            continue
        if all(
            not b.get("disabled")
            and type(b.get("remaining_fraction")) in (int, float)
            and 0.25 <= b["remaining_fraction"] <= 1
            for b in buckets
        ):
            eligible.append(group["name"])
    return eligible


if __name__ == "__main__":
    try:
        data = subprocess.check_output(
            ["agy", "usage", "--json"], stderr=subprocess.DEVNULL, timeout=10
        )
        groups = eligible_groups(json.loads(data))
    except (OSError, subprocess.SubprocessError, ValueError, TypeError, KeyError, AttributeError):
        groups = []
    print(json.dumps(groups))
