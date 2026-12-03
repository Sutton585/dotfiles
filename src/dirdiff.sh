dirdiff() {
  python3 - "$@" << 'EOF'
import os, sys, argparse
from collections import defaultdict

IGNORE = {".DS_Store", "Thumbs.db", "desktop.ini"}
SKIP_DIRS = {"$RECYCLE.BIN", "System Volume Information"}

USE_COLOR = sys.stdout.isatty()
C_BOLD = "\033[1m" if USE_COLOR else ""
C_DIM  = "\033[2m" if USE_COLOR else ""
C_GRN  = "\033[32m" if USE_COLOR else ""
C_RED  = "\033[31m" if USE_COLOR else ""
C_YLW  = "\033[33m" if USE_COLOR else ""
C_CYN  = "\033[36m" if USE_COLOR else ""
C_RST  = "\033[0m" if USE_COLOR else ""

def fmt(b):
    sign = "-" if b < 0 else ""
    b = abs(b)
    for u in ("B", "KB", "MB", "GB", "TB"):
        if b < 1024: return f"{sign}{b:.1f}{u}"
        b /= 1024
    return f"{sign}{b:.1f}PB"

def scan(root, max_depth):
    root = os.path.abspath(root)
    stats = defaultdict(lambda: [0, 0])
    files_map = {}
    for cur, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        rel = os.path.relpath(cur, root)
        parts = () if rel == "." else rel.split(os.sep)
        dir_bytes, dir_files = 0, 0
        for f in files:
            if f in IGNORE or f.startswith("._"): continue
            p = os.path.join(cur, f)
            try:
                sz = os.path.getsize(p)
                dir_bytes += sz
                dir_files += 1
                files_map[os.path.relpath(p, root)] = sz
            except OSError:
                pass
        for d in range(min(len(parts), max_depth) + 1):
            key = "." if d == 0 else os.path.join(*parts[:d])
            stats[key][0] += dir_bytes
            stats[key][1] += dir_files
    return stats, files_map

p = argparse.ArgumentParser(prog="dirdiff", description="Compare two directory trees.")
p.add_argument("dir_a")
p.add_argument("dir_b")
p.add_argument("-d", "--depth", type=int, default=3, help="Folder depth (default: 3)")
p.add_argument("-a", "--all", action="store_true", help="Also show matching folders")
p.add_argument("-f", "--files", action="store_true", help="List exact differing/missing filenames")
args = p.parse_args()

a, fa = scan(args.dir_a, args.depth)
b, fb = scan(args.dir_b, args.depth)
keys = sorted(set(a) | set(b))

print(f"{C_BOLD}A:{C_RST} {args.dir_a}\n{C_BOLD}B:{C_RST} {args.dir_b}\n{C_DIM}Depth: {args.depth}{C_RST}")
print("-" * 72)

for k in keys:
    ab, af = a.get(k, [0, 0])
    bb, bf = b.get(k, [0, 0])
    if k not in b:
        print(f"{C_GRN}[ONLY A]{C_RST} {C_BOLD}{k}{C_RST}\n  A: {fmt(ab):>8} | {af} files\n")
    elif k not in a:
        print(f"{C_CYN}[ONLY B]{C_RST} {C_BOLD}{k}{C_RST}\n  B: {fmt(bb):>8} | {bf} files\n")
    elif ab != bb or af != bf:
        db, df = ab - bb, af - bf
        pct = (abs(db) / max(ab, bb) * 100) if max(ab, bb) else 0
        da_str = f"{C_GRN}+{df}{C_RST}" if df > 0 else (f"{C_RED}{df}{C_RST}" if df < 0 else "0")
        db_str = f"{C_GRN}+{-df}{C_RST}" if -df > 0 else (f"{C_RED}{-df}{C_RST}" if -df < 0 else "0")
        b_delta = f"({C_YLW}{'+' if db > 0 else ''}{fmt(db)}, {pct:.1f}%{C_RST})" if db != 0 else f"{C_DIM}(0B){C_RST}"
        print(f"{C_YLW}{C_BOLD}{k}{C_RST}")
        print(f"  A: {fmt(ab):>8} | {af:>6} ({da_str})  {b_delta}")
        print(f"  B: {fmt(bb):>8} | {bf:>6} ({db_str})\n")
    elif args.all:
        print(f"{C_DIM}[MATCH]  {k}  ({fmt(ab)}, {af} files){C_RST}\n")

if args.files:
    print(f"{C_BOLD}=== File-Level Differences ==={C_RST}")
    for f in sorted(set(fa) | set(fb)):
        if f not in fb:
            print(f"{C_GRN}[ONLY A]{C_RST} ({fmt(fa[f])}) {f}")
        elif f not in fa:
            print(f"{C_CYN}[ONLY B]{C_RST} ({fmt(fb[f])}) {f}")
        elif fa[f] != fb[f]:
            print(f"{C_YLW}[SIZE]  {C_RST} A:{fmt(fa[f])} vs B:{fmt(fb[f])}  {f}")
EOF
}
