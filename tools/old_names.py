"""The names of D5Star 0.17 a project still writes, by the guide of the migration (T20a).

The table "O que não existe mais" of `docs/archive/GUIA-0.18.md` is the list, the same one the suite reads to know the
library writes none of them: a name in backticks in its first column is code (`big_thing`, `.above`, `Table`), and
a name in quotes is a key of the content (`"def"`). This counts, in a game or a lib, the lines of code that still
write each name (its .gd, with the comments and the texts left out) and the keys its content still writes (its
.json), so the session that migrates sees what is left.

    python addons/d5star/tools/old_names.py .               in a game, from its root
    python tools/old_names.py ../k3n/ManoelComposer         from the library
    python tools/old_names.py <folder> --files              and the files of each name

The code of other projects is left out: the folders `addons`, `engine`, `.godot` and `.git`.
"""
import argparse
import re
import sys
from pathlib import Path

GUIDE = Path(__file__).resolve().parent.parent / "docs" / "archive" / "GUIA-0.18.md"
TABLE = "O que não existe mais"
SKIP = {"addons", "engine", ".godot", ".git"}
TEXT = re.compile(r"\"[^\"]*\"|'[^']*'")
# An id of the content whose type is in lower case (D19): the first word of an id is its type, in CamelCase.
UNTYPED = re.compile(r'"id"\s*:\s*"[a-z][a-z0-9_]*\.')
UNTYPED_ROW = "id com o tipo em minúsculas"


def names(guide: Path = GUIDE) -> list[str]:
    """The names of the table, in its order, as the guide writes them."""
    out: list[str] = []
    inside = False
    for line in guide.read_text(encoding="utf-8").splitlines():
        if line.startswith("#"):
            inside = TABLE in line
        elif inside and line.startswith("|") and not line.startswith("|---"):
            out += re.findall(r"`([^`]+)`", line.split("|")[1])
    return out


def pattern(name: str) -> re.Pattern:
    """What finds a name: a key of the content where a JSON writes it, a name of code as a whole word."""
    if name.startswith('"'):
        return re.compile(re.escape(name) + r"\s*:")
    if name.startswith("."):
        return re.compile(re.escape(name) + r"\b")
    return re.compile(r"(?<![\w])" + re.escape(name.rstrip("()")) + r"\b")


def code_of(line: str) -> str:
    """A line of GDScript with its texts emptied and its comment cut."""
    return TEXT.sub('""', line).split("#")[0]


def count(root: Path) -> dict[str, list[str]]:
    """For each name, the places that still write it: `file:line`."""
    found: dict[str, list[str]] = {n: [] for n in names()}
    finders = {n: pattern(n) for n in found}
    for path in sorted(root.rglob("*")):
        if not path.is_file() or SKIP & set(path.relative_to(root).parts):
            continue
        if path.suffix not in (".gd", ".json"):
            continue
        rel = path.relative_to(root).as_posix()
        for at, line in enumerate(path.read_text(encoding="utf-8", errors="ignore").splitlines(), 1):
            text = code_of(line) if path.suffix == ".gd" else line
            for name, finder in finders.items():
                if name.startswith('"') != (path.suffix == ".json"):
                    continue
                hits = len(finder.findall(text))
                found[name] += [f"{rel}:{at}"] * hits
            if path.suffix == ".json":
                found.setdefault(UNTYPED_ROW, [])
                found[UNTYPED_ROW] += [f"{rel}:{at}"] * len(UNTYPED.findall(line))
    return found


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("root", type=Path, help="the folder of the game or the lib")
    ap.add_argument("--files", action="store_true", help="list the files of each name")
    args = ap.parse_args()
    found = count(args.root.resolve())
    left = {n: at for n, at in found.items() if at}
    if not left:
        print("nenhum nome da 0.17: nada a migrar")
        return 0
    print("| Nome | Quantas | Arquivos |\n|---|--:|--:|")
    for name, at in sorted(left.items(), key=lambda kv: -len(kv[1])):
        label = name if name == UNTYPED_ROW else f"`{name}`"
        print(f"| {label} | {len(at)} | {len({a.rsplit(':', 1)[0] for a in at})} |")
    print(f"\n{sum(len(at) for at in left.values())} no total, em {len(left)} nomes")
    if args.files:
        for name, at in left.items():
            files: dict[str, int] = {}
            for a in at:
                files[a.rsplit(":", 1)[0]] = files.get(a.rsplit(":", 1)[0], 0) + 1
            print(f"\n`{name}`: " + ", ".join(f"{f} ({n})" for f, n in sorted(files.items())))
    return 1


if __name__ == "__main__":
    sys.exit(main())
