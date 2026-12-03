# Usage:
#   dirdiff /mnt/katara /mnt/toph/Backups
#   dirdiff -d 4 -a /mnt/katara/john /mnt/toph/Backups/john

dirdiff() {
  python3 - "$@" << 'EOF'
import os, sys, argparse
from collections import defaultdict

IGNORE = {".DS_Store", "Thumbs.db", "desktop.ini"}

def fmt(b):
    for u in ("B", "KB", "MB", "GB", "TB"):
        if b < 1024: return f"{b:.1f}{u}"
        b /= 1024
    return f"{b:.1f}PB"

def scan(root, max_depth):
    root = os.path.abspath(root)
    stats = defaultdict(lambda: [0, 0])
    for cur, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in {"$RECYCLE.BIN", "System Volume Information"}]
        rel = os.path.relpath(cur, root)
        parts = () if rel == "." else rel.split(os.sep)
        dir_bytes, dir_files = 0, 0
        for f in files:
            if f in IGNORE or f.startswith("._"): continue
            try:
                dir_bytes += os.path.getsize(os.path.join(cur, f))
                dir_files += 1
            except OSError:
                pass
        for d in range(min(len(parts), max_depth) + 1):
            key = "." if d == 0 else os.path.join(*parts[:d])
            stats[key][0] += dir_bytes
            stats[key][1] += dir_files
    return stats

p = argparse.ArgumentParser(prog="dirdiff", description="Compare two directory trees by folder size & file count.")
p.add_argument("dir_a")
p.add_argument("dir_b")
p.add_argument("-d", "--depth", type=int, default=3, help="Folder depth to display (default: 3)")
p.add_argument("-a", "--all", action="store_true", help="Also show matching folders")
args = p.parse_args()

a = scan(args.dir_a, args.depth)
b = scan(args.dir_b, args.depth)
keys = sorted(set(a) | set(b))

print(f"A: {args.dir_a}\nB: {args.dir_b}\nDepth: {args.depth}\n" + "-" * 85)
for k in keys:
    ab, af = a.get(k, [0, 0])
    bb, bf = b.get(k, [0, 0])
    if k not in b:
        print(f"[ONLY A]  {k:<45} A: {fmt(ab):>8} ({af} files)")
    elif k not in a:
        print(f"[ONLY B]  {k:<45} B: {fmt(bb):>8} ({bf} files)")
    elif ab != bb or af != bf:
        print(f"[DIFF]    {k:<45} A: {fmt(ab):>8} ({af}) | B: {fmt(bb):>8} ({bf})")
    elif args.all:
        print(f"[MATCH]   {k:<45} {fmt(ab):>8} ({af} files)")
EOF
}
