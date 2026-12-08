#!/usr/bin/env bash
#
# Assemble a writable runtime tree and launch Ikemen GO.
#
# The engine lives read-only in the Nix store. Ikemen GO expects chars/,
# data/, stages/, ... relative to the working directory, and it writes
# save/ at run time, so we build a disposable tree in .run/ out of
# symlinks: engine entries first, then game content on top. Nothing in
# .run/ is committed and nothing in the store is ever modified.
#
# Usage: ./scripts/run.sh [engine args...]

set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
game_dir=${GAME_DIR:-$repo_root/game}
run_dir=${RUN_DIR:-$repo_root/.run}

# Directories the game extends or overrides. Engine entries are linked
# first, then the matching game/ entry replaces it by name.
extended_dirs="chars data font stages external"

engine=${IKEMEN_ENGINE:-}
if [ -z "$engine" ]; then
  if [ -d "$repo_root/result/share/ikemen-go" ]; then
    engine=$repo_root/result
  else
    echo "==> building pinned Ikemen GO (nix build .#engine)"
    engine=$(cd "$repo_root" && nix build .#engine --no-link --print-out-paths)
  fi
fi

engine_root=$engine/share/ikemen-go
if [ ! -x "$engine_root/Ikemen_GO_Linux" ]; then
  echo "error: no Ikemen GO binary at $engine_root/Ikemen_GO_Linux" >&2
  echo "       set IKEMEN_ENGINE to a built engine, or run 'nix build .#engine'" >&2
  exit 1
fi

is_extended() {
  case " $extended_dirs " in
    *" $1 "*) return 0 ;;
    *) return 1 ;;
  esac
}

# The placeholder stage's spritesheet is generated, not committed (see
# .gitignore). It is byte-for-byte reproducible from its generator.
ensure_generated_assets() {
  local sff="$game_dir/stages/placeholder/placeholder.sff"
  [ -f "$sff" ] && return 0
  local python=${PYTHON:-}
  if [ -z "$python" ]; then
    python=$(command -v python3 || true)
  fi
  if [ -n "$python" ]; then
    echo "==> generating placeholder stage sprite sheet"
    "$python" "$repo_root/tools/make-placeholder-sff.py" "$sff"
    return 0
  fi
  echo "error: $sff is missing and no python3 was found to generate it" >&2
  echo "       run this from 'nix develop', or run tools/make-placeholder-sff.py directly" >&2
  return 1
}

ensure_generated_assets

mkdir -p "$run_dir"

# Everything the engine ships, linked read-only.
for entry in "$engine_root"/*; do
  name=$(basename "$entry")
  [ "$name" = "Ikemen_GO_Linux" ] && continue
  is_extended "$name" && continue
  ln -sfn "$entry" "$run_dir/$name"
done
ln -sfn "$engine_root/Ikemen_GO_Linux" "$run_dir/Ikemen_GO_Linux"

# Engine defaults, then game content on top (same name = game wins).
for dir in $extended_dirs; do
  mkdir -p "$run_dir/$dir"
  for source in "$engine_root/$dir" "$game_dir/$dir"; do
    [ -d "$source" ] || continue
    for entry in "$source"/*; do
      [ -e "$entry" ] || continue
      ln -sfn "$entry" "$run_dir/$dir/$(basename "$entry")"
    done
  done
done

# Engine runtime state (config, replays) needs a real writable directory.
mkdir -p "$run_dir/save"

cd "$run_dir"
exec ./Ikemen_GO_Linux "$@"
