#!/usr/bin/env nix-shell
#!nix-shell -i python3 -p python3Packages.anthropic python3Packages.pillow
"""
Continuously watches the mounted phone for new pictures and sorts them into
topic folders with descriptive names using Claude vision (Haiku).

Output: /mnt/phone/Pictures/Organized/<Topic>/descriptive_name.jpg
State:  ~/.phone_organizer_state.json  (tracks processed files)

Usage:
  ./organize-phone-pics.py           # run interactively
  ./organize-phone-pics.py --once    # one scan then exit
"""

import os, sys, time, json, base64, shutil, argparse
from pathlib import Path

try:
    import anthropic
except ImportError:
    sys.exit("anthropic not found — run: nix-shell -p python3Packages.anthropic")

try:
    from PIL import Image
    import io
    HAS_PIL = True
except ImportError:
    HAS_PIL = False

# ── Config ────────────────────────────────────────────────────────────────────

MOUNT_POINT   = "/home/jimmy/mnt/phone"
ORGANIZED_DIR = "Pictures/Organized"
STATE_FILE    = Path.home() / ".phone_organizer_state.json"
POLL_INTERVAL = 30  # seconds between scans

# Folders to watch on the phone (relative to MOUNT_POINT)
WATCH_DIRS = [
    "Pictures",
    "DCIM/Camera",
    "DCIM/Screenshots",
    "DCIM/Restored",
    "DCIM/100PINT/Pins",
]

# Claude supports these; HEIC is not supported
SUPPORTED_EXTS = {".jpg", ".jpeg", ".png", ".webp"}

MIME = {".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".png": "image/png", ".webp": "image/webp"}

# ── Helpers ───────────────────────────────────────────────────────────────────

client = anthropic.Anthropic()


def load_state() -> dict:
    if STATE_FILE.exists():
        try:
            return json.loads(STATE_FILE.read_text())
        except Exception:
            pass
    return {"processed": {}}


def save_state(state: dict):
    STATE_FILE.write_text(json.dumps(state, indent=2))


def file_sig(path: str) -> str:
    s = os.stat(path)
    return f"{s.st_size}:{s.st_mtime}"


MAX_SIDE = 1024  # resize long edge to this before sending — cuts tokens ~4x


def image_bytes_for_api(path: str) -> tuple[str, str]:
    """Return (base64_data, mime_type), resizing to MAX_SIDE if PIL is available."""
    ext = Path(path).suffix.lower()
    raw = Path(path).read_bytes()
    if HAS_PIL:
        try:
            img = Image.open(io.BytesIO(raw))
            img.thumbnail((MAX_SIDE, MAX_SIDE), Image.LANCZOS)
            buf = io.BytesIO()
            fmt = "JPEG" if ext in (".jpg", ".jpeg") else "PNG"
            img.save(buf, format=fmt, quality=85)
            raw = buf.getvalue()
        except Exception:
            pass  # fall back to original bytes
    return base64.standard_b64encode(raw).decode(), MIME.get(ext, "image/jpeg")


def analyze(path: str) -> dict:
    data, mime = image_bytes_for_api(path)
    resp = client.messages.create(
        model="claude-haiku-4-5-20251001",
        max_tokens=150,
        messages=[{
            "role": "user",
            "content": [
                {
                    "type": "image",
                    "source": {"type": "base64", "media_type": mime, "data": data},
                },
                {
                    "type": "text",
                    "text": (
                        "Reply with ONLY a JSON object — no markdown, no extra text:\n"
                        '{"folder":"TopicName","name":"short_description"}\n\n'
                        "folder: topic category, one or two words, TitleCase "
                        "(e.g. Food, Travel, People, Memes, Documents, Nature, "
                        "Politics, Finance, Art, Screenshots, Maps, Animals)\n"
                        "name: snake_case description without file extension, "
                        "max 5 words (e.g. pizza_dinner, golden_gate_bridge, "
                        "receipt_walmart, funny_cat_meme)\n"
                        "No spaces anywhere."
                    ),
                },
            ],
        }],
    )
    return json.loads(resp.content[0].text.strip())


def unique_dest(organized_root: str, folder: str, name: str, ext: str) -> str:
    folder_path = os.path.join(organized_root, folder)
    os.makedirs(folder_path, exist_ok=True)
    dst = os.path.join(folder_path, f"{name}{ext}")
    n = 1
    while os.path.exists(dst):
        dst = os.path.join(folder_path, f"{name}_{n}{ext}")
        n += 1
    return dst


# ── Mount helpers ─────────────────────────────────────────────────────────────

def is_mounted() -> bool:
    try:
        return bool(os.listdir(MOUNT_POINT))
    except OSError:
        return False


def mount_phone() -> bool:
    os.makedirs(MOUNT_POINT, exist_ok=True)
    # Try unmounting stale mount first
    os.system(f"fusermount -u {MOUNT_POINT} 2>/dev/null")
    ret = os.system(f"simple-mtpfs --device 1 {MOUNT_POINT} 2>/dev/null")
    return ret == 0 and is_mounted()


# ── Core logic ────────────────────────────────────────────────────────────────

def process_file(path: str, organized_root: str, state: dict):
    ext = Path(path).suffix.lower()
    if ext not in SUPPORTED_EXTS:
        return

    sig = file_sig(path)
    if state["processed"].get(path) == sig:
        return  # already handled

    print(f"  {os.path.basename(path)}", end="  ", flush=True)
    try:
        result  = analyze(path)
        folder  = result.get("folder", "Misc").strip().replace("/", "-").replace(" ", "_")
        name    = result.get("name",   "image").strip().replace("/", "-").replace(" ", "_")
        dst     = unique_dest(organized_root, folder, name, ext)
        shutil.copy2(path, dst)
        os.unlink(path)
        state["processed"][path] = sig
        print(f"→  {folder}/{os.path.basename(dst)}")
    except json.JSONDecodeError as e:
        print(f"[bad response: {e}]")
        state["processed"][path] = sig  # skip on next scan
    except Exception as e:
        print(f"[error: {e}]")
        state["processed"][path] = sig


def scan(state: dict):
    organized_root = os.path.join(MOUNT_POINT, ORGANIZED_DIR)
    for rel_dir in WATCH_DIRS:
        watch_path = os.path.join(MOUNT_POINT, rel_dir)
        if not os.path.isdir(watch_path):
            continue
        for root, dirs, files in os.walk(watch_path):
            # Don't re-process the output folder
            dirs[:] = [d for d in dirs if os.path.join(root, d) != organized_root]
            for fname in sorted(files):
                if fname.startswith("."):
                    continue
                process_file(os.path.join(root, fname), organized_root, state)


# ── Entry point ───────────────────────────────────────────────────────────────

def main():
    parser = argparse.ArgumentParser(description="Organize phone pictures with Claude vision")
    parser.add_argument("--once", action="store_true", help="Run one scan then exit")
    args = parser.parse_args()

    if not os.environ.get("ANTHROPIC_API_KEY"):
        sys.exit("Set ANTHROPIC_API_KEY before running.")

    print("Phone picture organizer")
    print(f"Output:  {MOUNT_POINT}/{ORGANIZED_DIR}")
    print(f"State:   {STATE_FILE}")
    if not args.once:
        print(f"Polling every {POLL_INTERVAL}s — Ctrl+C to stop")
    print()

    while True:
        if not is_mounted():
            print(f"[{time.strftime('%H:%M:%S')}] Phone not mounted, mounting...")
            if not mount_phone():
                print("  Could not mount — unlock phone & set USB to File Transfer, retrying in 15s")
                time.sleep(15)
                if args.once:
                    sys.exit(1)
                continue

        state = load_state()
        print(f"[{time.strftime('%H:%M:%S')}] Scanning...")
        try:
            scan(state)
        except OSError as e:
            print(f"  I/O error (phone disconnected?): {e}")
        finally:
            save_state(state)
        print(f"  Scan complete.")

        if args.once:
            break
        print(f"  Sleeping {POLL_INTERVAL}s...\n")
        time.sleep(POLL_INTERVAL)


if __name__ == "__main__":
    main()
