#!/usr/bin/env bash
# Installs widget groups into the live shell copy. The installed copy is not a mirror of the
# repository, so a file is replaced only when it is still the version this change was built on.
set -euo pipefail
S="$(cd "$(dirname "$0")/../config/shoji-shell" && pwd)"
L="${XDG_CONFIG_HOME:-$HOME/.config}/shoji-shell"
B="$L/.widget-groups-backup"
declare -A base=(
    [WidgetLayoutState.js]=ed6628618f2bff33aae1706dbb123a4059af89a39f8195d7f6e1849509c9e296
    [WidgetLibraryState.js]=9085718f29bded2e0e0781e6c16f2c1bb58aae8c3dabff0b902a47e597871b96
    [WidgetLayouts.qml]=4cf184ce2103abad7e56b30cb4719abc96a494cda49454cddb5daec050c8a38e
    [WidgetWaveLoader.qml]=201349fc4c3bd9be35de1abe1b8e8a182fb484ae2b702aaf9bf4fb1c3c2d7f0e
    [WallpaperScreen.qml]=d5bfb95ca1a67703eb0ff91ee703aca30d02eb6f8bec277699d0610b12d46b96
    [WidgetLayoutEditor.qml]=9cce0364fdbad1ac63fa0335b9a652ae9943fe31a81bd092a415aac47f9af41d
    [WidgetLayoutCanvas.qml]=267fe9d43b9a71f9df65636eb9fedb87805ccaeb7c9bd220ee6f8df24b375e31
    [qmldir]=fd146c889de35c7fa020934c2af573bb8c53297773404fb5e16c02060130b671
    [shell.qml]=03e0dd4d182915c518cd773a6d42c6824bf7e80310616efd58ecb96dd9c6a2f2
)
sum() { sha256sum "$1" | cut -d' ' -f1; }
copy=()
for f in "${!base[@]}"; do
    have=$(sum "$L/$f")
    [ "$have" = "$(sum "$S/$f")" ] && continue
    if [ "$have" != "${base[$f]}" ]; then
        echo "Отказ: $L/$f изменён после подготовки этой правки. Ничего не тронуто." >&2
        exit 1
    fi
    copy+=("$f")
done
mkdir -p "$B"
for f in "${copy[@]}"; do cp "$L/$f" "$B/$f"; done
cp "$S/WidgetGroupTabs.qml" "$L/"
for f in "${copy[@]}"; do cp "$S/$f" "$L/$f"; done
echo "Группы виджетов установлены: заменено файлов — ${#copy[@]}. Прежние версии: $B"
echo "Откат: cp $B/* $L/ && rm $L/WidgetGroupTabs.qml"
