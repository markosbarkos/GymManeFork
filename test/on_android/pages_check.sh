chest=0.245,0.21
thigh=0.165,0.5
belly=0.2,0.33

tint() {
  local x y seen
  read -r x y _ <<< "$(ask "BodyTintMap@$2")"
  [ -n "$y" ] || { wrong "$1" "there is no map"; return 1; }
  shot map
  seen=$(look hue "$work/map.raw" "$x" "$y")
  case "$seen" in "$3 "*) right "$1 ($seen)" ;; *) wrong "$1" "it is $seen" ;; esac
}

hold() {
  local x y
  read -r x y _ <<< "$(ask "$1")"
  [ -n "$y" ] || { wrong "there is no \"$1\" on the screen"; return 1; }
  shell input swipe "$x" "$y" "$x" "$y" 900 > /dev/null
  sleep "$2"
}

keyboard() {
  local shown
  shown=$(shell dumpsys input_method | grep -oE 'mInputShown=(true|false)' | head -1 | cut -d= -f2)
  [ "$shown" = "$2" ] && right "$1" || wrong "$1" "shown: ${shown:-unknown}"
}

go_home() {
  for _ in 1 2 3 4 5; do
    [ "$(value .route)" = home ] && return 0
    back 1.5
  done
  wrong "back leads home" "$(ask words)"
}

say "This version"
shell settings put system screen_off_timeout 1800000
put "$now"
open_app "first start" 50 || exit 1
ask words
says "Home shows today" Today "Your course" "Custom workouts" Home Exercises Health Food

say "Muscles"
press Health 3
is "the Health page opens" '.route == "health"'
ask words
reach Muscles 3
is "Muscles opens from Health" '.route == "recovery"'
until_is "yesterday's hard chest and legs still rest" \
  '(.rests.chest | test("base 48, work 24")) and (.rests.quads | test("base 48, work 24, legs 12"))' 40
is "muscles that only helped rest less" '.rests.triceps | test("base 48") and (test("work") | not)'
is "the rest is ready" '(.rests | has("abdomen") or has("biceps")) | not'
value .rests
ask words
tint "the chest is orange" "$chest" orange
tint "the thighs are orange" "$thigh" orange
tint "the belly is green" "$belly" green
press "BodyTintMap@$chest" 2
says "a tap on the chest names it" Chest
press Chest 2
says "and tells why" "Basic rest" "48 h" "Hard workout" "+24 h"
ask words
back
is "back closes only that" '.route == "recovery"'
press Trained 2
ask words
tint "what was trained lights up" "$chest" orange
tint "what was not stays grey" "$belly" grey
press Resting 1.5
swipe 760 300
ask words
fine "Muscles"
no_errors "Muscles"

say "Progress"
go_home
press Progress 2.5
is "Progress opens" '.route == "progress"'
says "the three buttons" Week Month Year
ask words
press Month 1.5
ask words
tint "the chest is lit" "$chest" orange
tint "the belly is not" "$belly" grey
press "BodyTintMap@$chest" 1.5
tint "a tapped muscle turns white" "$chest" white
press Year 1.5
says "the year counts every workout" "$(value .year) workouts"
reach Strength 2.5
says "the lifts" "Barbell Bench Press" "Barbell Full Squat" "All records"
press "Barbell Full Squat" 1.5
ask words
back
reach Achievements 2.5
says "the achievements" "First workout" Workouts "Weeks in a row"
ask words
press "First workout" 2.5
is "a drawing opens its exercise" '.sheets >= 2'
back
back
is "back closes both" '.route == "progress" and .sheets == 0'
reach Body 2
says "the body page" Weight Photos
back
to_top
press "More options" 2
says "more" "Past workouts" Report Share
press "Past workouts" 3
is "the past workouts open" '.route == "history"'
back 2
is "and back again" '.route == "progress"'
fine "Progress"
no_errors "Progress"

say "One exercise"
go_home
press Exercises 3
press "Search exercises" 2.5
shell input text commando > /dev/null
sleep 2.5
shell input keyevent BACK > /dev/null
sleep 1
press "Commando Pull-up" 3
says "the page of a pull-up" "Commando Pull-up" "Mainly back"
press Muscles 2.5
says "its muscles" Most Some "A little" Back Biceps Chest
press Obliques 1.5
says "a tap says how much" "A little of the work"
back
press "How to" 2
ask words
back
is "back closes only that" '.sheets == 0'
fine "an exercise page"
no_errors "an exercise page"

say "Several exercises"
back 2
is "the list is there again" '.route == "exercises" and (.choosing | not)'
hold "Commando Pull-up" 2
is "holding one picks it" '.choosing and .picks == 1'
says "the bar for the picks" "1 picked" Save
press "Search exercises" 2
press "Search exercises" 2.5
shell input text "tuck%sjump" > /dev/null
sleep 2.5
shell input keyevent BACK > /dev/null
sleep 1
is "searching keeps it" '.choosing and .picks == 1'
press "Tuck Jump" 2
is "a tap picks one more" '.choosing and .picks == 2'
press Save 2.5
press Save 3
is "Save makes a workout of them" '(.own | length) >= 1 and (.choosing | not) and .route == "exercises"'
value .own
hold "Tuck Jump" 2
press Cancel 2
is "X ends it" '.route == "exercises" and (.choosing | not)'
hold "Tuck Jump" 2
back 2
is "back ends it too" '.route == "exercises" and (.choosing | not)'
hold "Tuck Jump" 2
press "Start now" 3
is "Play starts at once" '.route == "session" and .live and .many == 1 and .name == "Tuck Jump"'
press "More options" 2
press "End workout" 2
press "Just stopping" 3
is "and it can be ended" '.live | not'
fine "several exercises"
no_errors "several exercises"

say "Nutrition"
go_home
press Food 3
is "Nutrition opens from the bar" '.route == "nutrition"'
ask words
press Lunch 2.5
says "the picker" Egg Banana Favourites Done
press Egg 1
press Egg 1
is "two taps are two eggs" '.eaten == ["lunch Egg 100 g"]'
press "One less" 1
is "the badge takes one back" '.eaten == ["lunch Egg 50 g"]'
press Done 1
sleep 6
is "nothing covers the page after a first meal" '.route == "nutrition" and .sheets == 0'
says "the meal shows it" Egg
shell settings put secure show_ime_with_hard_keyboard 1
press "What did you eat?" 3
hold Egg 2.5
ask words
back
says "holding a food opens it, back closes it" Favourites Done
press _SearchInput 3
keyboard "the keyboard opens" true
shell input text banana > /dev/null
sleep 2.5
ask words
case "$(ask words)" in *"Greek Yogurt"*) wrong "the search shows only what fits" ;; *Banana*) right "the search shows only what fits" ;; *) wrong "the search finds it" ;; esac
press Banana 2.5
is "search and one tap add a banana" '.eaten | length == 2 and any(.[]; test("Banana 120 g$"))'
keyboard "the keyboard closes after that" false
press Done 2
is "and the page is back" '.route == "nutrition"'
reach Water 1.5
is "a tap on the bottle adds a glass" '.water > 0'
reach "Meal ideas" 3
says "ideas that fit the day" "Fits your day" "What I have"
back
reach "This week" 2.5
says "the week" "This week"
back
is "back closes only that" '.route == "nutrition"'
to_top
press "More options" 2
says "more" "Daily goals" "Page settings"
back
fine "Nutrition"
no_errors "Nutrition"

say "Settings"
go_home
press Settings 3
is "Settings opens from the gear" '.route == "preferences"'
says "sets or time" Sets Time
ask words
press Time 1
is "one tap changes it" '.by == "time"'
press Sets 1
is "and back" '.by == "sets"'
back 2
is "back goes home" '.route == "home"'
no_errors "Settings"

say "Closed by Android"
was=$(value '.eaten|tojson')
home
sleep 3
shell kill -9 "$(pid)"
sleep 3
back_in 14
is "the food is still there" "(.eaten|tojson) == $(jq -n --arg w "$was" '$w')"
is "the rest is still counted" '.rests.chest | test("base 48, work 24")'

say "Sideways and with large letters"
go_home
for tab in Exercises Health Food Home; do
  press "$tab" 2.5
  shell settings put system accelerometer_rotation 0
  shell settings put system user_rotation 1
  sleep 4
  shell settings put system user_rotation 0
  sleep 3
done
shell settings put system font_scale 1.3
sleep 4
for tab in Exercises Health Food Home; do
  press "$tab" 2.5
  ask words
done
press Progress 2.5
is "Progress with large letters" '.route == "progress"'
reach Achievements 2.5
ask words
back
back 2
shell settings put system font_scale 1.0
sleep 3
fine "turning the phone and large letters"
no_errors "turning the phone and large letters"

say "Random taps on the pages"
a logcat -b crash -c
patience=150 shell monkey -p "$app" --throttle 70 --pct-syskeys 0 --pct-appswitch 0 --pct-anyevent 0 -s 23 900 | tail -2
sleep 3
fine "random taps on the pages"
no_errors "random taps on the pages"
counted 6
