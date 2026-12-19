"""Generate and validate the assets, optionally rebuild the MVS update."""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parent
BASE = "7c3b10fbfb715b120e2686c250911f6a9f05b8a7d23dab8656caad2be33ea356"
ROM = "Venturi-France-25-v1.02-MVS.neo"


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", type=Path, help="Local 0.95 image, read only")
    parser.add_argument("--vasm", default="vasmm68k_mot")
    parser.add_argument("--sjasmplus", default="sjasmplus")
    parser.add_argument("--art", action="store_true", help="Regenerate the artwork with Node.js")
    args = parser.parse_args()
    if not __debug__ or os.environ.get("PYTHONOPTIMIZE"):
        parser.error("Use Python without optimization to preserve all checks.")
    out = ROOT / "build" / ROM
    if args.base:
        if not args.base.is_file() or sha(args.base) != BASE:
            parser.error("Expected the original 0.95 MVS image, SHA-256 " + BASE)
        if out.exists():
            parser.error(f"Move {out} before rebuilding.")
        for flag in ("vasm", "sjasmplus"):
            exe = shutil.which(getattr(args, flag))
            if not exe:
                parser.error(f"Cannot find {flag}. Set --{flag} to the assembler path.")
            setattr(args, flag, str(Path(exe).resolve()))

    with tempfile.TemporaryDirectory() as folder:
        tmp = Path(folder)

        def run(*cmd):
            subprocess.run(cmd, check=True, cwd=tmp, env=dict(
                os.environ, PYTHONIOENCODING="utf-8", SJASMPLUS=args.sjasmplus))

        for pattern in ("*.s", "*.asm", "*.idx", "*.json", "stock.bin", "modele.vtc",
                        "atelier/reserve.bin", "essais/*.json"):
            for src in ROOT.glob(pattern):
                dst = tmp / src.relative_to(ROOT)
                dst.parent.mkdir(exist_ok=True)
                shutil.copyfile(src, dst)

        run(sys.executable, ROOT / "musique/rythme.py")
        run(sys.executable, ROOT / "musique.py")
        if args.art:
            run("node", ROOT / "arrivee.js")
            for name in ("couleurs.json", "piste.idx", "titre.idx", "finale.idx"):
                assert sha(tmp / name) == sha(ROOT / name), name
            print("Indexed artwork OK")
        if not args.base:
            return

        run(sys.executable, ROOT / "construire.py", args.vasm, args.base.resolve())
        expected = (ROOT / "film.sha").read_text().strip()
        candidate = tmp / "film.neo"
        assert sha(candidate) == expected
        run(sys.executable, ROOT / "circuits.py")
        for f in (tmp / "Traces").iterdir():
            assert f.read_bytes() == (ROOT / "Traces" / f.name).read_bytes(), f.name
        out.parent.mkdir(exist_ok=True)
        with out.open("xb") as dest, candidate.open("rb") as src:
            shutil.copyfileobj(src, dest)
        assert sha(out) == expected
        print("Verified", out, expected)


if __name__ == "__main__":
    main()
