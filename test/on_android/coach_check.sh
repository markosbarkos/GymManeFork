next() { press Next "${1:-2}"; }

through() {
  local now last= line
  for _ in $(seq 60); do
    now=$(ask state)
    here
    line=$(jq -r '"\(.name) | \(.phase) \(.set)"' <<< "$now")
    [ "$line" != "$last" ] && echo "       $line"
    last=$line
    jq -e .over <<< "$now" > /dev/null && return 0
    if [ "$(ask Continue)" = none ]; then sleep 1; else press Continue 1; fi
  done
  wrong "the workout ends" "$now"
}

days_on() {
  shell settings put global auto_time 0
  shell date "@$(($(shell date +%s) + $1 * 86400))" > /dev/null
  shell am force-stop "$app"
  back_in 14
}

say "This version"
shell settings put system screen_off_timeout 1800000
put "$now"
shell "mkdir -p $data/cache; touch $data/cache/fresh; chmod 644 $data/cache/fresh"
open_app "first start" 45 || exit 1

say "The introduction"
is "a new phone starts with it" '(.started | not) and .course == null'
says "the opening page" "0 of 7" "GymMane" "Let’s get started"
press Start 2
says "step 1" "1 of 7" "Date of birth" Height Weight
press Pick 2
press Save 1.5
press Male 1
ask words
next
says "step 2" "2 of 7" "When are you free?" Monday
press "Add a time" 2
press Save 1.5
for day in W F; do
  press "$day" 1
  press "Add a time" 2
  press Save 1.5
done
ask words
press "Ask AI" 2.5
ask words
back
next
says "step 3" "3 of 7" Home Outdoors Gym
press Home 1
next
says "step 4" "4 of 7" Mat "Pull-up bar"
press "Pull-up bar" 1
next
says "step 5" "5 of 7" Easy Medium Hard
press Easy 1
next
says "step 6" "6 of 7" "By sets" "By time"
next
says "step 7" "7 of 7" "Your band"
ask words
if [ "$(ask Later)" != none ]; then press Later 2; else next; fi
until_says "the course is ready" 10 "Your course is ready"
press "Let’s go" 3
is "Home shows the first workout" '.started and .route == "home" and .today == "course" and .course.step == 1 and .course.day == "ready" and (.course.moves | length) >= 4'
ask words
fine "the introduction"
no_errors "the introduction"

say "The course"
press "Your course" 2.5
says "the line of steps" "Your course" "Step 1" "Learn the moves" "0 of 4 workouts done"
press "Learn the moves" 2.5
is "a step opens" '.sheets == 1'
ask words
back
back 2
is "back goes home" '.route == "home"'
press "What’s in it" 2.5
is "the list of today opens" '.sheets == 1'
ask words
back
fine "the course"

say "The first workout"
press "START WORKOUT" 2
is "a new move first shows how it goes" '.live and .phase == "learn"'
ask words
drawing "the drawing moves" 1.7 moves
press Continue 1.5
is "then the first set" '.phase == "work" and .set == 0'
press Continue 1.5
is "Continue counts it, and the break shows the next new move" '.done == 1 and .phase == "learn"'
ring
at=$(value '[.at,.done]|tojson')
home
sleep 2
shell kill -9 "$(pid)"
sleep 3
back_in 14
is "after Android closed it, it waits where it was" ".live and .paused and ([.at,.done]|tojson) == $(jq -n --arg w "$at" '$w')"
press Resume
through
until_says "it asks how it was" 6 "How was it?" "Too easy" "Just right" "Too hard" "First workout"
press "Just right" 3
is "done for today, one good workout" '.route == "home" and .today == "done" and .course.day == "done" and .course.good == 1 and .course.count == 1 and .saved == 1 and .last.course == 1'
ask words
press Progress 2.5
reach Achievements 2.5
says "it is in the achievements" "First workout" New
ask words
back
back 2
fine "the first workout"
no_errors "the first workout"

say "The next one"
for _ in 1 2 3 4; do
  days=$(value '[.course.next, 1] | max')
  echo "       in $days days"
  days_on "$days"
  [ "$(value .today)" = ask ] && break
  is "a rest day never names itself" \
    '(.today == "rest" and .course.next > 0) or (.today == "wait" and .course.day == "later" and .course.next == 0)'
  ask words
done
is "it asks when the rest is over" '.today == "ask" and .course.day == "ask" and .course.next == 0'
ask words
press Yes 2
says "how hard" "Go easy" "Go normal"
back
is "back leaves the question" '.today == "ask" and .sheets == 0'
press "Not yet" 2
says "why not" "more hours" tired busy sick
ask words
press "I’m sick, pause my course" 2
is "sick stops the course" '.today == "sick" and .course.sick'
ask words
press "I’m better" 2
is "better starts it again" '.today == "course" and (.course.sick | not) and .course.day == "ready"'
fine "the questions"
no_errors "the questions"

say "Too hard"
go_home
press "START WORKOUT" 2
is "it starts" '.live and .route == "session"'
ask words
press "More options" 1.5
press "End workout" 2
says "it asks why" "too hard" "No time" sick "Just stopping"
press "It’s too hard" 3
is "the workout is over" '.live | not'
ask words
go_home
is "the course goes on" '.course.count >= 1 and (.course.sick | not)'
ask words
fine "ending it early"
no_errors "ending it early"

say "Random taps in the course"
go_home
press "Your course" 2
a logcat -b crash -c
patience=150 shell monkey -p "$app" --throttle 70 --pct-syskeys 0 --pct-appswitch 0 --pct-anyevent 0 -s 31 800 | tail -2
sleep 3
fine "random taps in the course"
no_errors "random taps in the course"
counted 4
