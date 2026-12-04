#!/bin/sh
# Prints {projects, tasks} with every open task tagged «📈цели».
# `ticktick task filter` skips some tasks, so every project (and the inbox) is read in full, in parallel.
set -eu
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
projects=$(ticktick project list --json)
{ printf '%s' "$projects" | jq -r '.[].id'; echo inbox; } \
    | xargs -P 8 -I '{}' sh -c 'ticktick project data "$1" --json > "$2/$1.json"' _ '{}' "$dir"
cat "$dir"/*.json | jq -cs --argjson projects "$projects" \
    '{projects: $projects, tasks: [.[] | .tasks[]? | select(.status == 0 and ((.tags // []) | index("📈цели")))]}'
