new_task=0x10000000
from_icon=0x10200000
to_the_open_one=0x34000000

pages() { shell dumpsys activity activities | grep -E '^ *\* Hist' | grep -E "$app/(\.|$app\.)(MainActivity|Icon[A-Z][A-Za-z]*) " | grep -oE 'ActivityRecord\{[0-9a-f]+' | sort -u | wc -l; }
in_front() { shell dumpsys activity activities | awk '/topResumedActivity|mResumedActivity/ && !n++'; }
born() { value .born; }

icon() { shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -f $from_icon -n "$app/.IconDefault" > /dev/null; sleep 3; }
shared() { shell "am start -f $new_task -a android.intent.action.SEND -t text/plain --es android.intent.extra.TEXT '$1' -n $app/.IncomingActivity" > /dev/null; sleep 3; }
sticker() { shell am start -f $new_task -a android.nfc.action.NDEF_DISCOVERED -d gymmane://today -n "$app/.IncomingActivity" > /dev/null; sleep 3; }
reminder() { shell am start -f $new_task -a SELECT_NOTIFICATION -c android.intent.category.INFO -n "$app/.IncomingActivity" > /dev/null; sleep 3; }
tile() { shell am start -f $to_the_open_one -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n "$app/.MainActivity" --es gymmane_open today > /dev/null; sleep 3; }
shortcut() { shell am start -f 0x1000C000 -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n "$app/.MainActivity" --es gymmane_open play > /dev/null; sleep "${1:-6}"; }

one() {
  local many top
  many=$(pages)
  top=$(in_front)
  if [ "$many" = 1 ]; then right "$1: the app is open once"; else
    wrong "$1: the app is open $many times" "$top"
    shell dumpsys activity activities | grep -E '^ *\* (Hist|Task)' | cut -c1-200 | head -12
  fi
  case "$top" in *"$app"*) ;; *) echo "       in front: $top" ;; esac
}

same() {
  local now
  now=$(born)
  [ "$now" = "$2" ] && right "$1: it did not start again" || wrong "$1: it started again" "$2, now $now"
}

cover() {
  ask cover > /dev/null
  sleep 2.5
  case "$(in_front)" in *"$app"*) wrong "a page of Android opens over the app" "$(in_front)" ;; *) echo "       on top: $(in_front | grep -oE '[a-z.]+/[A-Za-z.]+' | head -1)" ;; esac
}

in_view() { case "$(in_front)" in *"$app"*) right "$1: the app is in front" ;; *) wrong "$1: the app is not in front" "$(in_front)" ;; esac; }

close_all() {
  local page
  for _ in 1 2 3; do
    page=$(in_front | grep -oE '[a-z0-9.]+/' | head -1 | tr -d /)
    case "$page" in *soundpicker* | *providers.media* | android) shell am force-stop "$page" > /dev/null; back 1 ;; esac
  done
  shell am force-stop "$app"
  sleep 1
  [ "$(pages)" = 0 ] || wrong "the app is closed before the next test" "$(shell dumpsys activity activities | grep -E '^ *\* (Hist|Task)' | cut -c1-200)"
}

fresh() {
  close_all
  icon
  sleep 9
  [ -n "$(born)" ] || wrong "the app answers after a fresh start"
}

recent() {
  shell input keyevent APP_SWITCH > /dev/null
  sleep 3
  picture "recent apps"
  shell input tap 240 400 > /dev/null
  sleep 14
  in_view "from the recent apps"
}

say "This version"
shell settings put system screen_off_timeout 1800000
put "$now"
open_app "first start" 50 || exit 1

for way in icon shared sticker reminder tile; do
  say "While the app is open: $way"
  fresh
  here
  was=$(born)
  home
  sleep 1.5
  "$way" hello
  in_view "$way"
  one "$way"
  same "$way" "$was"

  say "With a page of Android on top: $way"
  fresh
  was=$(born)
  cover
  home
  sleep 1.5
  "$way" hello
  one "$way over a page"
  [ "$way" = icon ] || in_view "$way over a page"
  same "$way over a page" "$was"

  say "And the icon after that"
  case "$(in_front)" in *"$app"*) ;; *) back ;; esac
  cover
  home
  sleep 1.5
  icon
  one "the icon after $way"
  back 2
  in_view "Back after $way leads into the app"
  same "the icon after $way" "$was"

  say "First start: $way"
  close_all
  "$way" hello
  sleep 9
  in_view "first start by $way"
  one "first start by $way"
  was=$(born)
  cover
  home
  sleep 1.5
  icon
  one "the icon after a first start by $way"
  same "the icon after a first start by $way" "$was"
  must still_open "$way"
done

say "What is shared arrives, once"
plan='{"name":"Shared plan","exercises":[{"name":"Barbell Bench Press","sets":3}]}'
send() { shell "am start -f $new_task -a android.intent.action.SEND -t text/plain --es android.intent.extra.TEXT '$plan' -n $app/.IncomingActivity" > /dev/null; sleep "$1"; }
close_all
send 14
until_says "a plan shared to the closed app" 10 "Shared plan"
one "a plan shared to the closed app"
fresh
send 3
until_says "a plan shared to the open app" 10 "Shared plan"
back
home
sleep 2
shell kill -9 "$(pid)" > /dev/null
sleep 2
recent
is "it is not offered again from the recent apps" '.sheets == 0'

say "A file from another app"
printf '%s' "$plan" > "$work/plan.json"
a push "$work/plan.json" /sdcard/Download/plan.json > /dev/null
shell content call --uri content://media --method scan_file --arg /sdcard/Download/plan.json > /dev/null
sleep 2
file=$(shell content query --uri content://media/external/file --projection _id:_display_name | grep plan.json | grep -oE '_id=[0-9]+' | cut -d= -f2 | tail -1)
echo "       file number ${file:-none}"
if [ -n "$file" ]; then
  close_all
  shell am start -f 0x10000001 -a android.intent.action.VIEW -d "content://media/external/file/$file" -t application/json -n "$app/.IncomingActivity" > /dev/null
  sleep 14
  until_says "a file opened with the closed app" 10 "Shared plan"
  one "a file opened with the closed app"
  cover
  home
  icon
  one "the icon after a first start by a file"
fi

say "Why the app reads health data"
close_all
shell am start -f $new_task -a android.intent.action.VIEW_PERMISSION_USAGE -c android.intent.category.HEALTH_PERMISSIONS -n "$app/.IncomingActivity" > /dev/null
sleep 14
is "Android's link shows the explanation" '.sheets == 1'
one "Android's link"
cover
home
icon
one "the icon after Android's link"

say "The shortcut"
fresh
is "nothing is open yet" '.sheets == 0 and (.live | not)'
shortcut 12
until_is "the shortcut opens the start of a workout" '.live or .sheets == 1' 10
one "the shortcut"
shortcut 12
until_is "again: only once" '.live or .sheets == 1' 10
one "the shortcut again"
back
is "Back closes it" '.sheets == 0 and (.live | not)'
home
sleep 2
shell kill -9 "$(pid)" > /dev/null
sleep 2
recent
is "coming back from the recent apps starts nothing by itself" '.sheets == 0 and (.live | not)'
no_errors "The ways in"
