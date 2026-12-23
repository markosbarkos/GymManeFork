right() { echo "OK     $1"; }
wrong() {
  echo "WRONG  $1${2:+: $2}"
  failed=1
}

ask() {
  local id line
  here
  id=$(date +%s%N)
  a shell "echo '$id $*' > $data/cache/ask && chmod 644 $data/cache/ask" > /dev/null 2>&1
  for _ in $(seq 60); do
    if line=$(grep -a -m1 "check says $id: " "$work/log.txt"); then
      echo "${line#*check says "$id": }" | tr -d '\r'
      return 0
    fi
    sleep 0.2
  done
  echo none
}

is() {
  local now
  now=$(ask state)
  if jq -e "$2" <<< "$now" > /dev/null 2>&1; then right "$1"; else wrong "$1" "$now"; fi
}

until_is() {
  local now
  for _ in $(seq "$3"); do
    now=$(ask state)
    jq -e "$2" <<< "$now" > /dev/null 2>&1 && { right "$1"; return 0; }
    sleep 0.6
  done
  wrong "$1" "$now"
  return 1
}

value() { ask state | jq -r "$1"; }

press() {
  local at
  for _ in 1 2 3; do
    at=$(ask "$1")
    [ "$at" != none ] && break
    sleep 1
  done
  if [ "$at" = none ]; then
    wrong "there is no \"$1\" on the screen" "$(ask words) $(shell dumpsys window | grep -m1 mCurrentFocus)"
    return 1
  fi
  set -- "$1" "${2:-1}" $at
  shell input tap "$3" "$4" > /dev/null
  sleep "$2"
}

shot() { a exec-out screencap > "$work/$1.raw"; }

cat > "$work/look.py" <<'PY'
import struct, sys


def load(name):
    raw = open(name, 'rb').read()
    wide, high = struct.unpack('<II', raw[:8])
    return wide, high, raw[len(raw) - wide * high * 4:]


def pixel(picture, x, y):
    wide, _, dots = picture
    at = (y * wide + x) * 4
    return tuple(dots[at:at + 3])


what, first = sys.argv[1], load(sys.argv[2])
if what == 'moved':
    second = load(sys.argv[3])
    left, top, right, bottom = map(int, sys.argv[4:8])
    print(sum(max(abs(a - b) for a, b in zip(pixel(first, x, y), pixel(second, x, y))) > 40
              for y in range(max(0, top), min(first[1], bottom), 2) for x in range(max(0, left), min(first[0], right), 2)))
elif what == 'near':
    x, y = map(int, sys.argv[3:5])
    want = tuple(int(sys.argv[5][i:i + 2], 16) for i in (0, 2, 4))
    got = pixel(first, x, y)
    print('yes' if max(abs(a - b) for a, b in zip(got, want)) < 40 else 'no, it is #%02x%02x%02x' % got)
elif what == 'inked':
    left, top, right, bottom = map(int, sys.argv[3:7])
    print(sum(sum(pixel(first, x, y)) > 420 for y in range(top, bottom, 2) for x in range(left, right, 2)))
PY

look() { python3 "$work/look.py" "$@"; }

ring() {
  local x y l r seen phase tone
  for _ in 1 2 3; do
    phase=$(value .phase)
    case $phase in work) tone=3DDC84 ;; rest) tone=61C7FF ;; *) tone=FFD24A ;; esac
    read -r x y l _ <<< "$(ask GuideRing)"
    [ -n "$l" ] || { wrong "the ring is on the screen"; return 1; }
    r=$(((x - l) * 45 / 50))
    shot ring
    seen=$(look near "$work/ring.raw" $((x - r * 42 / 100)) $((y - r * 91 / 100)) "$tone")
    [ "$seen" = yes ] && { right "the ring has the colour of \"$phase\""; return 0; }
  done
  wrong "the ring has the colour of \"$phase\"" "$seen"
}

drawing() {
  local l t r b moved now pause
  read -r _ _ l t r b <<< "$(ask GuideArt)"
  [ -n "$b" ] || { wrong "the drawing is on the screen"; return 1; }
  shot one
  moved=0
  for pause in 0.7 "$2"; do
    sleep "$pause"
    shot two
    now=$(look moved "$work/one.raw" "$work/two.raw" "$l" "$t" "$r" "$b")
    [ "$now" -gt "$moved" ] && moved=$now
  done
  echo "       drawing: $(look inked "$work/two.raw" "$l" "$t" "$r" "$b") dots drawn, $moved moved"
  case $3 in
    moves) [ "$moved" -gt 60 ] && right "$1" || wrong "$1" "$moved dots moved" ;;
    still) [ "$moved" -lt 25 ] && right "$1" || wrong "$1" "$moved dots moved" ;;
  esac
}

on_time() {
  local before after gone passed
  before=$(ask state)
  sleep "$2"
  after=$(ask state)
  gone=$(jq -n --argjson a "$before" --argjson b "$after" '$a.left - $b.left')
  passed=$(jq -n --argjson a "$before" --argjson b "$after" '(($b.clock - $a.clock) / 1000) | round')
  if [ $((gone - passed)) -ge -1 ] && [ $((gone - passed)) -le 1 ]; then
    right "$1 ($gone s on the page, $passed s on the clock)"
  else
    wrong "$1" "$gone s on the page, $passed s on the clock"
  fi
}

noted() {
  shell dumpsys notification --noredact |
    awk -v app="pkg=$app" '/NotificationRecord\(/ {on = index($0, app) > 0} /NotificationChannel\{/ {on = 0} on' |
    grep -oE 'android\.(title|text|subText)=.*|\[[0-9]\] "[^"]+"' | sort -u
}

button() {
  shell am broadcast -n "$app/.LiveActionReceiver" -a "$app.LIVE_ACTION.workout.$1" --es live workout --es id "$1" > /dev/null
  sleep 1.5
}

in_recents() { shell dumpsys activity recents | grep -E 'Recent #' | grep -q "$app"; }

swipe_away() {
  local from task
  for from in 520 640 760; do
    shell input keyevent APP_SWITCH > /dev/null
    sleep 3
    shell input swipe 240 "$from" 240 30 180 > /dev/null
    sleep 2
    home
    sleep 1
    in_recents || { echo "       swiped away from $from"; return 0; }
  done
  task=$(shell dumpsys activity recents | grep -E 'Recent #' | grep "$app" | grep -oE '#[0-9]+ type' | grep -oE '[0-9]+' | head -1)
  shell am stack remove "$task" > /dev/null
  sleep 2
  in_recents && echo "       still in the recent apps" || echo "       closed as task $task"
}

shade() {
  local spot
  shell cmd statusbar expand-notifications > /dev/null
  sleep 2
  for _ in 1 2 3 4 5; do
    shell uiautomator dump /sdcard/shade.xml > /dev/null
    spot=$(shell cat /sdcard/shade.xml | tr '>' '\n' | grep -F "$1" | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1 |
      grep -oE '[0-9]+' | paste -sd' ')
    [ -n "$spot" ] && break
    spot=$(shell cat /sdcard/shade.xml | tr '>' '\n' | grep -E 'content-desc="Expand' | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1 |
      grep -oE '[0-9]+' | paste -sd' ')
    [ -n "$spot" ] && { set -- "$1" $spot; shell input tap $((($2 + $4) / 2)) $((($3 + $5) / 2)) > /dev/null; }
    spot=
    sleep 1
  done
  if [ -z "$spot" ]; then
    wrong "there is no \"$1\" in the notification" "$(shell cat /sdcard/shade.xml | grep -oE '(text|content-desc)="[^"]+"' | head -40 | paste -sd' ')"
    shell cmd statusbar collapse > /dev/null
    return 1
  fi
  set -- "$1" $spot
  shell input tap $((($2 + $4) / 2)) $((($3 + $5) / 2)) > /dev/null
  sleep 1.5
  shell cmd statusbar collapse > /dev/null
  sleep 1
}

medals() {
  local quiet=0
  for _ in $(seq 60); do
    case "$(ask words)" in
      *Awesome!*)
        press Awesome! 1.5
        quiet=0
        ;;
      *)
        quiet=$((quiet + 1))
        [ "$quiet" = 6 ] && return 0
        sleep 1
        ;;
    esac
  done
}

home() { shell input keyevent HOME > /dev/null; }
back_in() { shell am start -n "$app/.MainActivity" > /dev/null; sleep "${1:-3}"; }
fine() { must still_open "$1"; }

say "This version"
shell settings put system screen_off_timeout 1800000
put "$now"
open_app "first start" 50 || exit 1
medals
saved=$(value .saved)

say "Picking"
press "Start workout" 2
press "Choose a focus" 2
is "the body map opens" '.route == "train" and .step == "select"'
press "BodyMap@0.252,0.225" 1
is "a tap on the chest picks the chest" '.muscles == "chest"'
press Continue 2
is "the workout is ready, medium" '.step == "review" and .picks == 4 and .level == 1'
ask words
press Hard
is "Hard" '.level == 2'
press Easy
is "Easy" '.level == 0'
ask words
press Start 1

say "The running page"
is "it starts by itself with a countdown" '.live and .route == "session" and .phase == "ready" and .runs and .left <= 5'
[ "$(value .live)" = true ] || exit 1
ring
ask words
until_is "the first set starts by itself" '.phase == "work" and .set == 0' 14
ask words
ring
on_time "the timer keeps the right time" 6
drawing "the drawing moves" 1.7 moves
press Pause
is "Pause stops it" '.paused and (.runs | not)'
left=$(value .left)
sleep 5
is "and it stays stopped" ".left == $left"
drawing "the drawing stops too" 1.7 still
press Resume
is "Resume goes on" '(.paused | not) and .runs'
kg=$(value .kg)
press "Change the weight"
press Increase
is "the weight goes up" ".kg > $kg"
press "Change the weight"
press "Skip ahead"
is "Skip ends the set and counts it" '.phase == "rest" and .done == 1'
ask words
ring
press "Back one set" 1.5
is "Back does the set again" '.phase == "work" and .set == 0 and .done == 0'
sleep 5
press "Skip ahead"
fine "the running page"

say "The list"
press "More options" 1.5
is "the list waits" .paused
ask words
at=$(value .at)
second=$(ask words | tr '|' '\n' | sed 's/^ *//; s/ *$//' | grep -vE '^[0-9]|^Done$|^Swap$|^End|^Set |^Next|^Rest$|kg$|left$|^$' | tail -1)
press "$second" 1.5
is "a tap on another exercise goes there" "(.paused | not) and .at != $at and .phase == \"ready\""
press "Skip ahead" 4
is "it starts" '.phase == "work"'

say "With the phone in the pocket"
home
sleep 2
noted
shell dumpsys activity services "$app" | grep -E 'isForeground|foregroundId' | head -3
until_is "it goes on with another app open" '.phase == "rest"' 80
before=$(ask state)
shell input keyevent POWER > /dev/null
sleep 75
after=$(ask state)
echo "       screen off: $(jq -c '[.phase,.at,.set,.left,.elapsed]' <<< "$before") to $(jq -c '[.phase,.at,.set,.left,.elapsed]' <<< "$after")"
if jq -n -e --argjson a "$before" --argjson b "$after" \
  '(($b.elapsed - $a.elapsed) - ($b.clock - $a.clock) / 1000 | fabs) < 3 and ([$a.at, $a.set, $a.phase] != [$b.at, $b.set, $b.phase]) and $b.runs' > /dev/null; then
  right "it goes on with the screen off, on time"
else
  wrong "it goes on with the screen off, on time" "$before / $after"
fi
shell dumpsys power | grep -i 'gymmane:workout' | head -2
shell dumpsys vibrator_manager 2> /dev/null | grep -i "$app" | tail -3 | cut -c1-200
shell input keyevent WAKEUP > /dev/null
shell wm dismiss-keyguard > /dev/null
sleep 2
case "$(noted | paste -sd' ')" in
  *Pause*Skip*) right "the notification has Pause and Skip" ;;
  *) wrong "the notification has Pause and Skip" "$(noted)" ;;
esac
button pause
is "Pause in the notification" .paused
noted
shade Resume
is "Resume, tapped in the notification" '.paused | not'
until_is "a rest or a set with time left" '.runs and .left > 6' 30
was=$(value '[.at,.set,.phase]|tojson')
button skip
is "Skip in the notification" "([.at,.set,.phase]|tojson) != $(jq -n --arg w "$was" '$w') or .left <= 3"
back_in
is "opening the app shows the same workout" '.route == "session" and .live and .runs'
ask words
case "$(ask words)" in *"Rest over"*) wrong "nothing covers the page" ;; *) right "nothing covers the page" ;; esac
fine "in the background"

say "Leaving and coming back"
shell input keyevent BACK > /dev/null
sleep 2
is "Back pauses and goes home" '.route == "home" and .paused and .live'
ask words
press "Resume workout" 2
is "the small bar brings it back" '.route == "session" and (.paused | not)'
shell settings put system accelerometer_rotation 0
shell settings put system user_rotation 1
sleep 4
is "sideways" '.route == "session" and .runs'
ask words
ask GuideRing
shell settings put system user_rotation 0
sleep 3
shell settings put system font_scale 1.3
sleep 4
is "with large letters" '.route == "session" and .live'
shell settings put system font_scale 1.0
sleep 3
fine "turning the phone and large letters"

say "Swiped away"
swipe_away
if [ -n "$(pid)" ]; then is "closing the app pauses the workout" '.paused and .live'; else echo "       the app is closed"; fi
was=$(value '[.at,.set]|tojson')
back_in 8
is "it opens where it was" '.live and .route == "session"'
fine "after swiping it away"

say "Closed by Android in the middle"
until_is "a set is running or about to" '.live' 5
[ "$(value .paused)" = true ] && press Resume
until_is "in the middle of something" '.runs and .left > 8' 90
was=$(ask state)
home
sleep 2
shell kill -9 "$(pid)"
sleep 3
back_in 14
echo "       before: $(jq -c '[.at,.set,.phase,.left,.done]' <<< "$was"), after: $(ask state | jq -c '[.at,.set,.phase,.left,.done,.paused]')"
is "the workout is still there, waiting" ".live and .paused and .route == \"session\" and .at == $(jq .at <<< "$was") and .set == $(jq .set <<< "$was")"
press Resume
is "and goes on" '.runs'
fine "after Android closed it"

say "Random taps in a workout"
a logcat -b crash -c
patience=150 shell monkey -p "$app" --throttle 80 --pct-syskeys 0 --pct-appswitch 0 --pct-anyevent 0 -s 11 700 | tail -2
sleep 3
fine "random taps in a workout"
shell am force-stop "$app"
back_in 14
fine "after that"

say "Cardio"
shell cmd statusbar collapse > /dev/null
a uninstall "$app" > /dev/null
put "$now"
open_app "a new install" 40 || exit 1
medals
saved=$(value .saved)
press "Start workout" 2
press "Choose a focus" 2
press Cardio 2
is "cardio is ready" '.step == "review" and .picks == 1'
ask words
press Start 12
is "cardio runs in minutes" '.phase == "work" and .whole >= 300'
press "More options" 1.5
press "End workout" 2
is "ending saves what was done" ".over and .saved == $((saved + 1))"
medals
ask words
press Done 2
saved=$(value .saved)

say "A whole workout by itself"
press "Start workout" 2
press "Choose a focus" 2
press Warm-up 2
ask words
minutes=$(ask words | grep -oE '[0-9]+ min' | head -1 | grep -oE '[0-9]+')
press Easy
press Start 1
many=$(value .sets)
begun=$(date +%s)
last=
while [ $(($(date +%s) - begun)) -lt 900 ]; do
  now=$(ask state)
  here
  line=$(jq -r '"\(.name) | \(.phase) \(.set) \(.side) | \(.whole) s | \(.done) of \(.sets)"' <<< "$now")
  [ "$line" != "$last" ] && echo "       $(($(date +%s) - begun)) s: $line"
  last=$line
  jq -e '.live | not' <<< "$now" > /dev/null && break
  sleep 1
done
took=$(($(date +%s) - begun))
echo "       it took $took s, the page said $minutes min on medium"
is "it ended by itself with every set done" ".over and .done == $many and .saved == $((saved + 1))"
ask state | jq -c .last
medals
ask words
press Done 2
is "and it is in the history" ".saved == $((saved + 1)) and .route == \"home\""
if [ "$(shell dumpsys notification | grep -cE "NotificationRecord.*pkg=$app .*id=1003")" = 0 ]; then
  right "the notification is gone"
else
  wrong "the notification is gone" "$(noted)"
fi
if shell dumpsys activity services "$app" | grep -q 'isForeground=true'; then
  wrong "nothing stays in the background"
else
  right "nothing stays in the background"
fi
fine "the end"
counted 6
