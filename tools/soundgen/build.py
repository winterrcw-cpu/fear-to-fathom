#!/usr/bin/env python3
"""Renders every sound the game uses into assets/sounds/*.ogg, plus manifest.json.

    python3 tools/soundgen/build.py                  # everything
    python3 tools/soundgen/build.py Knock Owl        # just these
    python3 tools/soundgen/build.py --preview /tmp/p # also write MP3 copies to listen to

Needs numpy and ffmpeg (with libvorbis). Every sound is synthesized from scratch, so the
output is original and yours to upload. Each recipe is seeded from its name, so a rebuild
gives the same files.
"""

from __future__ import annotations

import argparse
import hashlib
import importlib
import json
import shutil
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from dsp import SR, finish  # noqa: E402
from kit import REGISTRY  # noqa: E402

# Importing a recipe module registers its sounds.
for module in ("ambience", "animals", "foley", "music", "signals"):
    importlib.import_module(module)

ROOT = HERE.parent.parent
OGG = ["-c:a", "libvorbis", "-q:a", "5", "-serial_offset", "1"]
OUT = ROOT / "assets" / "sounds"


def seed_for(name: str) -> int:
    return int.from_bytes(hashlib.sha1(name.encode()).digest()[:4], "little")


def write_wav(path: Path, x: np.ndarray) -> None:
    data = x if x.ndim == 2 else x[np.newaxis, :]
    pcm = (np.clip(data.T, -1, 1) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(data.shape[0])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def encode(src: Path, dst: Path, codec: list[str]) -> None:
    # bitexact and a fixed stream serial make the same sound encode to the same bytes, so
    # upload.py can tell a rebuilt-but-unchanged file from a changed one.
    subprocess.run(
        ["ffmpeg", "-y", "-loglevel", "error", "-i", str(src), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", *codec, str(dst)],
        check=True,
    )


def decoded_peak(path: Path) -> float:
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return float(np.abs(np.frombuffer(raw, dtype="<f4")).max())


def seam(x: np.ndarray) -> float:
    """How big the jump across a loop's wrap is, against a typical step inside it (about 1 = clean)."""
    mono = x.mean(axis=0) if x.ndim == 2 else x
    step = np.abs(np.diff(mono))
    return float(abs(mono[0] - mono[-1]) / (np.percentile(step, 99) + 1e-9))


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("names", nargs="*", help="only build these")
    ap.add_argument("--out", type=Path, default=OUT)
    ap.add_argument("--preview", type=Path, help="also write MP3 previews here")
    args = ap.parse_args()

    if not shutil.which("ffmpeg"):
        print("ffmpeg not found on PATH", file=sys.stderr)
        return 1
    unknown = [n for n in args.names if n not in REGISTRY]
    if unknown:
        print("no recipe for: " + ", ".join(unknown), file=sys.stderr)
        return 1
    names = args.names or sorted(REGISTRY)
    args.out.mkdir(parents=True, exist_ok=True)
    if args.preview:
        args.preview.mkdir(parents=True, exist_ok=True)

    manifest_path = args.out / "manifest.json"
    manifest = json.loads(manifest_path.read_text()) if manifest_path.exists() else {}
    with tempfile.TemporaryDirectory() as tmp:
        for name in names:
            recipe = REGISTRY[name]
            r = np.random.default_rng(seed_for(name))
            x = finish(recipe["fn"](r), recipe["loop"], recipe["level"], recipe["peak"])
            wav = Path(tmp) / f"{name}.wav"
            write_wav(wav, x)
            ogg = args.out / f"{name}.ogg"
            encode(wav, ogg, OGG)
            # Vorbis can overshoot on dense, bright material; pull it back under full scale.
            top = decoded_peak(ogg)
            if top > 0.93:
                x = x * (0.88 / top)
                write_wav(wav, x)
                encode(wav, ogg, OGG)
            if args.preview:
                encode(wav, args.preview / f"{name}.mp3", ["-c:a", "libmp3lame", "-q:a", "3"])
            seconds = x.shape[-1] / SR
            manifest[name] = {
                "file": ogg.name,
                "loop": recipe["loop"],
                "seconds": round(seconds, 2),
                "channels": 2 if x.ndim == 2 else 1,
                "about": recipe["about"],
                "sha256": hashlib.sha256(ogg.read_bytes()).hexdigest(),
            }
            note = f"  seam {seam(x):.2f}" if recipe["loop"] else ""
            print(f"{name:14s} {seconds:6.2f}s  {'loop' if recipe['loop'] else '    '}  {ogg.stat().st_size // 1024:5d} KB{note}")
    manifest_path.write_text(json.dumps(dict(sorted(manifest.items())), indent=2) + "\n")
    print(f"\n{len(names)} sounds -> {args.out.relative_to(ROOT) if args.out.is_relative_to(ROOT) else args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
