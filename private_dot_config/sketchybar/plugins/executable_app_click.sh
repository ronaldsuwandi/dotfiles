#!/usr/bin/env bash
# click on an app name: focus its only window, or list its windows in a popup
# args: one or more app keys ("…" passes several), or --floating for all floating windows
source "$HOME/.config/sketchybar/variables.sh"

# --leave <item>: clear its hover tint and close its popup, unless the pointer is still on the item
# or one of its rows.
# sketchybar also sends exits when a popup opens or between rows, so the event alone proves nothing
if [[ "$1" == "--leave" ]]; then
  HOST=$(sketchybar --query "$2")
  [[ "$(jq -r '.popup.drawing' <<<"$HOST")" == "on" ]] || { NAME="$2" SENDER=mouse.exited "$PLUGIN_DIR/hover.sh"; exit; }
  inside=$("$PLUGIN_DIR/pointer_on.sh" "$2" $(jq -r '.popup.items[]?' <<<"$HOST"))
  if [[ "$inside" == "false" ]]; then
    sketchybar --set "$2" popup.drawing=off
    NAME="$2" SENDER=mouse.exited "$PLUGIN_DIR/hover.sh"
  fi
  exit
fi

rows=()
while IFS= read -r line; do
  rows+=("$line")
done < <(paneru query state | jq -r --arg host "$NAME" '
  first(.virtual_workspaces[] | select(.active)) | .windows[]
  | select(if $ARGS.positional == ["--floating"] then .floating
      else .floating == false and ((.bundle_id // .app_name) | IN($ARGS.positional[])) end)
  | [.window_id, (if (.title // "") == "" then .app_name
      else (if .floating or $host == "app.more" then .app_name + ": " else "" end) + .title[0:60] end)] | @tsv' --args -- "$@")

WAS_OPEN=$(sketchybar --query "$NAME" | jq -r '.popup.drawing')
sketchybar --set '/^app\..*/' popup.drawing=off
[[ ${#rows[@]} -eq 0 ]] && exit

if [[ ${#rows[@]} -eq 1 ]]; then
  yabai -m window --focus "${rows[0]%%$'\t'*}"
  exit
fi
[[ "$WAS_OPEN" == "on" ]] && exit # second click closes

sketchybar --remove '/^app_window\..*/' >/dev/null 2>&1 # rows of the previous popup
ROW_HEIGHT=40
args=()
# 1px background pushed to the row's top edge = separator above every row but the first
line="background.drawing=on background.color=$OVERLAY_LIGHT background.height=1 background.y_offset=$((ROW_HEIGHT / 2 - 1)) background.corner_radius=0 label.color=$LABEL_COLOR"
hover="background.drawing=on background.color=$OVERLAY background.height=$ROW_HEIGHT background.y_offset=0 background.corner_radius=8 label.color=$WHITE"
first="app_window.${rows[0]%%$'\t'*}"
# separators only. entering a row starts from this, so one update moves the highlight
reset="--set '/^app_window[.].*/' $line --set $first background.drawing=off"
for ((i = 0; i < ${#rows[@]}; i++)); do
  row="${rows[i]}"
  id="${row%%$'\t'*}"
  # the next row's separator would show under the highlight's rounded corners
  next=""
  [[ -n "${rows[i+1]}" ]] && next="--set app_window.${rows[i+1]%%$'\t'*} background.drawing=off"
  args+=(--add item "app_window.$id" "popup.$NAME"
         --set "app_window.$id" label="${row#*$'\t'}" label.padding_left=20 label.padding_right=20 $line
               click_script="sketchybar --set $NAME popup.drawing=off; NAME=$NAME SENDER=mouse.exited $PLUGIN_DIR/hover.sh; yabai -m window --focus $id"
               script="case \"\$SENDER\" in mouse.entered) sketchybar $reset --set app_window.$id $hover $next ;; mouse.exited) $PLUGIN_DIR/app_click.sh --leave $NAME ;; esac"
         --subscribe "app_window.$id" mouse.entered mouse.exited)
done
args+=(--set "$first" background.drawing=off)
sketchybar "${args[@]}" --set "$NAME" popup.height=$ROW_HEIGHT popup.drawing=on

# rows are only as wide as their text: stretch all to the widest so the full row is clickable
width=$(for row in "${rows[@]}"; do sketchybar --query "app_window.${row%%$'\t'*}"; done |
  jq -s '[.[].bounding_rects[]?.size[0]] | max // 0 | ceil')
[[ "$width" -gt 0 ]] && sketchybar --set '/^app_window\..*/' width="$width"
