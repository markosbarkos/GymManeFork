hz=$(shell getconf CLK_TCK | grep -oE '^[0-9]+')
hz=${hz:-100}
table=$work/table
rows=$work/rows

bar() { shell pidof com.android.systemui | grep -oE '^[0-9]+' | head -1; }
cpu() { shell cat "/proc/$1/stat" | sed 's/.*) //' | awk '{print $12 + $13}'; }
wrote() { shell cat "/proc/$1/io" | sed -n 's/^write_bytes: //p'; }
posted() { a logcat -b events -d 2> /dev/null | grep -c "notification_enqueue.*$app"; }
unposted() { a logcat -b events -c > /dev/null 2>&1; }
do_it() {
  local said
  said=$(ask do "$@")
  shell rm -f "$data/cache/ask" > /dev/null
  case "$said" in done | live | over) ;; *) wrong "the app does \"$*\"" "$said" ;; esac
}
row() { printf '%s\t%s\n' "$1" "$2" >> "$table.$build"; grep -qxF "$1" "$rows" 2> /dev/null || echo "$1" >> "$rows"; echo "       $1: $2"; }

cost() {
  local name=$1 app_pid bar_pid c1 c2 b1 b2 w1 w2 one two spent said said_state
  here
  app_pid=$(pid)
  bar_pid=$(bar)
  one=$(ask state)
  unposted
  w1=$(wrote "$app_pid")
  b1=$(cpu "$bar_pid")
  c1=$(cpu "$app_pid")
  spent=$(date +%s%N)
  sleep "$2"
  c2=$(cpu "$app_pid")
  spent=$((($(date +%s%N) - spent) / 1000000))
  b2=$(cpu "$bar_pid")
  w2=$(wrote "$app_pid")
  said=$(posted)
  two=$(ask state)
  for said_state in "$one" "$two"; do
    [ "$said_state" = none ] && { silent "$name"; return 1; }
  done
  [ -n "$c2" ] && [ "$(pid)" = "$app_pid" ] || { row "$name" "the app is gone"; return 1; }
  row "$name" "$(jq -rn --argjson a "$one" --argjson b "$two" --argjson hz "$hz" --argjson ms "$spent" \
    --argjson c $((c2 - c1)) --argjson s $((${b2:-0} - ${b1:-0})) --argjson w $((${w2:-0} - ${w1:-0})) --arg n "$said" \
    'def one: . * 10 | round / 10;
     "app \($c * 100000 / $hz / $ms | one) %, bar \($s * 100000 / $hz / $ms | one) %, \($w / 1024 | round) KB, \(($b.frames - $a.frames) * 1000 / ($b.clock - $a.clock) | one) fps, \($n) notes"')"
}

silent() {
  row "$1" "no answer"
  wrong "$1" "the app did not answer"
}

memory() {
  row "$1" "$(shell dumpsys meminfo "$app" | awk '/TOTAL PSS:/ {p = $3} /Native Heap:/ {n = $3} /Graphics:/ {g = $2} END {printf "%d MB, native %d, graphics %d", p / 1024, n / 1024, g / 1024}')"
}

still_frames() {
  local was now
  was=$(value .frames)
  for _ in $(seq 40); do
    sleep 2
    now=$(value .frames)
    [ $((now - was)) -le 3 ] && return 0
    was=$now
  done
  wrong "Home stands still when the drawing is over" "$now pictures and more"
}

awake() { shell dumpsys power | awk '/Wake Locks: size/ {on = 1; next} on && NF == 0 {on = 0} on' | grep -c 'gymmane:workout'; }
planned() { shell dumpsys alarm | awk '/^ *(Removal history:|Alarm Stats)/ {exit} 1'; }
rings() { planned | grep -c "tag=.*$app.*$1"; }
first_ring() {
  planned | awk -v app="$app" '
    / origWhen [0-9]+/ {at = 0; for (i = 1; i < NF; i++) if ($i == "origWhen") at = $(i + 1)}
    $0 ~ "tag=.*" app ".*ScheduledNotificationReceiver" && at {print at}' | sort -n | head -1
}

one_workout() {
  do_it start
  for _ in $(seq 90); do
    [ "$(ask do skip)" = live ] || break
    sleep 0.3
  done
  shell rm -f "$data/cache/ask" > /dev/null
  do_it answer
  sleep 1.5
  go_home
}

measure() {
  local app_pid w1 n first all
  build=$2
  : > "$table.$build"
  say "Measuring the $2 version"
  a uninstall "$app" > /dev/null 2>&1
  put "$1"
  open_app "$2 version, first start" 50 || return 1
  do_it years "$workouts"
  sleep 6
  shell am force-stop "$app"
  all=
  for n in 1 2 3 4 5; do
    first=$(shell am start -S -W -n "$app/.MainActivity" | sed -n 's/^TotalTime: //p')
    all="$all $first"
    sleep 5
  done
  row "start until the first picture" "$(printf '%s\n' $all | sort -n | sed -n 3p) ms, middle of 5"
  sleep 6
  shell dumpsys battery unplug > /dev/null
  shell dumpsys batterystats --reset > /dev/null
  go_home
  do_it answered
  sleep 9
  n=$(value .answered)
  [ "${n:--1}" -ge 0 ] 2> /dev/null && row "one change until Home shows it" "$n ms, $workouts workouts" ||
    silent "one change until Home shows it"
  memory "memory at the start"

  do_it ready
  press "Your course" 2
  back 1
  cost "Home, drawing moves" 12
  still_frames
  cost "Home, drawing has stopped" 12
  press "Your course" 3
  cost "course page" 12
  back 2

  do_it sets
  do_it start
  do_it until work
  sleep 1
  cost "set by sets" 14
  do_it until rest
  sleep 1
  cost "rest" 14
  do_it time
  do_it until work
  sleep 1
  cost "set by time" 14
  do_it plank
  sleep 4
  cost "plank" 12
  do_it time
  do_it start
  do_it until rest
  sleep 1
  press Pause 2
  cost "paused" 12
  press Resume 1
  do_it until rest
  sleep 1
  home
  sleep 2
  cost "other app in front, rest" 16
  row "wakelock in a rest" "$(awake)"
  row "alarms in a rest" "$(rings LIVE_ACTION)"
  shell input keyevent POWER > /dev/null
  sleep 3
  cost "screen off" 30
  shell input keyevent WAKEUP > /dev/null
  shell wm dismiss-keyguard > /dev/null
  back_in
  do_it ready
  sleep 3
  row "wakelock after the workout" "$(awake)"
  row "alarms after the workout" "$(rings LIVE_ACTION)"
  go_home
  memory "memory after 1 workout"

  do_it sets
  app_pid=$(pid)
  w1=$(wrote "$app_pid")
  one_workout
  sleep 2
  row "written in one workout" "$((($(wrote "$app_pid") - w1) / 1024)) KB, file $(shell stat -c %s "$data/shared_prefs/FlutterSharedPreferences.xml" | awk '{printf "%d", $1 / 1024}') KB"
  for n in 3 4 5; do one_workout; done
  sleep 3
  memory "memory after 5 workouts"
  shell dumpsys batterystats --charged "$app" | grep -E 'Estimated power|Uid u0|Wake lock .*gymmane|Total cpu time' | head -6
  shell dumpsys battery reset > /dev/null
  no_errors "the $2 version"
}

short_text() {
  shell dumpsys notification --noredact | awk -v app="pkg=$app" '/NotificationRecord\(/ {on = index($0, app) > 0} /NotificationChannel\{/ {on = 0} on' |
    sed -n 's/.*android\.shortCriticalText=[A-Za-z]* (\(.*\)).*/\1/p' | head -1
}

on_shade() {
  noted | grep -q 'android.title'
}

swipe_note() {
  local title spot
  title=$(noted | sed -n 's/.*android\.title=[A-Za-z]* (\(.*\)).*/\1/p' | head -1)
  shell cmd statusbar expand-notifications > /dev/null
  sleep 2
  shell uiautomator dump /sdcard/shade.xml > /dev/null
  spot=$(shell cat /sdcard/shade.xml | tr '>' '\n' | grep -F "text=\"$title\"" | grep -oE 'bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' | head -1 | grep -oE '[0-9]+' | paste -sd' ')
  set -- $spot
  [ -n "${4:-}" ] || { echo "       \"$title\" is not in the shade"; shell cmd statusbar collapse > /dev/null; return 1; }
  shell input swipe 90 $((($2 + $4) / 2)) 470 $((($2 + $4) / 2)) 160 > /dev/null
  sleep 0.6
}

clock_on() {
  shell settings put global auto_time 0
  shell date "@$1" > /dev/null
}

real_time() { clock_on $(($(date +%s) + ${1:-0})); }

killed() {
  shell kill -9 "$(pid)" > /dev/null
  sleep 3
  back_in 14
}

fresh_course() {
  shell am force-stop "$app"
  real_time
  sleep 1
  back_in 12
  do_it sets
  do_it years 20
  sleep 2
  go_home
}

behaviour() {
  local was at left short n step next ring days now off to
  say "The notification"
  a uninstall "$app" > /dev/null 2>&1
  put "$now_apk"
  open_app "this version, first start" 50 || return 1
  fresh_course
  do_it time
  do_it start
  do_it until rest
  sleep 1
  unposted
  sleep 10
  n=$(posted)
  [ "$n" -le 2 ] && right "in front it is not renewed every second ($n in 10 s)" || wrong "in front it is not renewed every second" "$n in 10 s"
  do_it until rest
  shell cmd statusbar expand-notifications > /dev/null
  sleep 3
  left=$(value .left)
  short=$(short_text)
  n=$(awk -F: '{print $1 * 60 + $2}' <<< "${short:-9:59}")
  [ $((n - left)) -ge -2 ] && [ $((n - left)) -le 2 ] && right "the shade over the app shows the right time ($short, page $left s)" ||
    wrong "the shade over the app shows the right time" "notification \"$short\", page $left s"
  sleep 4
  now=$(short_text)
  [ "$now" != "$short" ] && right "and it goes on counting ($now)" || wrong "and it goes on counting" "$now"
  picture "shade over the app"
  shell cmd statusbar collapse > /dev/null
  sleep 2
  do_it until rest
  was=$(value '[.at,.set]|tojson')
  home
  sleep 1
  unposted
  sleep 6
  n=$(posted)
  [ "$n" -ge 4 ] && right "behind another app it counts every second ($n in 6 s)" || wrong "behind another app it counts every second" "$n in 6 s"
  swipe_note
  sleep 0.5
  if on_shade; then
    echo "       this Android does not let it be swiped away, or it came back at once"
    sleep 4
  else
    sleep 4
    on_shade && wrong "swiped away it stays away" "$(noted)" || right "swiped away it stays away"
  fi
  shell cmd statusbar collapse > /dev/null
  until_is "the rest ends all the same" ".phase != \"rest\" and .runs" 130
  sleep 1.5
  on_shade && right "with the next part it is back" || wrong "with the next part it is back"

  say "Screen off for a whole break"
  back_in
  do_it start
  do_it until rest
  at=$(ask state)
  shell input keyevent POWER > /dev/null
  sleep 95
  now=$(ask state)
  jq -n -e --argjson a "$at" --argjson b "$now" \
    '(($b.elapsed - $a.elapsed) - ($b.clock - $a.clock) / 1000 | fabs) < 3 and $b.runs and ([$a.at, $a.set, $a.phase] != [$b.at, $b.set, $b.phase])' > /dev/null &&
    right "the workout went on by itself, on time" || wrong "the workout went on by itself, on time" "$at / $now"
  shell input keyevent WAKEUP > /dev/null
  shell wm dismiss-keyguard > /dev/null

  say "Closed by Android in a set"
  back_in
  do_it sets
  do_it start
  do_it until work
  sleep 3
  was=$(value '[.at,.set,.done,.phase]|tojson')
  home
  sleep 2
  killed
  is "left first: the same set again, waiting" ".live and .paused and ([.at,.set,.done,.phase]|tojson) == $(jq -n --arg w "$was" '$w')"
  press Resume 1
  do_it until rest
  sleep 1
  do_it until work
  sleep 3
  was=$(value '[.at,.set,.done]|tojson')
  killed
  is "in front: before the same set, nothing finished is lost" ".live and .paused and ([.at,.set,.done]|tojson) == $(jq -n --arg w "$was" '$w')"

  say "The training reminder"
  fresh_course
  do_it remind
  sleep 2
  do_it start
  do_it over
  do_it answer
  sleep 3
  home
  sleep 2
  next=$(value .course.next)
  ring=$(first_ring)
  days=$(shell date -d "@$((${ring:-0} / 1000))" +%Y%m%d)
  to=$(shell date -d "@$(($(shell date +%s) + next * 86400))" +%Y%m%d)
  [ -n "$ring" ] && [ "$days" = "$to" ] && right "after the answer the first one is on the next day of the course ($days)" ||
    wrong "after the answer the first one is on the next day of the course" "alarm ${days:-none}, course $to"
  do_it off
  sleep 3
  ring=$(first_ring)
  hour=$(shell date -d "@$((${ring:-0} / 1000))" +%H%M)
  [ "$hour" = 1800 ] && right "paused: the reminder for own workouts goes on" ||
    wrong "paused: the reminder for own workouts goes on" "$hour"
  do_it on
  sleep 3
  n=$(rings ScheduledNotificationReceiver)
  [ "$n" -gt 0 ] && right "carried on: $n are planned again" || wrong "carried on: they are planned again"
  back_in
  do_it sick
  sleep 3
  n=$(rings ScheduledNotificationReceiver)
  [ "$n" = 0 ] && right "sick: no reminder is left" || wrong "sick: no reminder is left" "$n"
  fresh_course
  do_it remind
  sleep 1
  do_it later 60
  sleep 2
  go_home
  says "it says when it asks again" "You get asked again"
  home
  sleep 1
  shell input keyevent POWER > /dev/null
  sleep 75
  shell dumpsys notification --noredact | grep -qE "pkg=$app .*id=(10[1-9][0-9]|11[0-9][0-9]) " && right "a notification asks at that time, screen off" ||
    wrong "a notification asks at that time, screen off" "$(noted)"
  shell input keyevent WAKEUP > /dev/null
  shell wm dismiss-keyguard > /dev/null
  back_in
  do_it later 40
  sleep 55
  case "$(ask words)" in
    *"You get asked again"*) wrong "Home left open changes by itself at that time" "$(ask words)" ;;
    *) right "Home left open changes by itself at that time" ;;
  esac

  say "A wrong clock"
  fresh_course
  step=$(value .course.step)
  next=$(value .course.next)
  shell am force-stop "$app"
  real_time $((365 * 86400))
  back_in 14
  echo "       a year ahead: step $(value .course.step), $(value .course.day)"
  home
  sleep 2
  shell am force-stop "$app"
  real_time
  back_in 14
  is "put right again, the step and the next day are the same" ".course.step == $step and .course.next == $next"

  say "Sick for 60 days"
  fresh_course
  do_it sick
  sleep 2
  shell am force-stop "$app"
  real_time $((60 * 86400))
  back_in 14
  do_it better
  sleep 1
  step=$(value .course.step)
  home
  sleep 2
  back_in
  is "better: the step is the same after leaving the app" ".course.step == $step"
  shell am force-stop "$app"
  back_in 14
  is "better: and after closing it" ".course.step == $step"

  say "Ending before the first set"
  fresh_course
  do_it start
  sleep 1
  do_it leave
  sleep 2
  go_home
  is "Home still offers the workout of today" '(.live | not) and .course.day != "done" and .course.next == 0'

  say "How was it, after midnight"
  fresh_course
  now=$(shell date +%s)
  off=$(($(shell date +%z | sed -E 's/([+-])([0-9]{2})([0-9]{2})/\1(10#\2 * 3600 + 10#\3 * 60)/')))
  to=$((now + off - (now + off) % 86400 - off))
  shell am force-stop "$app"
  clock_on $((to + 23 * 3600 + 50 * 60))
  back_in 14
  do_it start
  do_it over
  sleep 2
  is "the question is open" .over
  home
  sleep 2
  clock_on $((to + 86400 + 5 * 60))
  killed
  is "it is still there after midnight and a restart" '.over and .route == "session"'
  do_it answer
  sleep 2
  is "the answer counts" '(.live | not) and .last.felt == 0'
  shell am force-stop "$app"
  real_time
  shell settings put global auto_time 1
  no_errors "the behaviour"
}

now_apk=$now
workouts=400
shell settings put system screen_off_timeout 1800000
: > "$rows"
[ -n "$older" ] && { measure "$older" old || failed=1; }
measure "$now_apk" new || failed=1

say "Side by side"
of() { grep -F "$2	" "$table.$1" 2> /dev/null | head -1 | cut -f2; }
printf 'TABLE  %-32s | %-64s | %s\n' "" "before" "now"
while IFS= read -r name; do
  printf 'TABLE  %-32s | %-64s | %s\n' "$name" "$(of old "$name")" "$(of new "$name")"
done < "$rows"

behaviour || failed=1
