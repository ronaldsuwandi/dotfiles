#!/usr/bin/env bash
# pointer_on.sh <item>...: prints true if the mouse pointer is on any of the items, else false
# osascript is the slower fallback for when the compiled helper is missing or can't run
read -r x y < <("$HOME/.config/sketchybar/plugins/pointer" 2>/dev/null ||
  osascript -l JavaScript -e 'ObjC.import("CoreGraphics"); var p = $.CGEventGetLocation($.CGEventCreate(null)); p.x + " " + p.y')
for item in "$@"; do sketchybar --query "$item"; done |
  jq -s --argjson x "$x" --argjson y "$y" 'any(.[].bounding_rects[]?;
    $x >= .origin[0] and $x <= .origin[0] + .size[0] and $y >= .origin[1] and $y <= .origin[1] + .size[1])'
