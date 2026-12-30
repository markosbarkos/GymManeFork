right() { echo "OK     $1"; }
wrong() {
  echo "WRONG  $1${2:+: $2}"
  picture "wrong $1"
  failed=1
}

ask() {
  local id said many
  here
  id=$(date +%s%N)
  a shell "echo '$id $*' > $data/cache/ask && chmod 644 $data/cache/ask" > /dev/null 2>&1
  for _ in $(seq 60); do
    said=$(grep -a "check says $id " "$work/log.txt" | tr -d '\r')
    many=$(sed -nE "1s/.*check says $id [0-9]+ of ([0-9]+): .*/\1/p" <<< "$said")
    if [ -n "$many" ] && [ "$(grep -c '|$' <<< "$said")" -ge "$many" ]; then
      sed -E "s/.*check says $id [0-9]+ of [0-9]+: //; s/[|]$//" <<< "$said" | tr -d '\n'
      echo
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
elif what == 'hue':
    x, y = map(int, sys.argv[3:5])
    near = [pixel(first, x + i, y + j) for i in range(-2, 3) for j in range(-2, 3)]
    r, g, b = (sum(c[i] for c in near) / len(near) for i in range(3))
    print('green' if g > r + 25 and g > b + 25 else 'orange' if r > g + 25 and r > b + 40 else
          'white' if min(r, g, b) > 200 else 'grey' if max(r, g, b) - min(r, g, b) < 25 else 'something else',
          '#%02x%02x%02x' % (int(r), int(g), int(b)))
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

home() { shell input keyevent HOME > /dev/null; }
back_in() { shell am start -n "$app/.MainActivity" > /dev/null; sleep "${1:-3}"; }
fine() { must still_open "$1"; }
back() { shell input keyevent BACK > /dev/null; sleep "${1:-1.5}"; }

swipe() {
  shell input swipe 240 "$1" 240 "$2" 350 > /dev/null
  sleep 1.2
}
to_top() { for _ in 1 2 3 4; do swipe 330 950; done; }

reach() {
  for _ in 1 2 3 4 5 6 7 8; do
    [ "$(ask "$1")" != none ] && break
    swipe 720 380
  done
  press "$1" "${2:-2}"
}

says() {
  local now word name=$1
  now=$(ask words)
  picture "$name"
  shift
  for word in "$@"; do
    case "$now" in
      *"$word"*) ;;
      *)
        wrong "$name" "there is no \"$word\" in: $now"
        return 1
        ;;
    esac
  done
  right "$name"
}

until_says() {
  local name=$1 most=$2 now word all
  shift 2
  for _ in $(seq "$most"); do
    now=$(ask words)
    all=yes
    for word in "$@"; do case "$now" in *"$word"*) ;; *) all=no ;; esac; done
    [ "$all" = yes ] && { picture "$name"; right "$name"; return 0; }
    sleep 1
  done
  wrong "$name" "$now"
  return 1
}

no_errors() {
  local many
  many=$(grep -a -cE 'check error|Unhandled Exception' "$work/log.txt")
  if [ "$many" = 0 ]; then
    right "$1: no errors in the log"
  else
    wrong "$1: $many errors in the log" "$(grep -a -A4 -E 'check error|Unhandled Exception' "$work/log.txt" | cut -c1-260 | head -12)"
  fi
}

go_home() {
  local at
  for _ in 1 2 3 4 5 6 7 8; do
    at=$(value .route 2> /dev/null)
    case $at in
      home) return 0 ;;
      '' | none | null) back_in 14 ;;
      *) back 2 ;;
    esac
  done
  wrong "the way back to Home" "$at"
  return 1
}
