#!/usr/bin/env bash
# Mark the CURRENT state of the demo repos as the starting point that demo-reset.sh returns to.
# Run once when everything is the way you want it on stage (and again whenever you change
# the demo content on purpose). Tags origin/main of each demo repo as "demo-baseline".
source "$(dirname "$0")/lib.sh"
for r in "${DEMO_REPOS[@]}"; do
  d="$ROOT_DIR/$r"; [ -d "$d/.git" ] || die "$r not cloned (scripts/02-clone-all.sh)"
  git -C "$d" fetch --quiet origin main
  if [ -n "$(git -C "$d" status --porcelain)" ] || [ "$(git -C "$d" rev-parse HEAD)" != "$(git -C "$d" rev-parse origin/main)" ]; then
    die "$r has local changes or unpushed commits - push or discard them first, the baseline is what's on GitHub"
  fi
  git -C "$d" tag -f "$BASELINE_TAG" origin/main >/dev/null
  git -C "$d" push --quiet --force origin "refs/tags/$BASELINE_TAG"
  ok "$r: $BASELINE_TAG -> $(git -C "$d" rev-parse --short origin/main)"
done
ok "baseline recorded. demo-reset.sh will return every demo repo to exactly this."
