say "This version"
shell settings put system screen_off_timeout 1800000
put "$now"
open_app "first start" 50 || exit 1
saved=$(value .saved)

by_time() {
  press Settings 2.5
  press Time 1
  is "workouts go by time now" '.by == "time"'
  back 2
}

onward() {
  if [ "$(ask Continue)" != none ]; then press Continue "${1:-1}"; else press "Skip ahead" "${1:-1}"; fi
}

to_muscles() {
  press "My workouts" 2.5
  reach "Pick muscles" 2
}

say "Picking"
by_time
to_muscles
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

say "A heavy barbell goes by sets"
is "it starts by itself, with the reps to do" '.live and .route == "session" and .phase == "work" and .set == 0 and .reps > 0'
[ "$(value .live)" = true ] || exit 1
ask words
drawing "the drawing moves" 1.7 moves
kg=$(value .kg)
press "Change the weight"
press Increase
is "the weight goes up" ".kg > $kg"
press "Change the weight"
sleep 6
is "it waits until you are done" '.phase == "work" and .set == 0 and .done == 0'
press Continue 1.5
is "Continue counts the set" '.phase == "rest" and .done == 1'
ring
press "Back one set" 1.5
is "Back does the set again" '.phase == "work" and .set == 0 and .done == 0'
press Continue 1.5
press Continue 1.5
is "Continue ends the rest" '.phase == "work" and .set == 1'
reps=$(value .reps)
press "I did fewer" 2
press Decrease
press Save 1.5
is "I did fewer keeps the real number" ".done == 2 and .phase == \"rest\""
ask words
fine "a barbell by sets"

say "The next one goes by time"
onward
until_is "the next exercise starts by itself" '.at == 1 and .phase == "work" and .set == 0 and .reps == null' 14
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
onward
is "Continue ends the set and counts it" '.phase == "rest" and .done == 3'
ask words
ring
press "Back one set" 1.5
is "Back does the set again" '.phase == "work" and .set == 0 and .done == 2'
sleep 5
onward
fine "the running page"

say "The list"
press "More options" 1.5
is "the list waits" .paused
ask words
at=$(value .at)
second=$(ask words | tr '|' '\n' | sed 's/^ *//; s/ *$//' | grep -vE '^[0-9]|^Done$|^Swap$|^Skip|^End|^Set |^Next|^Rest$|kg$|left$|^$' | tail -1)
press "$second" 1.5
is "a tap on another exercise goes there" "(.paused | not) and .at != $at and .phase == \"ready\""
onward 4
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
  *Pause*Continue*) right "the notification has Pause and Continue" ;;
  *) wrong "the notification has Pause and Continue" "$(noted)" ;;
esac
button pause
is "Pause in the notification" .paused
noted
shade Resume
is "Resume, tapped in the notification" '.paused | not'
until_is "a rest or a set with time left" '.runs and .left > 6' 30
was=$(value '[.at,.set,.phase]|tojson')
button skip
is "Continue in the notification" "([.at,.set,.phase]|tojson) != $(jq -n --arg w "$was" '$w') or .left <= 3"
back_in
is "opening the app shows the same workout" '.route == "session" and .live and .runs'
ask words
case "$(ask words)" in *"Rest over"*) wrong "nothing covers the page" ;; *) right "nothing covers the page" ;; esac
fine "in the background"

say "Leaving and coming back"
shell input keyevent BACK > /dev/null
sleep 2
is "Back pauses and leaves the page" '.route != "session" and .paused and .live'
ask words
press "Resume workout" 2
is "the small bar brings it back" '.route == "session" and (.paused | not)'
back 2
while [ "$(value .route)" != home ]; do back 2; done
is "Home says that it stopped halfway" '.today == "parked" and .paused and .live'
ask words
press "Carry on" 2
is "Carry on brings it back" '.route == "session" and (.paused | not)'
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
saved=$(value .saved)
by_time
to_muscles
reach Cardio 2
is "cardio is ready" '.step == "review" and .picks == 1'
ask words
press Start 1
is "it starts by itself with a countdown" '.live and .phase == "ready" and .runs and .left <= 5'
ring
until_is "cardio runs in minutes" '.phase == "work" and .whole >= 300' 14
ring
says "a workout by time has Pause and Skip" min
press Pause 1
is "Pause stops it" .paused
press Resume 1
press "More options" 1.5
press "End workout" 2
says "it asks why" "too hard" "No time" "sick" "Just stopping"
press "Just stopping" 2
is "ending saves what was done" ".over and .saved == $((saved + 1))"
ask words
reach Done 2
saved=$(value .saved)
while [ "$(value .route)" != home ]; do back 2; done

say "A whole workout by itself"
to_muscles
reach Warm-up 2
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
ask words
reach Done 2
is "and it is in the history" ".saved == $((saved + 1)) and (.live | not) and .route != \"session\""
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
