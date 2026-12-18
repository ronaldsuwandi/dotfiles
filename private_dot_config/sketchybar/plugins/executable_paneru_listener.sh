#!/usr/bin/env bash
# Refresh the app list on every paneru event; list_apps.sh coalesces bursts.
# The outer loop reconnects when paneru restarts.
while true; do
  paneru subscribe --json 2>/dev/null | while read -r _; do
    sketchybar --trigger paneru_manage_change
  done
  sleep 2
done
