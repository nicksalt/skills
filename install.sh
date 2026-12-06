#!/usr/bin/env bash
# Link this repo's skills into the folders coding agents read, so edits here are live everywhere.
#
#   ./install.sh            link skills/* and trial/* into all detected agent dirs
#   ./install.sh --dry-run  print what would change
#   ./install.sh --check    exit non-zero if any target is missing links or has stale entries
#
# Targets managed automatically:
#   - ~/.agents/skills               (Codex, Gemini CLI, OpenCode, Copilot CLI, `npx skills`)
#   - ~/.claude/skills               (Claude Code, plus $CLAUDE_CONFIG_DIR and extra profiles)
#   - ~/.gemini/config/skills        (Antigravity CLI / App / IDE, if ~/.gemini/config exists)
#   - ~/.t3/userdata/providers/antigravity/*/config/skills  (T3 Code Antigravity, if present)
#   - Any colon-separated directories in $EXTRA_SKILL_DIRS
#
# A real folder replaced at any target path is moved to ~/.agents/skills/.trash/replaced-<date>/
# first, never deleted. Retired skills (RETIRED) and broken symlinks pointing into this repo are
# cleaned from every target, and owned/retired entries are dropped from ~/.agents/.skill-lock.json
# so `npx skills update` does not bring them back.
set -euo pipefail
shopt -s nullglob

REPO="$(cd "$(dirname "$0")" && pwd)"
AGENTS="$HOME/.agents/skills"
LOCK="$HOME/.agents/.skill-lock.json"
TRASH="$AGENTS/.trash/replaced-$(date +%Y-%m-%d)"
DRY=0
CHECK=0

for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY=1 ;;
    --check|--status) DRY=1; CHECK=1 ;;
    -h|--help)
      sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "unknown option: $arg (use --dry-run, --check, or --help)" >&2
      exit 2
      ;;
  esac
done

RETIRED=(grill-me grill-with-docs to-spec to-tickets implement-spec improve-codebase-architecture
         diagnosing-bugs ask-matt setup-matt-pocock-skills t3-resume wizard
         benchmark-checklist)

TARGETS=()
TARGET_REALS=()

canonical_dir() { # path
  python3 -c 'import os, sys; print(os.path.realpath(os.path.expanduser(sys.argv[1])))' "$1"
}

add_target() { # dir
  local dir="${1%/}" real existing
  [[ -n "$dir" ]] || return
  real="$(canonical_dir "$dir")"
  for existing in "${TARGET_REALS[@]+"${TARGET_REALS[@]}"}"; do
    [[ "$existing" == "$real" ]] && return
  done
  TARGETS+=("$dir")
  TARGET_REALS+=("$real")
}

# 1. Shared open-standard layout (Codex, Gemini CLI, OpenCode, Copilot CLI) + default Claude Code.
add_target "$AGENTS"
add_target "$HOME/.claude/skills"

# 2. Extra Claude Code profiles ($CLAUDE_CONFIG_DIR, T3 Code claudeAgent homePaths, ~/.claude_*).
if [[ -n "${CLAUDE_CONFIG_DIR:-}" ]]; then
  add_target "${CLAUDE_CONFIG_DIR%/}/skills"
fi

T3_SETTINGS="$HOME/.t3/userdata/settings.json"
if [[ -f "$T3_SETTINGS" ]]; then
  while IFS= read -r hp; do
    [[ -n "$hp" ]] && add_target "${hp%/}/skills"
  done < <(python3 - "$T3_SETTINGS" <<'PY' 2>/dev/null || true
import json, os, sys
try:
    d = json.load(open(sys.argv[1]))
except Exception:
    sys.exit(0)
for inst in (d.get("providerInstances") or {}).values():
    if not isinstance(inst, dict):
        continue
    if inst.get("driver") == "claudeAgent":
        hp = (inst.get("config") or {}).get("homePath") or ""
        hp = os.path.expanduser(hp.strip())
        if hp:
            print(hp)
PY
  )
fi

for dir in "$HOME"/.claude_* "$HOME"/.claude-*; do
  [[ -d "$dir" ]] || continue
  base="$(basename "$dir")"
  case "$base" in
    *backup*|*.bak*) continue ;;
  esac
  if [[ -f "$dir/settings.json" && -d "$dir/skills" ]]; then
    add_target "$dir/skills"
  fi
done

# 3. Antigravity (standalone ~/.gemini/config + T3 Code managed --gemini-dir profiles).
if [[ -d "$HOME/.gemini/config" ]]; then
  add_target "$HOME/.gemini/config/skills"
fi
for cfg in "$HOME"/.t3/userdata/providers/antigravity/*/config; do
  [[ -d "$cfg" ]] && add_target "$cfg/skills"
done

# 4. User-specified extras (colon-separated).
if [[ -n "${EXTRA_SKILL_DIRS:-}" ]]; then
  IFS=':' read -r -a _extras <<< "$EXTRA_SKILL_DIRS"
  for d in "${_extras[@]+"${_extras[@]}"}"; do
    [[ -n "$d" ]] && add_target "$d"
  done
fi

DRIFT=0
CHANGED=0

run() { if (( DRY )); then echo "would: $*"; else "$@"; fi; }

trash_dest() { # path
  local p="$1" name parent tag dest i=1
  name="$(basename "$p")"
  parent="$(dirname "$p")"
  tag="${parent#"$HOME/"}"
  tag="${tag//\//_}"
  dest="$TRASH/$name.$tag"
  while [[ -e "$dest" || -L "$dest" ]]; do
    dest="$TRASH/$name.$tag.$i"
    i=$((i + 1))
  done
  echo "$dest"
}

to_trash() { # path
  local p="$1" dest
  if [[ -L "$p" ]]; then
    run rm "$p"
  elif [[ -e "$p" ]]; then
    dest="$(trash_dest "$p")"
    run mkdir -p "$TRASH"
    run mv "$p" "$dest"
  fi
}

link_skill() { # src dest
  local src="$1" dest="$2"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then return; fi
  DRIFT=$((DRIFT + 1))
  if (( CHECK )); then
    if [[ -L "$dest" ]]; then
      echo "drift: $dest -> $(readlink "$dest") (expected $src)"
    elif [[ -e "$dest" ]]; then
      echo "drift: $dest is a real directory/file (expected symlink -> $src)"
    else
      echo "drift: missing $dest"
    fi
    return
  fi
  to_trash "$dest"
  run ln -s "$src" "$dest"
  echo "linked $dest -> $src"
  CHANGED=$((CHANGED + 1))
}

for target in "${TARGETS[@]}"; do
  if (( ! CHECK )); then
    [[ -d "$target" ]] || run mkdir -p "$target"
  fi
done

names=()
for dir in "$REPO"/skills/*/ "$REPO"/trial/*/; do
  [[ -f "$dir/SKILL.md" ]] || continue
  name="$(basename "$dir")"; src="${dir%/}"
  names+=("$name")
  for target in "${TARGETS[@]}"; do
    link_skill "$src" "$target/$name"
  done
done

for target in "${TARGETS[@]}"; do
  [[ -d "$target" ]] || continue
  # Retire explicitly listed skills.
  for name in "${RETIRED[@]}"; do
    if [[ -e "$target/$name" || -L "$target/$name" ]]; then
      DRIFT=$((DRIFT + 1))
      if (( CHECK )); then
        echo "drift: retired $target/$name still present"
      else
        to_trash "$target/$name"
        echo "retired $name from $target"
        CHANGED=$((CHANGED + 1))
      fi
    fi
  done
  # Remove any dangling symlink that points into this repo (renamed/deleted skills).
  for entry in "$target"/*; do
    [[ -L "$entry" && ! -e "$entry" ]] || continue
    entry_name="$(basename "$entry")"
    is_retired=0
    for r in "${RETIRED[@]}"; do
      [[ "$r" == "$entry_name" ]] && { is_retired=1; break; }
    done
    (( is_retired )) && continue
    dest_target="$(readlink "$entry")"
    case "$dest_target" in
      "$REPO"/*)
        DRIFT=$((DRIFT + 1))
        if (( CHECK )); then
          echo "drift: broken repo link $entry -> $dest_target"
        else
          run rm "$entry"
          echo "pruned broken link $entry -> $dest_target"
          CHANGED=$((CHANGED + 1))
        fi
        ;;
    esac
  done
done

if [[ -f "$LOCK" ]]; then
  lock_hits="$(python3 - "$LOCK" "${names[@]}" "${RETIRED[@]}" <<'PY'
import json, sys
path, drop = sys.argv[1], set(sys.argv[2:])
d = json.load(open(path))
removed = [k for k in list(d.get("skills", {})) if k in drop]
print(len(removed))
PY
  )"
  if (( lock_hits > 0 )); then
    DRIFT=$((DRIFT + lock_hits))
    if (( CHECK )); then
      echo "drift: $LOCK still lists $lock_hits owned/retired skills"
    elif (( DRY )); then
      echo "would: drop $lock_hits owned/retired entries from $LOCK (backup alongside)"
    else
      cp "$LOCK" "$LOCK.bak-$(date +%Y%m%d%H%M%S)"
      python3 - "$LOCK" "${names[@]}" "${RETIRED[@]}" <<'PY'
import json, sys
path, drop = sys.argv[1], set(sys.argv[2:])
d = json.load(open(path))
removed = [k for k in list(d.get("skills", {})) if k in drop]
for k in removed:
    del d["skills"][k]
json.dump(d, open(path, "w"), indent=2)
print(f"lock: dropped {len(removed)} entries now owned by this repo")
PY
      CHANGED=$((CHANGED + lock_hits))
    fi
  fi
fi

echo "targets (${#TARGETS[@]}):"
for target in "${TARGETS[@]}"; do
  echo "  - $target"
done

if (( CHECK )); then
  if (( DRIFT > 0 )); then
    echo "check failed: $DRIFT issue(s) found across ${#TARGETS[@]} targets (run ./install.sh to fix)"
    exit 1
  fi
  echo "ok: ${#names[@]} skills in sync across ${#TARGETS[@]} targets"
else
  echo "done: ${#names[@]} skills linked from $REPO across ${#TARGETS[@]} targets ($CHANGED changes)"
fi
