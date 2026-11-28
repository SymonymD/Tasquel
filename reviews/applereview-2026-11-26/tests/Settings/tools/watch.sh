#!/bin/bash
# Runs `simctl ui appearance` when a UI test asks (appearance-request in the shots folder).
D="$1"; U=A0906889-7C17-4201-90C9-CECEC1FF20C5
while true; do
  r=$(cat "$D/appearance-request" 2>/dev/null); a=$(cat "$D/appearance-ack" 2>/dev/null)
  if [ -n "$r" ] && [ "$r" != "$a" ]; then xcrun simctl ui $U appearance "$r"; printf %s "$r" > "$D/appearance-ack"; fi
  sleep 0.5
done
