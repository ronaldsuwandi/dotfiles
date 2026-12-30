#!/usr/bin/env bash

LOCKFILE="/tmp/sketchybar_list_apps.lock"
PENDING="/tmp/sketchybar_list_apps.pending"
SIDE_FONT_SIZE_CACHE="/tmp/sketchybar_side_font_size"

# before the lock, so the recheck happens even if another run is the updater
[[ "$SENDER" == "system_woke" || "$SENDER" == "display_change" ]] && rm -f "$SIDE_FONT_SIZE_CACHE"

# every event marks work as pending, then tries to become the updater.
# if someone else holds the lock, they'll see $PENDING and do another pass —
# events are coalesced, never dropped (this was the stuck-floating bug).
touch "$PENDING"
if ! mkdir "$LOCKFILE" 2>/dev/null; then   # mkdir is atomic, unlike touch
  # a killed or hung updater never unlocks: take over once its lock is 5s old
  now=$(date +%s)
  (( now - $(stat -f %m "$LOCKFILE" 2>/dev/null || echo "$now") > 5 )) || exit 0
  rmdir "$LOCKFILE" 2>/dev/null
  mkdir "$LOCKFILE" 2>/dev/null || exit 0
fi
trap 'rmdir "$LOCKFILE"' EXIT

source "$HOME/.config/sketchybar/variables.sh" # Loads all defined colors

while [ -f "$PENDING" ]; do
rm -f "$PENDING"
sleep 0.05
touch -c "$LOCKFILE" # still alive, see the stale check

# lid closed (clamshell, external-only) is the only case where the notch isn't in play
# ponytail: clamshell state rarely changes, only recheck on wake/display change/first run (see top).
# cache file holds the resolved SIDE_FONT_SIZE value itself (10.5 clamshell / 9.0 notch), not raw ioreg output
if [[ ! -s "$SIDE_FONT_SIZE_CACHE" ]]; then
  IOREG_OUT=$(ioreg -r -k AppleClamshellState -d 4 2>/dev/null)
  [[ "$IOREG_OUT" == *'"AppleClamshellState" = Yes'* ]] && echo 10.5 > "$SIDE_FONT_SIZE_CACHE" || echo 9.0 > "$SIDE_FONT_SIZE_CACHE"
fi
SIDE_FONT_SIZE=$(<"$SIDE_FONT_SIZE_CACHE")
: "${SIDE_FONT_SIZE:=9.0}" # default to 9.0 (notch, non-clamshell) if the cache is somehow still missing/empty

# paneru now reports floating (unmanaged) windows inline via the `floating`
# flag, and tracks focus correctly even onto floating windows — no more
# cross-referencing yabai to tell tiled from floating.
STATE=$(paneru query state)

app=(
  background.height=$APP_BG_HEIGHT
  background.border_width=$APP_BORDER_WIDTH
  background.corner_radius=$APP_CORNER_RADIUS
  label.padding_left=10
  label.padding_right=12
  label.color=$ICON_COLOR
  drawing=on
)

# line 1: floating names, line 2: window count, then one line per tiled window (id, focused, app name)
# in the order paneru reports them. native tabs (Finder) come as windows sharing a column and row,
# active tab first, so those count as one window
fields=()
while IFS= read -r line; do
  fields+=("$line")
done < <(jq -r '
  (.active.focused_window_id // 0) as $fid
  | first(.virtual_workspaces[] | select(.active == true)) | .windows as $windows
  | ($windows | map(select(.floating == false)) | group_by([.column // .window_id, .row])) as $tiled
  | ($windows | map(select(.floating == true))
     | reduce .[] as $w ({}; . + {($w.bundle_id): $w.app_name}) | [.[]] | join("  |  ")),
    (($windows | map(select(.floating == true)) | length) + ($tiled | length) | tostring),
    ($tiled[] | [.[0].window_id, any(.[]; .window_id == $fid), .[0].app_name] | @tsv)
' <<<"$STATE")

apps_float="${fields[0]}"
window_count="${fields[1]}"

app_args=()
# item, focused, label, then the window ids its click covers (none = hide the item)
set_app() {
  local item="$1" focused="$2" label="$3" ids="$4"
  if [[ -z "$ids" ]]; then
    app_args+=(--set "$item" drawing=off popup.drawing=off label.background.color=0x00000000) # a hidden item gets no mouse.exited
    return
  fi
  app_args+=(--set "$item" "${app[@]}" label="$label" background.drawing=on
             click_script="$PLUGIN_DIR/app_click.sh $ids")
  if [[ "$focused" == "true" ]]; then
    app_args+=(background.color=$OVERLAY label.color=$WHITE label.font.size=$FONT_SIZE
               label.background.color=0x00000000) # drop the hover tint, see hover.sh
  else
    app_args+=(background.color=0x00000000 label.font.size=$SIDE_FONT_SIZE
               label.padding_left=6 label.padding_right=6)
  fi
}

for ((i = 1; i <= APP_SLOTS; i++)); do
  IFS=$'\t' read -r id focused name <<<"${fields[i+1]}"
  set_app "app.$i" "$focused" "$name" "$id"
done

# windows that didn't fit share one "…" item, highlighted if one of them is focused
more_ids="" more_focused=false
for line in "${fields[@]:APP_SLOTS+2}"; do
  IFS=$'\t' read -r id focused name <<<"$line"
  more_ids+="$id "
  [[ "$focused" == "true" ]] && more_focused=true
done
set_app app.more "$more_focused" "…" "$more_ids"

float_args_fn() {
  local label="$1"
  if [[ -z "$label" ]]; then
    args=(background.drawing=off icon.drawing=off label="" label.drawing=off)
  else
    args=(
      "${app[@]}"
      background.border_color=$OVERLAY_LIGHT
      background.padding_left=10
      background.padding_right=10
      icon="$FLOAT_ICON"
      icon.color=$ICON_COLOR
      icon.padding_left=8
      icon.padding_right=4
      icon.drawing=on
      label.padding_left=4
      label="$label"
      label.drawing=on
      background.drawing=on

    )
  fi
}

float_args_fn "$apps_float"; float_args=("${args[@]}")

# single invocation -> one bar redraw instead of four, avoids the flicker
sketchybar "${app_args[@]}" \
           --set running_apps_float "${float_args[@]}" \
           --set windows label="${window_count:-0} $WINDOWS_ICON"
done
# ponytail: microsecond race between last pending-check and rmdir can drop one
# event; self-heals on the next event, unlike the old 200ms drop window
