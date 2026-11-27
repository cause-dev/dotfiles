#!/usr/bin/env bash
set -euo pipefail

EXCLUDE_FILES=("LICENSE" "cosign.pub" ".gitignore" "*.lock" "package-lock.json" "*.log")
MAX_BYTES=100000   # skip files bigger than ~100 KB

if [[ ${1:-} == "-c" ]]; then
  exec "$0" | wl-copy
fi

git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
  || { echo "Not inside a git repo" >&2; exit 1; }

list() { git ls-files --cached --others --exclude-standard | sort; }

echo "===== DIRECTORY TREE ====="
list | tree --fromfile -a

echo -e "\n===== FILE CONTENTS ====="
list | while IFS= read -r f; do
  [[ -f $f ]] || continue            # deleted but not yet committed
  base=${f##*/}

  skip=0
  for p in "${EXCLUDE_FILES[@]}"; do
    [[ $base == $p ]] && { skip=1; break; }
  done
  (( skip )) && continue

  [[ -s $f ]] || continue                              # empty file
  grep -Iq . "$f" || continue                          # binary file
  if (( $(stat -c %s "$f") > MAX_BYTES )); then
    printf '\n--- %s (skipped: too large) ---\n' "$f"
    continue
  fi

  printf '\n--- %s ---\n' "$f"
  cat "$f"
done
