#!/usr/bin/env bash
# clock label, and the month calendar in its popup (items are made in items.sh)
# --month <n>: show the month n months from now
source "$HOME/.config/sketchybar/variables.sh"
WEEKEND_COLOR=0xffa31515
FIRST_WEEKDAY=${FIRST_WEEKDAY:-1} # 1 = sunday, 2 = monday

show_month() {
  local month=(-v1d -v"$(printf '%+d' "$1")m") start days today=99 args=() i day color weight
  start=$((($(date "${month[@]}" +%w) + 8 - FIRST_WEEKDAY) % 7)) # column of the 1st
  days=$(date "${month[@]}" -v+1m -v-1d +%-d)
  [[ "$1" -eq 0 ]] && today=$(date +%-d)
  for i in {0..41}; do
    day=$((i - start + 1)) color=$LABEL_COLOR weight=$FONT_WEIGHT
    case $(((i + FIRST_WEEKDAY - 1) % 7)) in 0 | 6) color=$WEEKEND_COLOR ;; esac
    [[ $i -lt 7 ]] && args+=(--set "cal.weekday.$i" label.color="$color")
    [[ $day -eq $today ]] && weight=Bold
    [[ $day -lt 1 || $day -gt $days ]] && day=""
    args+=(--set "cal.day.$i" label="$day" label.color="$color" label.font="$FONT:$weight:$FONT_SIZE")
  done
  local run="FIRST_WEEKDAY=$FIRST_WEEKDAY $PLUGIN_DIR/clock.sh --month"
  sketchybar "${args[@]}" --set cal.title label="$(date "${month[@]}" '+%B %Y')" \
    --set cal.prev click_script="$run $(($1 - 1))" \
    --set cal.next click_script="$run $(($1 + 1))"
}

if [[ "$1" == "--month" ]]; then
  show_month "$2"
  exit
fi

case "$SENDER" in
  mouse.clicked)
    [[ "$(sketchybar --query clock | jq -r '.popup.drawing')" == "on" ]] || show_month 0
    sketchybar --set clock popup.drawing=toggle ;;
  front_app_switched)
    sketchybar --set clock popup.drawing=off ;;
  mouse.exited)
    # also sent when the popup opens and between its items, so check where the pointer ends up.
    # these items cover the whole popup
    sleep 0.1
    [[ "$("$PLUGIN_DIR/pointer_on.sh" clock cal.prev cal.title cal.next)" == "false" ]] &&
      sketchybar --set clock popup.drawing=off background.color=0x00000000 ;;
  *)
    sketchybar --set clock label="$(date '+%a %-d %b  %-I:%M %p')" ;;
esac
