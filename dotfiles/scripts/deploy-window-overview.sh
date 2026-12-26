#!/usr/bin/env bash
# Installs the window overview and the three-finger window switch into the live config. The
# installed copy is not a mirror of the repository, so a file is replaced only when it is still
# a version this change was built on: the one before the overview, or its first installed version.
set -euo pipefail
S="$(cd "$(dirname "$0")/../config" && pwd)"
L="${XDG_CONFIG_HOME:-$HOME/.config}"
B="$L/shoji-shell/.window-overview-backup"
declare -A base=(
    [shoji-shell/qmldir]=926bd3bb22e7b27eda358059e04e3e033b0334d6937cd2f818e459b3b0b81463
    [shoji-shell/shell.qml]=7fbefdf8595289346f18fa0a3e12a56d5b5c093f6249c90dfd07deca5bcd92ff
    [shojiwm/src/index.tsx]="01d9c493ca9f98732c56421600dd441db2a2ce30ef98ee1b1f3ccc8afb6cc420 859126a3457983d5c190ae8ac4823c5efb5786602a27407b5c4e1d11afa61cb0"
    [shojiwm/src/window-manager.ts]=dac512590c0d9b228f13671f17857dab39a8699545bbe6fdf95cdd4f6b99d1a7
)
# New files go in first: the panel reloads as soon as shell.qml changes.
new=(shoji-shell/Overview.qml shoji-shell/WindowOverview.qml shojiwm/src/overview.ts)
sum() { sha256sum "$1" | cut -d' ' -f1; }
copy=()
for f in "${!base[@]}"; do
    have=$(sum "$L/$f")
    [ "$have" = "$(sum "$S/$f")" ] && continue
    if [[ " ${base[$f]} " != *" $have "* ]]; then
        echo "Отказ: $L/$f изменён после подготовки этой правки. Ничего не тронуто." >&2
        exit 1
    fi
    copy+=("$f")
done
# The backup keeps the oldest version: the one from before the overview.
for f in "${copy[@]}"; do
    [ -e "$B/$f" ] && continue
    mkdir -p "$B/$(dirname "$f")"
    cp "$L/$f" "$B/$f"
done
for f in "${new[@]}" "${copy[@]}"; do cp "$S/$f" "$L/$f"; done
echo "Обзор окон установлен: заменено файлов — ${#copy[@]}. Прежние версии: $B"
echo "Нажми Super+Shift+R, чтобы композитор перечитал конфиг. Панель перечитывает свои файлы сама."
echo "Откат: cp -r $B/. $L/ && rm ${new[*]/#/$L/}  (и снова Super+Shift+R)"
