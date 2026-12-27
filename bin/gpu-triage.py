#!/usr/bin/env python3
import subprocess, re, sys, argparse

def recent(pattern, since="5 min ago"):
    r = subprocess.run(
        ["journalctl", "-k", "--since", since, "--no-pager", "-o", "cat"],
        capture_output=True, text=True)
    return [l for l in r.stdout.splitlines() if re.search(pattern, l, re.I)]

parser = argparse.ArgumentParser(description="Read-only recent kernel log GPU vs OOM triage")
parser.add_argument("--since", default="5 min ago", help="journalctl --since window, e.g. '15 min ago'")
args = parser.parse_args()

xid = recent(r"NVRM: Xid", args.since)
oomd = recent(r"systemd-oomd.*Killed|due to memory pressure", args.since)
koom = recent(r"Out of memory: Killed process", args.since)
mm  = recent(r"modeset|GPU hang.*reset", args.since)

if xid:
    print("GPU FAULT: Xid events present. Codes seen:")
    for l in xid[-5:]: print("  ", l)
    sys.exit(1)
if oomd:
    print("SYSTEMD-OOMD KILL: memory pressure (PSI) event, likely host RAM.")
    for l in oomd[-3:]: print("  ", l)
    sys.exit(2)
if koom:
    print("KERNEL OOM KILL: host RAM exhausted. Top offenders:")
    for l in koom[-3:]: print("  ", l)
    print("Check anon-rss values and oom_score_adj, not the GPU.")
    sys.exit(3)
if mm:
    print("Possible display/modeset issue without Xid; see modeset chapters.")
    sys.exit(4)
print("No GPU or OOM events in window (" + args.since + "). Look at swap/PSI if slow.")
sys.exit(0)
