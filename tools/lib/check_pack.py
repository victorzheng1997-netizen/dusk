"""Is everything in the exported game? Used by tools/lib/export.sh.

    check_pack.py <game folder> <Dusk.pck, or a program with its pack inside>

Every source file outside tests/ and tools/ must be in the pack: story, JSON
and text byte for byte, imported art and audio with its imported data.
"""
import os, re, struct, sys

root, pck = sys.argv[1:]
data = open(pck, "rb").read()
# A Windows program carries its pack at the end, then the pack's size.
if data[:4] != b"GDPC" and data[-4:] == b"GDPC":
    (size,) = struct.unpack_from("<Q", data, len(data) - 12)
    data = data[len(data) - 12 - size : -12]
magic, version, _, _, _, flags = struct.unpack_from("<4s5I", data, 0)
if magic != b"GDPC" or version not in (3, 4) or flags & 1:
    sys.exit(f"unexpected pack format (version {version}, flags {flags})")
base, pos = struct.unpack_from("<QQ", data, 24)
(count,) = struct.unpack_from("<I", data, pos)
pos += 4
pack = {}
for _ in range(count):
    (n,) = struct.unpack_from("<I", data, pos)
    name = data[pos + 4 : pos + 4 + n].rstrip(b"\0").decode()
    pos += 4 + n
    offset, size = struct.unpack_from("<QQ", data, pos)
    pos += 36  # offset, size, md5, flags
    pack[name.removeprefix("res://")] = data[base + offset : base + offset + size]

bad, counts = [], {}
def need(src, name):
    if not pack.get(name):
        bad.append(f"{src}: {name} is missing or empty")

for folder, dirs, files in os.walk(root):
    top = os.path.relpath(folder, root)
    dirs[:] = [d for d in dirs if not d.startswith(".") and not (top == "." and d in ("tests", "tools"))]
    for f in files:
        path = os.path.normpath(os.path.join(top, f))
        ext = os.path.splitext(f)[1]
        if f.startswith(".") or ext in (".uid", ".import") or path in ("project.godot", "export_presets.cfg"):
            continue
        counts[ext] = counts.get(ext, 0) + 1
        full = os.path.join(root, path)
        if os.path.exists(full + ".import"):
            need(path, path + ".import")
            dests = re.search(r"^dest_files=\[(.*)\]", open(full + ".import", encoding="utf-8").read(), re.M)
            names = re.findall(r'"res://([^"]+)"', dests.group(1)) if dests else []
            if not names:
                bad.append(f"{path}: never imported")
            for name in names:
                need(path, name)
        elif ext == ".gd":
            need(path, path + "c")
            need(path, path + ".remap")
        elif ext in (".tscn", ".tres"):
            remap = re.search(rb'path="res://([^"]+)"', pack.get(path + ".remap", b""))
            need(path, remap.group(1).decode() if remap else path)
        elif path not in pack:
            bad.append(f"{path}: not exported (add it to include_filter in game/export_presets.cfg)")
        elif pack[path] != open(full, "rb").read():
            bad.append(f"{path}: differs from the source")

for ext in (".dlg", ".json", ".ogg", ".wav", ".png", ".ttf", ".tscn", ".gd"):
    if not counts.get(ext):
        bad.append(f"no {ext} files found in the project")
need("project.godot", "project.binary")
bad += [f"{p}: dev file was packed" for p in pack if p.startswith(("tests/", "tools/"))]
if bad:
    print(*bad[:40], sep="\n", file=sys.stderr)
    sys.exit(f"{len(bad)} problem(s)")
print("pack ok:", ", ".join(f"{n} {e[1:]}" for e, n in sorted(counts.items())))
