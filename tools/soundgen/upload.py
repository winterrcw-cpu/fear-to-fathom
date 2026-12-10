#!/usr/bin/env python3
"""Uploads assets/sounds/*.ogg to Roblox and writes the asset IDs into src/shared/Sounds.luau.

Roblox only plays audio that the game's owner uploaded (or that is public), so this is the
step that makes the generated sounds play in your copy of the game.

You need an Open Cloud API key (create.roblox.com > Open Cloud > API Keys) with the
Assets API added, permissions "asset:read" and "asset:write". Keep the key out of the repo:
pass it in the environment.

    export ROBLOX_API_KEY=...                            # never commit this
    python3 tools/soundgen/upload.py --user-id 12345     # your Roblox user ID
    python3 tools/soundgen/upload.py --group-id 678      # if a group owns the game
    python3 tools/soundgen/upload.py --user-id 12345 Knock Owl   # just these

What has been uploaded is remembered in assets/sounds/uploaded.json, with each file's
hash, so running it again only uploads sounds that are new or were rebuilt.

    --dry-run       list what would be uploaded, touch nothing
    --apply-only    just rewrite Sounds.luau from uploaded.json

Uses only the Python standard library.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
SOUNDS_DIR = ROOT / "assets" / "sounds"
MANIFEST = SOUNDS_DIR / "manifest.json"
LEDGER = SOUNDS_DIR / "uploaded.json"
SOUNDS_LUAU = ROOT / "src" / "shared" / "Sounds.luau"
API = "https://apis.roblox.com/assets/v1"


def request(method: str, url: str, key: str, body: bytes | None = None, content_type: str | None = None) -> dict:
    headers = {"x-api-key": key}
    if content_type:
        headers["Content-Type"] = content_type
    for attempt in range(6):
        req = urllib.request.Request(url, data=body, method=method, headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=60) as resp:
                return json.loads(resp.read() or b"{}")
        except urllib.error.HTTPError as err:
            detail = err.read().decode("utf-8", "replace")
            if err.code in (429, 500, 502, 503, 504) and attempt < 5:
                wait = 2 ** attempt * 2
                print(f"    {err.code}, retrying in {wait}s")
                time.sleep(wait)
                continue
            raise SystemExit(f"{method} {url} failed: HTTP {err.code}\n{detail}") from None
        except urllib.error.URLError as err:
            if attempt < 5:
                time.sleep(2 ** attempt)
                continue
            raise SystemExit(f"{method} {url} failed: {err.reason}") from None
    raise SystemExit("unreachable")


def multipart(fields: list[tuple[str, str | None, str, bytes]]) -> tuple[bytes, str]:
    boundary = uuid.uuid4().hex
    out = bytearray()
    for name, filename, ctype, data in fields:
        out += f"--{boundary}\r\n".encode()
        disp = f'form-data; name="{name}"' + (f'; filename="{filename}"' if filename else "")
        out += f"Content-Disposition: {disp}\r\nContent-Type: {ctype}\r\n\r\n".encode()
        out += data + b"\r\n"
    out += f"--{boundary}--\r\n".encode()
    return bytes(out), f"multipart/form-data; boundary={boundary}"


def upload(key: str, creator: dict, name: str, path: Path, about: str) -> str:
    meta = {
        "assetType": "Audio",
        "displayName": f"TOLD IN THE DARK - {name}"[:50],
        "description": (about or name)[:1000],
        "creationContext": {"creator": creator},
    }
    body, ctype = multipart(
        [
            ("request", None, "application/json", json.dumps(meta).encode()),
            ("fileContent", path.name, "audio/ogg", path.read_bytes()),
        ]
    )
    op = request("POST", f"{API}/assets", key, body, ctype)
    op_id = op.get("operationId") or op.get("path", "").split("/")[-1]
    deadline = time.time() + 120
    while not op.get("done"):
        if time.time() > deadline:
            raise SystemExit(f"{name}: upload still processing after 2 minutes (operation {op_id}); run again later")
        time.sleep(1.5)
        op = request("GET", f"{API}/operations/{op_id}", key)
    if "error" in op:
        raise SystemExit(f"{name}: upload failed: {json.dumps(op['error'])}")
    return str(op["response"]["assetId"])


def apply_ids(ids: dict[str, str]) -> list[str]:
    """Writes rbxassetid://<id> into each named entry of Sounds.luau. Returns names it couldn't find."""
    text = SOUNDS_LUAU.read_text()
    missing = []
    for name, asset_id in sorted(ids.items()):
        pattern = re.compile(rf'^(\s*{re.escape(name)} = \{{ Id = )"[^"]*"', re.MULTILINE)
        text, count = pattern.subn(rf'\g<1>"rbxassetid://{asset_id}"', text)
        if count == 0:
            missing.append(name)
    SOUNDS_LUAU.write_text(text)
    return missing


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("names", nargs="*", help="only upload these sounds")
    who = ap.add_mutually_exclusive_group()
    who.add_argument("--user-id", help="upload as this Roblox user (the game's owner)")
    who.add_argument("--group-id", help="upload to this group (if a group owns the game)")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--apply-only", action="store_true")
    args = ap.parse_args()

    manifest = json.loads(MANIFEST.read_text())
    ledger = json.loads(LEDGER.read_text()) if LEDGER.exists() else {}

    if args.apply_only:
        missing = apply_ids({n: e["assetId"] for n, e in ledger.items()})
        print(f"Wrote {len(ledger) - len(missing)} IDs into {SOUNDS_LUAU.relative_to(ROOT)}")
        for n in missing:
            print(f"  (no entry named {n} in Sounds.luau)")
        return 0

    if not (args.user_id or args.group_id):
        ap.error("say who owns the uploads: --user-id or --group-id")
    creator = {"userId": str(args.user_id)} if args.user_id else {"groupId": str(args.group_id)}
    owner = f"user:{args.user_id}" if args.user_id else f"group:{args.group_id}"

    unknown = [n for n in args.names if n not in manifest]
    if unknown:
        ap.error("not in manifest.json: " + ", ".join(unknown))
    todo = []
    for name in args.names or sorted(manifest):
        path = SOUNDS_DIR / manifest[name]["file"]
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        done = ledger.get(name)
        if done and done.get("sha256") == digest and done.get("owner") == owner:
            continue
        todo.append((name, path, digest))

    if not todo:
        print("Everything is already uploaded.")
    else:
        print(f"{len(todo)} to upload as {owner}:")
        for name, path, _ in todo:
            print(f"  {name:14s} {path.stat().st_size // 1024:5d} KB")
    if args.dry_run or not todo:
        if not args.dry_run:
            apply_ids({n: e["assetId"] for n, e in ledger.items()})
        return 0

    key = os.environ.get("ROBLOX_API_KEY")
    if not key:
        ap.error("set ROBLOX_API_KEY to your Open Cloud API key")

    for i, (name, path, digest) in enumerate(todo, 1):
        print(f"[{i}/{len(todo)}] {name} ...", end=" ", flush=True)
        asset_id = upload(key, creator, name, path, manifest[name].get("about", ""))
        ledger[name] = {"assetId": asset_id, "sha256": digest, "owner": owner}
        LEDGER.write_text(json.dumps(dict(sorted(ledger.items())), indent=2) + "\n")
        print(asset_id)
        time.sleep(1.2)

    missing = apply_ids({n: e["assetId"] for n, e in ledger.items()})
    print(f"\nWrote {len(ledger) - len(missing)} IDs into {SOUNDS_LUAU.relative_to(ROOT)}")
    for n in missing:
        print(f"  (no entry named {n} in Sounds.luau)")
    print("New audio goes through Roblox moderation first; a sound may stay silent for a few minutes.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
