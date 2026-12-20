import json
import os
import re
import subprocess
import sys
import zipfile
from urllib.parse import quote

REPO = os.environ.get("GITHUB_REPOSITORY", "D11D0-z/pd2-mods")
TAG = "updates"
BASE = f"https://github.com/{REPO}/releases/download/{TAG}"
META = f"https://raw.githubusercontent.com/{REPO}/meta"
SKIP = {"DLC"}
SKIP_SUFFIX = (".bak", ".log")
VERSION = re.compile(r'("version"\s*:\s*)("[^"]*"|-?[0-9][0-9.]*)')


def git(*args):
    return subprocess.check_output(["git", *args], text=True, encoding="utf-8").strip()


def slug(folder):
    return "pd2mods-" + re.sub(r"[^a-z0-9]+", "-", folder.lower()).strip("-")


def tracked_mods():
    raw = subprocess.check_output(["git", "ls-files", "-z"]).decode("utf-8", "surrogateescape")
    mods = {}

    for path in raw.split("\0"):
        parts = path.split("/", 1)

        if len(parts) == 2 and parts[0] not in SKIP:
            mods.setdefault(parts[0], []).append(parts[1])

    return {name: files for name, files in sorted(mods.items()) if "mod.txt" in files}


def read(path):
    with open(path, "rb") as handle:
        return handle.read().decode("utf-8", "surrogateescape")


def write(path, text):
    with open(path, "wb") as handle:
        handle.write(text.encode("utf-8", "surrogateescape"))


def skip_string(text, i):
    i += 1

    while text[i] != '"':
        i += 2 if text[i] == "\\" else 1

    return i + 1


def remove_key(text, key):
    match = re.search(r'"%s"\s*:\s*' % re.escape(key), text)

    if not match:
        return text, False

    end = match.end()

    if text[end] == "[":
        depth = 0

        while True:
            c = text[end]

            if c == '"':
                end = skip_string(text, end)
                continue

            depth += c == "["
            depth -= c == "]"
            end += 1

            if depth == 0:
                break
    elif text[end] == '"':
        end = skip_string(text, end)
    else:
        return text, False

    start = match.start()
    tail = re.match(r"\s*,", text[end:])

    if tail:
        end += tail.end()
        newline = re.match(r"[ \t]*\r?\n", text[end:])
        end += newline.end() if newline else 0
    else:
        head = re.search(r",\s*$", text[:start])

        if head:
            start = head.start()

    start = len(text[:start].rstrip(" \t"))

    return text[:start] + text[end:], True


def inject(folder):
    path = os.path.join(folder, "mod.txt")
    text = read(path)

    for key in ("updates", "simple_update_url"):
        while True:
            text, removed = remove_key(text, key)

            if not removed:
                break

    ident = slug(folder)
    block = (
        '\n\t"updates" : [ { "identifier" : "%s", "host" : { "meta" : "%s/%s.json" } } ],'
        % (ident, META, ident)
    )
    brace = text.index("{")
    text = text[: brace + 1] + block + text[brace + 1 :]
    write(path, text)


def stamp(text, tree):
    found = VERSION.search(text)

    if found:
        old = found.group(2).strip('"')
        new = f"{old}-{tree}" if old else tree

        return VERSION.sub(lambda m: f'{m.group(1)}"{new}"', text, count=1), new

    brace = text.index("{")

    return text[: brace + 1] + f'\n\t"version" : "{tree}",' + text[brace + 1 :], tree


def build(out, old):
    os.makedirs(os.path.join(out, "zips"), exist_ok=True)
    os.makedirs(os.path.join(out, "meta"), exist_ok=True)
    built = 0

    for folder, files in tracked_mods().items():
        tree = git("rev-parse", f"HEAD:{folder}")[:7]
        ident = slug(folder)
        text, version = stamp(read(os.path.join(folder, "mod.txt")), tree)
        previous = os.path.join(old, ident + ".json") if old else None

        if previous and os.path.exists(previous):
            try:
                if json.load(open(previous, encoding="utf-8"))[0]["version"] == version:
                    continue
            except (ValueError, KeyError, IndexError):
                pass

        meta = [
            {
                "ident": ident,
                "version": version,
                "download_url": f"{BASE}/{ident}.zip",
                "patchnotes_url": f"https://github.com/{REPO}/commits/main/{quote(folder)}",
            }
        ]

        with zipfile.ZipFile(os.path.join(out, "zips", ident + ".zip"), "w", zipfile.ZIP_DEFLATED) as archive:
            for rel in files:
                if rel.endswith(SKIP_SUFFIX):
                    continue

                if rel == "mod.txt":
                    archive.writestr(f"{folder}/mod.txt", text.encode("utf-8", "surrogateescape"))
                else:
                    archive.write(os.path.join(folder, rel), f"{folder}/{rel}")

        with open(os.path.join(out, "meta", ident + ".json"), "w", encoding="utf-8") as handle:
            json.dump(meta, handle, indent=1)

        built += 1

    print(f"built {built} mod(s)")


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--inject":
        for name in tracked_mods():
            inject(name)

        print("injected")
    else:
        build(sys.argv[1] if len(sys.argv) > 1 else "dist", sys.argv[2] if len(sys.argv) > 2 else None)
