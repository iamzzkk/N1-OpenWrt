"""Stage a newer official ARM64 Full release only when its feed is ready."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import tempfile

def api(path):
    return json.loads(subprocess.check_output(["gh", "api", "repos/daeuniverse/" + path]))

def version(tag):
    match = re.fullmatch(r"v(\d+)\.(\d+)\.(\d+)(?:-beta\.(\d+))?", tag)
    if match:
        return (*map(int, match.groups()[:3]), match[4] is None, int(match[4] or 0))

def main():
    pins = Path("versions.env")
    current = dict(row.split("=", 1) for row in pins.read_text().splitlines())
    candidates = [r for r in api("honk/releases?per_page=100") if not r["draft"]
                  and version(r["tag_name"]) and version(r["tag_name"]) > version(current["HONK_VERSION"])]
    if not candidates:
        print("No newer stable or beta tag")
        return
    release = max(candidates, key=lambda r: version(r["tag_name"]))
    tag = release["tag_name"]
    name = f"honk-core-{tag}-aarch64-unknown-linux-musl-full.tar.gz"
    asset = next(a for a in release["assets"] if a["name"] == name)
    commit = api("openwrt-packages/commits/HEAD")["sha"]
    if not re.fullmatch("[a-f0-9]{40}", commit):
        raise ValueError("Invalid feed SHA")
    raw = f"https://raw.githubusercontent.com/daeuniverse/openwrt-packages/{commit}/honk/Makefile"
    if "," + tag + ")" not in subprocess.check_output(["curl", "-fsSL", raw], text=True):
        raise SystemExit(f"Feed not yet paired with {tag}, keeping current pins")
    with tempfile.TemporaryDirectory() as tmp:
        archive = Path(tmp) / name
        subprocess.run(["curl", "-fsSL", "--retry", "3", "-o", archive,
                        f"https://github.com/daeuniverse/honk/releases/download/{tag}/{name}"], check=True)
        digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        if asset.get("digest") != "sha256:" + digest:
            raise ValueError("Missing or mismatched release digest")
    pins.write_text(f"HONK_VERSION={tag}\nHONK_SHA256={digest}\nHONK_FEED_COMMIT={commit}\n")

if __name__ == "__main__":
    main()
