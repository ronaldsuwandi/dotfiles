#!/usr/bin/env bash
# tint a clickable item while the mouse is on it. fails for any other event, so items with
# their own script use: hover.sh || own_script.sh
source "$HOME/.config/sketchybar/variables.sh"

case "$SENDER" in
  mouse.entered) color=$OVERLAY_LIGHT ;;
  mouse.exited)  color=0x00000000 ;;
  *) exit 1 ;;
esac

# apps and spaces use their own background to show focus, so tint the text's background there
case "$NAME" in
  app.*)   prop=label.background.color ;;
  space.*) prop=icon.background.color ;;
  *)       prop=background.color ;;
esac

# no tint on the active app or space, they're the ones with white text
if [[ "$SENDER" == "mouse.entered" ]]; then
  active=$(sketchybar --query "$NAME" | jq --arg white "$WHITE" '.label.color == $white or .icon.color == $white')
  [[ "$active" == "true" ]] && exit 0
fi
if [[ "$SENDER" == "mouse.exited" ]]; then
  sketchybar --set "$NAME" "$prop=$color"
  exit
fi

# every event runs its own process, so on fast moves an enter can finish after its exit and stick.
# clear the other items in the same update, then check the pointer is still here
clear=(--set '/^app[.].*/' label.background.color=0x00000000 --set '/^space[.].*/' icon.background.color=0x00000000)
for item in windows input volume clock; do
  clear+=(--set "$item" background.color=0x00000000)
done
sketchybar "${clear[@]}" --set "$NAME" "$prop=$color"

sleep 0.1
STATE=$(sketchybar --query "$NAME")
# already cleared, or its popup is open (then app_click.sh --leave decides)
[[ "$(jq -r ".popup.drawing != \"on\" and (.${prop/#background/geometry.background} != \"0x0\")" <<<"$STATE")" == "true" ]] || exit 0
[[ "$("$PLUGIN_DIR/pointer_on.sh" "$NAME")" == "false" ]] && sketchybar --set "$NAME" "$prop=0x00000000"
exit 0
