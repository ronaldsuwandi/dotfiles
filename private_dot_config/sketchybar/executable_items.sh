#!/usr/bin/env bash
source "$HOME/.config/sketchybar/variables.sh" # Loads all defined colors

# for clickable items without a background of their own
hover=(
    background.color=0x00000000
    background.height=$APP_BG_HEIGHT
    background.corner_radius=6
)

windows=(
    "${hover[@]}"
    script="$PLUGIN_DIR/hover.sh"
    padding_right=$RIGHT_ITEM_GAP
    click_script="open -a 'Mission Control'"
)

# Mission Control specifics using yabai
for i in {1..10}; do
  space=(
    space="$i"
    icon="$i"
    icon.width=$SPACE_ICON_WIDTH
    icon.align=center
    background.color=$OVERLAY
    background.corner_radius=$SPACE_CORNER_RADIUS
    background.height=$SPACE_BG_HEIGHT
    label.drawing=off
    icon.background.color=0x00000000
    icon.background.height=$SPACE_BG_HEIGHT
    icon.background.corner_radius=$SPACE_CORNER_RADIUS
    script="$PLUGIN_DIR/hover.sh || $PLUGIN_DIR/space.sh"
    click_script="$PLUGIN_DIR/focus_space.sh $i"
  )
  sketchybar --add space space."$i" left \
    --set space."$i" "${space[@]}" \
    --subscribe space."$i" mouse.entered mouse.exited
done

# to focus on first window if no window is focused
sketchybar --add item space_focus left \
  --set space_focus script="$PLUGIN_DIR/focus_window.sh" \
  --subscribe space_focus space_change

sketchybar --add item spacer_focus left \
  --set spacer_focus background.padding_left=$SPACER_PADDING

# apps
APP_SLOTS=12 # fixed pool, list_apps.sh fills and hides them; windows past it go under app.more ("…")
for i in $(seq 1 "$APP_SLOTS") more; do
  sketchybar --add item app."$i" left \
    --set app."$i" drawing=off script="[ \"\$SENDER\" = mouse.entered ] && $PLUGIN_DIR/hover.sh || $PLUGIN_DIR/app_click.sh --leave app.$i" \
                label.background.color=0x00000000 label.background.height=$APP_BG_HEIGHT \
                label.background.corner_radius=$APP_CORNER_RADIUS \
                popup.background.color=$BAR_COLOR popup.background.corner_radius=8 \
    --subscribe app."$i" mouse.entered mouse.exited mouse.exited.global
done
# hidden, so updates=on is needed for its script to run
sketchybar --add item running_apps_updater left \
  --set running_apps_updater drawing=off updates=on script="APP_SLOTS=$APP_SLOTS $PLUGIN_DIR/list_apps.sh" \
  --subscribe running_apps_updater space_change \
  --subscribe running_apps_updater space_windows_change \
  --subscribe running_apps_updater paneru_manage_change \
  --subscribe running_apps_updater front_app_switched \
  --subscribe running_apps_updater system_woke display_change

# date/time
# week start from Language & Region: 1 = sunday, 2 = monday. slow (~0.2s), so read once per load
FIRST_WEEKDAY=$(osascript -l JavaScript -e 'ObjC.import("Foundation"); $.NSCalendar.currentCalendar.firstWeekday')
FIRST_WEEKDAY=${FIRST_WEEKDAY:-1}
CAL_CELL=28
sketchybar --add item clock right \
  --set clock icon.drawing=off update_freq=20 "${hover[@]}" padding_right="$SPACER_PADDING" \
              script="[ \"\$SENDER\" = mouse.entered ] && $PLUGIN_DIR/hover.sh || FIRST_WEEKDAY=$FIRST_WEEKDAY $PLUGIN_DIR/clock.sh" \
              label.padding_right=8 label.padding_left=8 \
              popup.horizontal=on popup.align=right popup.height=$((CAL_CELL * 8 + 22)) \
              popup.background.color=$BAR_COLOR popup.background.corner_radius=8 \
  --subscribe clock mouse.entered mouse.exited mouse.clicked front_app_switched
# no mouse.exited.global: with it sketchybar skips mouse.exited when moving into the popup, and then
# the next mouse.entered too

# calendar popup: ‹ and › on the sides, between them 8 rows (title, weekday names, 6 weeks).
# popups only lay out in one line, so each row starts with a negative padding back to the first
# column and is moved to its height with y_offset.
# the items cover the popup edge to edge, so leaving it is only reported to them, not to the clock
cal_leave="script=$PLUGIN_DIR/clock.sh"
cal_button=(
    width=40 label.width=40 label.align=center label.y_offset=1 label.font="$FONT:$FONT_WEIGHT:18"
)
cal=(--add item cal.prev popup.clock
     --set cal.prev label="􀆉" "${cal_button[@]}" "$cal_leave" --subscribe cal.prev mouse.exited
     --add item cal.title popup.clock
     --set cal.title width=$((CAL_CELL * 7)) label.width=$((CAL_CELL * 7)) label.align=center y_offset=$((CAL_CELL * 7 / 2))
           "$cal_leave" --subscribe cal.title mouse.exited)
weekdays=(Su Mo Tu We Th Fr Sa)
for i in {0..48}; do
  if [[ $i -lt 7 ]]; then
    item=cal.weekday.$i label=${weekdays[(i + FIRST_WEEKDAY - 1) % 7]}
  else
    item=cal.day.$((i - 7)) label=""
  fi
  left=0
  [[ $((i % 7)) -eq 0 ]] && left=$((-CAL_CELL * 7))
  cal+=(--add item "$item" popup.clock
        --set "$item" label="$label" width=$CAL_CELL label.width=$CAL_CELL label.align=center
              padding_left=$left y_offset=$((CAL_CELL * 5 / 2 - CAL_CELL * (i / 7)))
              "$cal_leave" --subscribe "$item" mouse.exited)
done
# extra padding because the › glyph sits right of center
sketchybar "${cal[@]}" --add item cal.next popup.clock \
  --set cal.next label="􀆊" "${cal_button[@]}" label.padding_right=4 "$cal_leave" --subscribe cal.next mouse.exited

# sketchybar --add item clock_padding right \
#   --set clock_padding background.padding_right=140

# battery
sketchybar --add item battery right \
  --set battery update_freq=120 script="$PLUGIN_DIR/battery.sh" padding_right=10 \
  --subscribe battery system_woke power_source_change

# volume
sketchybar --add item volume right \
  --set volume label.drawing=off "${hover[@]}" script="$PLUGIN_DIR/hover.sh || $PLUGIN_DIR/volume.sh" icon.width=22 icon.padding_left=5 icon.padding_right=5 padding_right=$RIGHT_ITEM_GAP \
  --subscribe volume mouse.entered mouse.exited volume_change mouse.clicked front_app_switched mouse.exited.global

volume_slider=(
    slider.highlight_color=$OVERLAY
    slider.background.height=6
    slider.background.corner_radius=3
    slider.background.color=$OVERLAY
    slider.knob="●"
    slider.knob.drawing=on
    background.color=$BAR_COLOR
    background.padding_left=25
    background.padding_right=25
    background.height=50
    script="$PLUGIN_DIR/volume_slider.sh"
)
sketchybar --add slider volume_slider popup.volume 130 \
  --set volume_slider "${volume_slider[@]}" \
  --subscribe volume_slider mouse.clicked

# input source: macOS announces every change, skhd also triggers input_change
sketchybar --add event input_change com.apple.Carbon.TISNotifySelectedKeyboardInputSourceChanged
sketchybar --add item input right \
  --set input icon.drawing=off updates=on script="$PLUGIN_DIR/hover.sh || $PLUGIN_DIR/input.sh" \
              label.width=26 label.align=center padding_right=$RIGHT_ITEM_GAP \
              background.drawing=on background.color=0x00000000 background.height=20 \
              background.border_width=1 background.border_color=$ICON_COLOR background.corner_radius=5 \
  --subscribe input mouse.entered mouse.exited mouse.clicked input_change

# window count
sketchybar --add item windows right \
  --set windows label="0 $WINDOWS_ICON" "${windows[@]}" label.padding_left=6 label.padding_right=6 \
  --subscribe windows mouse.entered mouse.exited

# floating apps (moved off the left so they don't get clipped by the notch)
sketchybar --add item running_apps_float_spacer right \
  --set running_apps_float_spacer background.padding_right=$SPACER_PADDING
sketchybar --add item running_apps_float right \
  --set running_apps_float click_script="$PLUGIN_DIR/app_click.sh --floating" \
              script="[ \"\$SENDER\" = mouse.entered ] && $PLUGIN_DIR/hover.sh || $PLUGIN_DIR/app_click.sh --leave running_apps_float" \
              popup.background.color=$BAR_COLOR popup.background.corner_radius=8 popup.align=right \
  --subscribe running_apps_float mouse.entered mouse.exited mouse.exited.global
