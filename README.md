# samsho-demake

A 2D fighting game: a demake of *Samurai Shodown (2019)* built on
[Ikemen GO](https://github.com/ikemen-engine/Ikemen-GO). Slow, deliberate,
weapon-based combat where footsies are the whole game and a round is decided
in three or four clean slashes.

The design is in [docs/DESIGN.md](docs/DESIGN.md). Read that first.

**Status: milestone 1 — environment and repo skeleton.** The vanilla engine
boots against this repo's content: the default Ikemen GO screenpack plus a
placeholder stage. There is no gameplay work and no real character in here yet,
and that is deliberate.

## Requirements

- Linux x86-64 (the only platform the pinned engine artifact covers).
- [Nix](https://nixos.org/download) with flakes enabled
  (`experimental-features = nix-command flakes`). Nothing else — no system Go,
  no system SDL2, no manual engine download.
- A working OpenGL driver to actually see the game.

## Quick start

```sh
nix develop          # dev shell: Go 1.27, gcc, SDL2, FFmpeg 7, libxmp, the engine
make build           # nix build .#engine   -> ./result
make run             # ./scripts/run.sh     -> boots the engine
```

Or without the Makefile:

```sh
nix build .#engine
nix run .            # assembles the runtime tree and launches the engine
```

`make run` and `nix run .` both do the same thing: build a disposable `.run/`
tree out of the engine in the Nix store plus this repo's `game/` content, then
launch the engine from inside it. See [How the runtime tree is assembled](#how-the-runtime-tree-is-assembled).

## Layout

```
.
├── flake.nix / flake.lock   Nix pin: toolchain + engine artifact
├── Makefile                 the obvious commands (build, run, shell, clean)
├── scripts/run.sh           assembles .run/ and launches the engine
├── docs/DESIGN.md           the design notes
├── game/                    *** MY CONTENT — engine updates never touch this ***
│   ├── chars/               characters
│   ├── stages/              stages (placeholder/ for now)
│   ├── data/                select.def, later motif/screenpack overrides
│   └── external/            Lua mods, hooks, game-mode scripts
└── tools/                   content generators (placeholder spritesheet)
```

The split is engine vs. game:

- **The engine** is `data/` (system, common states, default screenpack,
  `select.def`), `chars/` (upstream samples), `stages/`, `font/`, `lib/`,
  `sound/`, `video/`. It lives read-only in the Nix store, at a pinned
  version, and is never edited or vendored into this repo.
- **The game** is everything under `game/`. It is the only thing in here that
  gets committed, and the only thing an engine bump can't overwrite.

## Where content goes

| What | Path | Referenced from |
| --- | --- | --- |
| Characters | `game/chars/<name>/<name>.def` + `.sff` `.air` `.cns`/`.zss` `.cmd` | `game/data/select.def` |
| Stages | `game/stages/<name>/<name>.def` + `<name>.sff` | `select.def`, `[ExtraStages]` |
| Roster / stage list | `game/data/select.def` | replaces the engine's |
| Screenpack, lifebars | `game/data/` (same file names as the engine's) | overlay, game wins |
| Lua mods, game modes | `game/external/mods/` | engine's `external/` hook system |

The default Ikemen GO screenpack (motif `data/ikemen1/`, `data/fight.def`,
`data/system.*`, `data/glyphs.sff`) ships with the engine. When the front end
gets customised, the changed files go in `game/data/` under the same names —
the runner prefers `game/` on a name collision, so the engine tree stays
pristine. Custom motifs get their own directory under `game/data/`.
`save/` (engine config, replays) is written to `.run/save/` and is never
committed.

## Why a pinned release artifact instead of vendoring or a source build

The question was: vendor the engine, or pull it from upstream at a fixed
commit/tag. **This repo pulls the upstream v1.0.0 Linux release artifact and
pins it by content hash.**

Why:

- **It is still reproducible.** `flake.nix` pins the tag *and* the sha256 of
  the archive, so the same input always yields the same engine bits. The hash
  is the one published in the v1.0.0 release's own `SHA256SUMS.txt`, so the
  artifact is verified against upstream rather than merely downloaded.
- **Vendoring loses.** A ~58 MB binary blob in git bloats history for a file
  that is fully described by a URL and a hash. Nothing about that is more
  reproducible than `fetchurl` with a pinned hash; it is the same bytes with a
  worse review story.
- **A source build in the Nix sandbox is the fragile option.** Per Ikemen's
  `BUILDING.md`, building it means Go 1.27 plus CGO against SDL2, libxmp and
  FFmpeg — and its `build.sh` defaults to building its own decoder-only libvpx
  and minimal FFmpeg. Doing that reproducibly inside a Nix derivation is a
  second, much larger packaging project (its own hashes, its own patch set),
  and it would be the least-tested part of milestone 1. Upstream's CI already
  produces that exact configuration; this flake reuses it and pins it.
- **The toolchain is pinned anyway.** `nix develop` gives you exactly Go
  1.27.4, gcc 16, pkg-config, nasm/yasm, SDL2, libxmp and FFmpeg 7 from the
  locked nixpkgs revision. If and when the engine needs patches, `build/build.sh`
  works in that shell against a clone at the same tag, and the packaging can
  move to a source derivation as a focused change.

The binary is dynamically linked upstream, so the derivation runs
`autoPatchelfHook` with the matching library set (FFmpeg 7, SDL2, libxmp, GL,
X11, GTK3) — the build fails loudly if a dependency is missing rather than
producing a binary that dies at runtime.

**To bump the engine:** change `ikemenVersion` (and the `url`/`hash`) in
`flake.nix`, run `nix build .#engine`, and if the hash is stale Nix prints the
correct one. Bump `flake.lock` (`nix flake update nixpkgs`) separately, as its
own reviewable change.

## How the runtime tree is assembled

Ikemen GO reads `chars/`, `data/`, `stages/` etc. relative to its working
directory, and writes `save/` there. The store is read-only, so
`scripts/run.sh`:

1. symlinks every engine entry into `.run/`,
2. creates `.run/chars`, `.run/data`, `.run/stages`, `.run/font`,
   `.run/external` as real directories holding symlinks — engine entries first,
   then `game/` entries on top, so a same-named game file wins,
3. makes a writable `.run/save/`, and launches the engine with `.run/` as cwd.

Delete `.run/` any time; it is rebuilt on the next run and is gitignored.

Because the engine's sample characters are still linked in, you can smoke-test
a match with the stock content while the roster is empty:

```sh
bash ./scripts/run.sh -p1 kfm -p2 kfm
```

## Placeholder content

`game/stages/placeholder/` is scaffolding, not art: a flat 320×240 gradient
with a ground band, generated by `tools/make-placeholder-sff.py` (SFF v1, one
RLE-compressed PCX sprite — no hand-drawn pixels anywhere). It exists so
milestone 1 has something the engine can load, and it is marked as a
placeholder in its `.def`.

The spritesheet itself is not committed: it is a generated artefact, so the
repo stays text-only and the diff stays reviewable. `scripts/run.sh` produces
it on first run (the dev shell and `nix run` both supply python3), and it is
gitignored. `python3 tools/make-placeholder-sff.py` regenerates it any time.

Replace the stage when the art pipeline is decided. `game/chars/` is
intentionally empty; the roster is milestone 2.

## Roadmap

From [docs/DESIGN.md](docs/DESIGN.md):

1. **Environment.** Nix flake pinning the toolchain plus a known-good Ikemen GO
   build. Vanilla engine boots with default screenpack. ← *this milestone*
2. **Bare versus mode.** Two characters on one stage, placeholder sprites,
   custom lifebar that reads as slashes remaining.
3. **Feel pass.** Slow walk, heavy whiffs, big damage, tuned hitstun and pushback.
4. **Systems pass.** Rage gauge and Deflect prototype via Lua + ZSS.
5. **Character identity.** Reach differences, one signature special each.
6. **Front end.** Custom title, select and result screens.
