"""Retrieve the official style for this paper without replacing a local file."""
from pathlib import Path
import hashlib
import urllib.request

from build import STYLE_SHA, STYLE_URL, verify_style


def main():
    folder = Path(__file__).resolve().parent
    path = folder / "jmlr2e.sty"
    if path.is_symlink():
        raise SystemExit("Expected a regular style file.")
    if not path.exists():
        with urllib.request.urlopen(STYLE_URL, timeout=45) as response:
            data = response.read(1_000_000)
        if hashlib.sha256(data).hexdigest() != STYLE_SHA:
            raise SystemExit("Upstream checksum mismatch. No file was written.")
        with path.open("xb") as output:
            output.write(data)
    verify_style(folder)
    print("Verified", path.name, STYLE_SHA)


if __name__ == "__main__":
    main()
