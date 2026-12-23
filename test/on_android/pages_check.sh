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

no_errors() {
  local many
  many=$(grep -a -cE 'check error|Unhandled Exception' "$work/log.txt")
  if [ "$many" = 0 ]; then
    right "$1: no errors in the log"
  else
    wrong "$1: $many errors in the log" "$(grep -a -A4 -E 'check error|Unhandled Exception' "$work/log.txt" | cut -c1-260 | head -12)"
  fi
}

say "This version"
shell settings put system screen_off_timeout 1800000
put "$now"
open_app "first start" 50 || exit 1
medals
ask words

say "Recovery"
reach Recovery 3
is "Recovery opens from Home" '.route == "recovery"'
until_is "yesterday's hard chest and legs still rest" \
  '(.rests.chest | test("^84 h: base 48, work 24, sleep 12$")) and (.rests.quads | test("^96 h: base 48, work 24, legs 12, sleep 12$"))' 40
is "muscles that only helped rest less" '.rests.triceps | test("^60 h: base 48, sleep 12$")'
is "the rest is ready" '(.rests | has("abdomen") or has("biceps")) | not'
value .rests
ask words
tint "the chest is orange" "$chest" orange
tint "the thighs are orange" "$thigh" orange
tint "the belly is green" "$belly" green
press "BodyTintMap@$chest" 2
says "a tap on the chest tells why" "Basic rest" "48 h" "Hard workout" "+24 h" "Slept" "+12 h"
ask words
back
is "back closes only that" '.route == "recovery"'
press "Ready now" 2
says "the list of ready muscles" "Abdomen" "Not trained yet"
back
swipe 760 300
ask words
fine "Recovery"
no_errors "Recovery"

say "Progress"
back 2
is "back goes home" '.route == "home"'
press PROGRESS 2.5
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
reach Body 2
says "the body page" Weight Measurements Photos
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

say "Nutrition"
press HOME 2.5
to_top
reach Nutrition 4
is "Nutrition opens from Home" '.route == "nutrition"'
ask words
press Lunch 2.5
says "the picker" Egg Banana Favourites Done
press Egg 1
press Egg 1
is "two taps are two eggs" '.eaten == ["lunch Egg 100 g"]'
press "One less" 1
is "the badge takes one back" '.eaten == ["lunch Egg 50 g"]'
press Done 1
until_says "the first meal is an achievement" 15 "First bite" "Awesome!"
back 2
is "back closes only the achievement" '.route == "nutrition"'
medals
says "the meal shows it" Egg kcal
shell settings put secure show_ime_with_hard_keyboard 1
press "What did you eat?" 3
hold Egg 2.5
ask words
back
says "holding a food opens it, back closes it" Favourites Done
press "What did you eat?" 3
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

say "Closed by Android"
was=$(value '.eaten|tojson')
home
sleep 3
shell kill -9 "$(pid)"
sleep 3
back_in 14
medals
is "the food is still there" "(.eaten|tojson) == $(jq -n --arg w "$was" '$w')"
is "the rest is still counted" '.rests.chest | test("^84 h")'

say "Sideways and with large letters"
for tab in PROGRESS HOME; do
  press "$tab" 2
  shell settings put system accelerometer_rotation 0
  shell settings put system user_rotation 1
  sleep 4
  shell settings put system user_rotation 0
  sleep 3
done
to_top
reach Nutrition 3
for turn in 1 0; do shell settings put system user_rotation "$turn"; sleep 4; done
shell settings put system font_scale 1.3
sleep 4
is "Nutrition with large letters" '.route == "nutrition"'
ask words
back 2
reach Recovery 3
is "Recovery with large letters" '.route == "recovery"'
ask words
back 2
press PROGRESS 2
is "Progress with large letters" '.route == "progress"'
ask words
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
