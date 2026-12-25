"""Helper for tools/shoot.sh: batch merging, mp4 encoding, and contact sheets.

Subcommands:
  merge <out_batch.json> <shot1.json> ... <out_dir>  (prints the time limit)
  finish --movie <avi> --report <report.json> --stills-dir <dir>
         --out-dir <dir> --ffmpeg <bin>
"""
import argparse
import json
import math
import os
import shutil
import subprocess
import sys
from PIL import Image, ImageDraw, ImageFont


def cmd_merge(args):
    shots = []
    seen = {}
    seconds = 0
    batch = len(args.inputs) > 1
    for path in args.inputs:
        if not os.path.isfile(path):
            sys.exit(f"shoot.sh: shot file not found: {path}")
        try:
            with open(path, encoding="utf-8") as f:
                data = json.load(f)
        except json.JSONDecodeError as error:
            sys.exit(f"shoot.sh: {path}: {error}")
        if not isinstance(data, dict):
            sys.exit(f"shoot.sh: {path}: expected a shot object or a batch with 'shots'")
        fallback = os.path.splitext(os.path.basename(path))[0]
        items = data.get("shots", [data])
        if not isinstance(items, list) or not items:
            sys.exit(f"shoot.sh: {path}: expected a non-empty list of shots")
        batch |= "shots" in data
        for i, item in enumerate(items):
            if not isinstance(item, dict) or not isinstance(item.get("steps"), list):
                sys.exit(f"shoot.sh: {path}: shot {i} needs a 'steps' array")
            limit = item.get("max_seconds", 240)
            if type(limit) is not int or limit <= 0:
                sys.exit(f"shoot.sh: {path}: max_seconds must be a positive integer")
            seconds += limit
            item.setdefault("name", f"{fallback}_{i}" if "shots" in data else fallback)
            base = str(item["name"])
            count = seen.get(base, 0) + 1
            seen[base] = count
            if count > 1:
                item["name"] = f"{base}_{count}"
            shots.append(item)
    with open(args.out, "w", encoding="utf-8") as f:
        json.dump({"shots": shots} if batch else shots[0], f)
    print(seconds)


def run_ffmpeg(ff, ff_args):
    proc = subprocess.run([ff, "-y", "-loglevel", "error", *ff_args], capture_output=True, text=True)
    if proc.returncode != 0:
        sys.stderr.write(f"shoot_helper: ffmpeg failed:\n{proc.stderr}\n")
        sys.exit(proc.returncode)


def encode_clip(ff, movie, out_mp4, start_frame, end_frame):
    # Trim the recorded movie to [start_frame, end_frame] so title-screen frames
    # and inter-shot reload frames are excluded.
    s = max(0, int(start_frame))
    e = max(s + 1, int(end_frame))
    # Godot's MJPEG frames are full range; convert to the limited range an mp4
    # player expects, or blacks come out lifted and the clip looks washed out.
    vf = f"trim=start_frame={s}:end_frame={e},setpts=PTS-STARTPTS,scale=in_range=full:out_range=limited"
    run_ffmpeg(ff, [
        "-i", movie,
        "-vf", vf,
        # Match the 60 fps shot boundaries in the game mix, including batches.
        "-af", f"atrim=start={s / 60}:end={e / 60},asetpts=PTS-STARTPTS",
        "-c:a", "aac", "-b:a", "192k",
        "-c:v", "libx264",
        "-pix_fmt", "yuv420p",
        "-crf", "14",
        "-preset", "fast",
        "-tune", "animation",
        "-color_range", "tv",
        "-movflags", "+faststart",
        out_mp4,
    ])


def build_contact_sheet(entries, out_png):
    """Builds a labeled grid PNG from [(label, png_path), ...]."""
    tile_w, tile_h = 640, 360
    pad = 12
    label_h = 26
    cols = 2 if len(entries) <= 4 else 3
    if len(entries) == 1:
        cols = 1
    rows = math.ceil(len(entries) / cols)
    sheet_w = pad + cols * (tile_w + pad)
    sheet_h = pad + rows * (tile_h + label_h + pad)

    sheet = Image.new("RGB", (sheet_w, sheet_h), (18, 20, 28))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default()

    for idx, (label, path) in enumerate(entries):
        r = idx // cols
        c = idx % cols
        x = pad + c * (tile_w + pad)
        y = pad + r * (tile_h + label_h + pad)
        with Image.open(path) as im:
            thumb = im.convert("RGB").resize((tile_w, tile_h), Image.Resampling.LANCZOS)
        sheet.paste(thumb, (x, y))
        draw.rectangle([x, y + tile_h, x + tile_w, y + tile_h + label_h], fill=(28, 32, 44))
        draw.text((x + 8, y + tile_h + 7), label, fill=(235, 228, 214), font=font)

    sheet.save(out_png)


def cmd_finish(args):
    with open(args.report, "r", encoding="utf-8") as f:
        report = json.load(f)

    if report.get("error"):
        sys.stderr.write(f"shoot_helper: shot director error: {report['error']}\n")
        sys.exit(1)

    os.makedirs(args.out_dir, exist_ok=True)
    is_batch = "shots" in report
    shots = report["shots"] if is_batch else [report]

    sheet_entries = []
    mp4s = []

    for shot in shots:
        name = shot.get("name", "shot")
        start_f = int(shot.get("start_frame", 0))
        end_f = int(shot.get("end_frame", report.get("total_frames", 1)))
        out_mp4 = os.path.join(args.out_dir, f"{name}.mp4")
        encode_clip(args.ffmpeg, args.movie, out_mp4, start_f, end_f)
        mp4s.append(out_mp4)

        stills = shot.get("stills", {})
        # Order stills by frame number for the contact sheet.
        for sname, frame_num in sorted(stills.items(), key=lambda kv: int(kv[1])):
            if is_batch:
                src = os.path.join(args.stills_dir, name, f"{sname}.png")
                dst = os.path.join(args.out_dir, name, f"{sname}.png")
                label = f"{name}/{sname} (f{int(frame_num) - start_f})"
            else:
                src = os.path.join(args.stills_dir, f"{sname}.png")
                dst = os.path.join(args.out_dir, f"{sname}.png")
                label = f"{sname} (f{int(frame_num) - start_f})"
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            if not os.path.isfile(src):
                sys.exit(f"shoot.sh: missing still {name}/{sname}.png")
            shutil.copy2(src, dst)
            sheet_entries.append((label, dst))

    if sheet_entries:
        build_contact_sheet(sheet_entries, os.path.join(args.out_dir, "contact_sheet.png"))

    shutil.copy2(args.report, os.path.join(args.out_dir, "report.json"))

    timed_out = report.get("timed_out", [])
    stuck = report.get("stuck", [])
    total_f = int(report.get("total_frames", 0))
    warn = ""
    if timed_out:
        warn += f", {len(timed_out)} timed out"
    if stuck:
        warn += f", {len(stuck)} stuck"
    print(f"shoot.sh: {len(mp4s)} clip(s), {len(sheet_entries)} still(s), {total_f} frames -> {args.out_dir}{warn}")


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_merge = sub.add_parser("merge")
    p_merge.add_argument("out")
    p_merge.add_argument("inputs", nargs="+")
    p_merge.add_argument("out_dir")  # Last argument forwarded by shoot.sh.
    p_merge.set_defaults(func=cmd_merge)

    p_fin = sub.add_parser("finish")
    p_fin.add_argument("--movie", required=True)
    p_fin.add_argument("--report", required=True)
    p_fin.add_argument("--stills-dir", required=True)
    p_fin.add_argument("--out-dir", required=True)
    p_fin.add_argument("--ffmpeg", required=True)
    p_fin.set_defaults(func=cmd_finish)

    args = ap.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
