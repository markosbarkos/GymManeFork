every_drawing() {
  local now
  now=$(ask play)
  [ "$now" = started ] || { wrong "$1" "it did not start: $now"; return 1; }
  for _ in $(seq 170); do
    sleep 4
    now=$(ask played)
    case "$now" in "not yet" | none) here ;; *) break ;; esac
  done
  echo "       $now"
  if jq -e '.shown > 580 and .empty == [] and .still == []' <<< "$now" > /dev/null 2>&1; then right "$1"; else wrong "$1" "$now"; fi
}

screen_speed() {
  local seen
  seen=$(shell dumpsys window windows | grep -F "$app/" -A 60 | grep -oE 'preferredRefreshRate=[0-9.]+' | head -1 | cut -d= -f2)
  echo "       asked for ${seen:-nothing}"
  case "$2:${seen:-0}" in
    fast:0 | fast:0.0) wrong "$1" "it asks for nothing" ;;
    fast:* | plain:0 | plain:0.0) right "$1" ;;
    *) wrong "$1" "it still asks for $seen" ;;
  esac
}

find_exercise() {
  press SearchField 2.5
  shell input text "$1" > /dev/null
  sleep 2.5
  shell input keyevent BACK > /dev/null
  sleep 1
  press "$2" 3
}

page_drawing() {
  local l t r b moved now pause
  read -r _ _ l t r b <<< "$(ask Drawing@0.5,0.5)"
  [ -n "$b" ] || { wrong "$1" "there is no drawing"; return 1; }
  shot one
  moved=0
  for pause in 0.6 0.9 1.3; do
    sleep "$pause"
    shot two
    now=$(look moved "$work/one.raw" "$work/two.raw" "$l" "$t" "$r" "$b")
    [ "$now" -gt "$moved" ] && moved=$now
  done
  now=$(look inked "$work/two.raw" "$l" "$t" "$r" "$b")
  echo "       $now dots drawn, $moved moved"
  if [ "$moved" -gt 60 ] && [ "$now" -gt 200 ]; then right "$1"; else wrong "$1" "$now drawn, $moved moved"; fi
}

say "This version"
shell settings put system screen_off_timeout 1800000
put "$now"
open_app "first start" 50 || exit 1
medals

say "The new exercises"
press EXERCISES 3
is "the exercises open" '.route == "exercises"'
ask words
screen_speed "the list leaves the screen speed alone" plain
find_exercise "tuck%sjump" "Tuck Jump"
says "Tuck Jump has its page" "Tuck Jump"
ask words
page_drawing "Tuck Jump moves"
screen_speed "a moving drawing asks for the fastest screen" fast
back 2
screen_speed "and lets go of it again" plain
fine "the new exercises"

no_errors "the new exercises"

say "Every drawing"
every_drawing "every drawing is there and moves"
fine "after every drawing"
no_errors "every drawing"

say "Every drawing with the slow graphics"
shell am force-stop "$app"
shell "sed -i 's#</map>#<string name=\"mode\">compat</string></map>#' $graphics"
inside
open_app "slow graphics" 25 || exit 1
medals
every_drawing "every drawing is there and moves, slow graphics"
fine "after every drawing with the slow graphics"
no_errors "every drawing with the slow graphics"
counted 4
