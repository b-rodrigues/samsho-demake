# `game/` — the demake's content

Everything the game *is* lives here. Nothing in this directory is ever
overwritten by an engine update, because the engine is a separate, read-only
tree (see the README).

Ikemen GO looks for content by name relative to the process working
directory, so `scripts/run.sh` builds a disposable `.run/` tree that links
the engine in first and lays these directories on top. Same name = game wins.

```
game/
├── chars/      characters — <name>/<name>.def, .sff, .air, .cns/.zss, .cmd
├── stages/     stages — <name>/<name>.def + <name>.sff
├── data/       select.def and (later) motif overrides, Lua modules
└── external/   external modules: Lua mods, hooks, game-mode scripts
```

Not here yet, deliberately:

- `chars/` is empty. The roster is milestone 2.
- `stages/placeholder/` is generated scaffolding, not art.

Anything under `save/` is engine runtime state (config, replays) and is
written to `.run/save/`, never committed.
