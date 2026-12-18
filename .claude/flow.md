# Flow · D5Star

What is this project's, for the Flow skills (`~/.claude/skills/flow/contract.md`). When this file and a skill
disagree, this file wins here.

## What it is

D5Star is a data-driven game library for Godot 4.8: everything a game defines lives in JSON, and the engine's code
never knows the name of anything of a game. Games mount it as a git submodule at `res://addons/d5star/`, pinned to a
tag. `README.md` is the reference.

It is changed **only here**, in `Gaming/d5star`, by the session opened in `Gaming/` (the head of the workspace,
`Gaming/.claude/flow-workspace.json`). A game never edits its `addons/d5star`: it asks with a row `R<n>` of its own
roadmap, to `d5star`. `flow.py --inbox` shows the requests, and `/roadmap` adopts each as an item whose row carries
`<game>:R<n>`. The preset is `indie`, `ship: direct` ([D] 2026-12-03, after PR #1: "o fluxo de PR nao faz sentido no /flow indie"):
the author is alone and no PR has a reviewer, so `/feature` merges each feature into `dev` with a merge commit that
cites its id, and the author's hand test of `dev` is the gate. The history the games read is those merges and the tags.

## Where things live

| Path | What |
|---|---|
| `plugin.cfg`, `plugin/` | the EditorPlugin: it registers the 5 autoloads; `plugin.cfg` holds the version |
| `engine.json` | the lib's own layout: parsers, loaders, validators, operators, the natives |
| `globals/` | the autoloads (`Log`, `Drive`, `God`, `The`, `I18n`) and what they own |
| `thing/` | Thing, Mechanic, Event, Effect, Universe, Tag, Species, StarThing; the catalog that builds them |
| `resources/` | the managers: modules, defs, paths, assets; `content/`, the format of the content (`Content`, the operators of the merge) |
| `scene/`, `game/` | View, ViewHost, the scene flow; `scene/node/`, the shelf of nodes a StarThing mounts (Thing2D and its kin); `game/game.tscn`, where a game boots |
| `channel/`, `media/`, `util/` | the channel, chroma and palette, `D5` (the d5*), `SeedRng` and `Kept`, a table the boot fills and every thread reads (D28) |
| `README.md` | the reference, in Portuguese |
| `docs/ROADMAP.md`, `docs/CHECKLIST.md` | the plan |
| `docs/SPEC.md` | the doc of decisions: the author's spec (`[D]`) and the head's proposals (`[P]`), one section per round; the sections keep their numbers |
| `docs/archive/` | what was done and stays for reference: `GUIA-0.18.md`, the migration from 0.17 (T20a), which `test_guide` and `old_names.py` still read |
| `tools/` | `host.py`, the D5Star Demo; `old_names.py`, what a project still writes of 0.17, by the guide |

## Ids and areas

`D`: the engine. `T`: tools and process. `T1` is the author's hand test. Commits before Flow cite the ids of the
game that asked (`J204` of Scrap Tribes, `C18` of Pocket Festival); from now on a commit cites this roadmap's id, and
the request it answers.

## How behavior is written

- Generic or it does not enter: if it would not make sense in an unrelated game, it is the game's. No id, path,
  number or sentence of a game.
- Data first: a new capability is read from JSON (`engine.json`, the game's `d5star.json`, a Thing), and a
  validator warns at boot of what is written wrong, with the Thing and the file.
- GDScript, Godot official style: tabs, `snake_case`, `PascalCase` classes, type hints everywhere. Autoloads
  declare no `class_name`.
- Every `class_name` is global. A new one enters the list **Nomes reservados** of `README.md`, with its count.
- The layout invariants of `README.md` hold: the lib locates itself from `globals/drive/drive.gd` and
  `plugin/d5star_plugin.gd`, and lives exactly at `res://addons/d5star/`.
- **The rally goes first** ([D] 2026-12-03, "o rally eh o nosso mock game"): a feature that changes what a game
  uses changes the demo's `rally` (`tests/game/`) to use it, in the same branch, and records its match again when
  the match changes. The rally is the first game of every new capability, so the cost of a change shows there
  before a game pays it.
- **The rally is the box of tests, not a hand test** ([D] 2026-12-03, "nao vou testar o rally que é o game só pra
  provar os testes [...] mas mantenha o rally como nosso box de testes pra garantir a lib"): the suite on the rally
  guards the lib; the author's hand test (`T1`) is in his own games, sw1 and pf, and their breaks come back as
  `/test-notes`. A report's **Teste** names what to look at in a game, never steps on the rally.
- What a game reads is API: a key, a hook, a `class_name`, a native's path. Changing one is a breaking change:
  it moves `y`, and its merge commit says what each game has to change.

## Validation

The library runs with no game in the D5Star Demo (`T3`, `README.md`, "A demo"): `python tools/host.py` builds it in
`Gaming/k3n/D5StarDemo`, with the library mounted at `addons/d5star` by a junction, and its game lives in
`tests/game/`. Every change runs, and must leave green:

```
python tools/host.py --run res://addons/d5star/tests/run.tscn
```

The same suite runs on GitHub at every push to `dev`, `main` and `feature/*` (`T21`, `.github/workflows/suite.yml`),
on Linux, with the Godot of `GODOT_VERSION` in that file: moving Godot is a commit there, not Steam's update. A red run
there is red here.

A script error, a warning, or a scene that does not quit in 120 s is red. A change to the bus, the events or the
Things' talk (D5 to D10) also runs `tests/bench.tscn`: more than 1.25 times the kept median is red (`T18`). A change that alters the match on purpose
records it again (`--run ... run.tscn record`) and says so in its commit. A change a game reads is still proved in
that game too, by its session or the author: its submodule at the feature branch, its suite and its boot.

The shape of the code is checked too (`docs/SPEC.md`, section 26; the author, 2026-12-17): before a `/feature` or a
`/release` closes a change to a class, a layer or a door, run the `/d5` skill of the workspace
(`python ../.claude/skills/d5/scripts/d5.py`, read-only) and carry what it finds in the report: a file of the lib over
the ceiling that the change made larger, or a new call below the object layer, is said first. The action plan of a
release takes each game's table from it.

## Version and build

- The version is `version=` of `plugin.cfg`. A release is the tag `v<version>` on `main`, pushed: the tag is what a
  game pins and what `flow.py` reads to say a delivery is in use.
- A batch merged moves `y` and zeroes `z`; one feature alone, or one redone after its test, moves `z`.
- There is no build: the lib is its source.
- **The atlas** ([D] 2026-12-05 "isso é nivel lib"): at each tag, the head draws `docs/uml/` from the tag, from
  `Gaming/`, `python -B .claude/skills/uml/scripts/libs.py d5star --ref v<version>`, and commits the pages on `dev`
  (`T<n>: o atlas da v<version>`). The tool is the workspace's `/uml`; a game draws only its own atlas.

## Commits

In Portuguese, as the history: a sentence that says what the lib does now. They start with the ids
(`D3: o Drive acha o módulo que uma lib traz`), and one that answers a request names it (`pf:R1`). A release is
`Versão x.y.z: <o que ela traz>`. **Pushing a feature branch and `dev` is the author's standing word** ([D] 2026-12-03):
`/feature` pushes when it closes. The release into `main` and its tag still wait for `/release --close --act` or the
author's word. `gh` is not installed.

## Subagents

No recipe yet: serial, in the main session.

## Closing report

To the author, in Portuguese: what changed, the version and the tag, what breaks (if anything) and, for each game
of the workspace that uses the lib, the request it closes and the line its session runs to take the delivery:
`git -C addons/d5star fetch --tags && git -C addons/d5star checkout v<version>`, then `git add addons/d5star`.
