#!/bin/sh
# Prints {projects, tasks} with every open dated task outside the inbox, «Другое» and archived projects.
# `ticktick task filter` skips some tasks, so each project is read in full, in parallel.
set -eu
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
projects=$(ticktick project list --json | jq -c '[.[] | select(.closed != true and (.name | endswith("Другое") | not))]')
printf '%s' "$projects" | jq -r '.[].id' \
    | xargs -r -P 8 -I '{}' sh -c 'ticktick project data "$1" --json > "$2/$1.json"' _ '{}' "$dir"
cat "$dir"/*.json 2>/dev/null | jq -cs --argjson projects "$projects" \
    '{projects: $projects, tasks: [.[] | .tasks[]? | select(.status == 0 and .dueDate)]}'
