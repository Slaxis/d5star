# D5Star

A data-driven game library for Godot 4.7, mounted by games as a git submodule at `res://addons/d5star/`.
`README.md` is the reference; `.claude/flow.md` is how it is planned, written, versioned and released.

**Where it is changed.** Only in the clone `Gaming/d5star`, by the Claude Code session opened in `Gaming/`.

**If you are reading this inside a game** (`<game>/addons/d5star`): this folder is another project's code. Read
it, never edit it, never commit in it. What the game needs from the engine is a request: a row `R<n>` in the
table `| Id | Para | Pedido | Espera | Estado |` of the game's own `docs/ROADMAP.md`, to `d5star`, with the
author's words. The engine's session adopts it, releases a version with the tag `v<version>`, and the game then
moves its submodule to that tag.
