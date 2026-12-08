# Samurai Shodown 2019 Demake — Design Notes

Living document. Concept / pre-production.

## The one-sentence pitch

A 2D versus fighting game built in Ikemen GO that demakes *Samurai Shodown (2019)*: slow, deliberate, weapon-based combat where footsies are the whole game and a round is decided in three or four clean slashes.

## Design pillars

- **Slow by default.** Walking, not dashing. Every step forward is a commitment. No long combo strings, no juggles.
- **Footsies first.** Whiff punishing and spacing are the core skill. The interesting decision is *when to swing*, not how long a combo is.
- **Three or four slashes per round.** Damage per hit is enormous. A wrong guess costs a third of your life.
- **Weapon identity.** Big, readable reach differences between characters. Range is the character.
- **Nothing happens by accident.** No chip-heavy pressure, no vortex. If you lose, you lost a read.

## Reference mechanics to study (SamSho 2019)

- **Rage gauge** — builds from taking damage, not dealing it.
- **Rage Explosion** — spend the gauge for a burst/comeback window.
- **Weapon Flipping Technique** — disarms the opponent.
- **Lightning Blade** — the big super, only reachable through rage.
- **Deflect / parry** — high risk, high reward defensive answer.
- No air blocking, minimal chip.

Carries over to the demake: the feel of a few committed swings, the rage comeback, a defensive option that punishes reckless offence. Probably cut for v1: disarms and multiple supers.

## Why Ikemen GO

- Open source fighting engine written in Go, M.U.G.E.N-compatible content pipeline. Characters/stages authored as `.def` / `.cns` / `.air` / `.cmd`.
- **ZSS** (Zantei State Script) as an alternative syntax for character states.
- **Lua** embedded for everything outside the fight: menus, screenpack flow, game mode logic, match flow, external modules, hook system. Good place for rage gauge logic, custom lifebars, a demake-specific versus mode.
- Rollback netplay built in.
- Tradeoff: M.U.G.E.N-shaped engine, not a blank canvas. Feel is tuned through constants, hitdefs and timers.

## How "three or four slashes" is enforced

- Low life total relative to damage, e.g. 1000 life and 250–350 damage on a heavy slash.
- Long round timer so timeout is strategic, not default.
- Slow walk, no run/dash cancel, high recovery frames on whiffs.
- Pushback tuned so a blocked heavy returns to footsie range.
- Best of three rounds, short matches.

## Milestones

1. **Environment.** Nix flake pinning the toolchain plus a known-good Ikemen GO build. Vanilla engine boots with default screenpack.
2. **Bare versus mode.** Two characters on one stage, placeholder sprites, custom lifebar that reads as slashes remaining.
3. **Feel pass.** Slow walk, heavy whiffs, big damage, tuned hitstun and pushback.
4. **Systems pass.** Rage gauge and Deflect prototype via Lua + ZSS.
5. **Character identity.** Reach differences, one signature special each.
6. **Front end.** Custom title, select and result screens.

## Open questions

- Roster size for v1 — two is the honest answer.
- **Art pipeline** — hand-drawn sprites vs rendered from 3D. Undecided; use placeholders until decided.
- Scope — pure versus prototype, or arcade/story mode via Lua arcade paths later.
- Netplay — v1 or later?
- Title — needs a real name.
- Nix specifics — pure flake with engine vendored, or flake pinning Go and building the engine from a fixed commit.

## Log

- **2026-12-08** — First notes captured.
