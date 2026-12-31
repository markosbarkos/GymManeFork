# Faults QA-060 to QA-229

> Written by **Claude (QA audit)**, 2026-12-31, version 1.1.2+30. Three rounds of several agents, each with its own part of the app. Summary and results: section 11 of [QA_REPORT.md](QA_REPORT.md).

Every entry has the exact steps, the cause, the fix and the test. "Seen" is what the app did before. A number with a letter belongs to the same topic. Older commit messages of the storage part use QA-110 to QA-119 for what is called QA-109c to QA-109l here.

## Round 1: Workouts and coaching

### QA-060 · High · "Finish session" tapped twice saves two workouts

- **Steps:** Start your own workout on the log page, tick a set, tap "Finish session" twice quickly. **Expected:** One workout in history, counted once in progress. **Seen:** Two identical workouts.
- **Cause:** finishSession did not check that the session was already complete.
- **Fix:** A finished (or missing) session returns at once. **Test:** QA-060 "Finish session" tapped twice saves one workout.

### QA-061 · High · Course workout is never counted when the app is closed at "How was it?"

- **Steps:** Finish a course workout, close the app on the question, open it again (also the day after). **Expected:** The question comes back; the course counts the workout once. **Seen:** The workout was in history, but the course count stayed 0 and the next day was not moved.
- **Cause:** The course was only settled when the question was answered, and the finished session was not saved.
- **Fix:** The course keeps the finished workout (`open` in the course JSON) until it is answered; on a later day it is settled without an answer, for the day it was done. See also QA-079b. **Test:** Three tests named QA-061 in course_test, one in course_screen_test (the reviewer has now seen that one fail without the fix too).

### QA-062 · High · A workout counted twice for the course, or lost its course mark

- **Steps:** a) Own workout, "Count for your course", keep training, finish. b) Reopen today's course workout and finish it. **Expected:** Counted once, mark and answer kept. **Seen:** a) Mark lost, offered again, course count 2. b) Mark and answer gone, Home said rest day.
- **Cause:** Saving a reopened workout rebuilt the entry without course, felt and level.
- **Fix:** Those fields are kept from the reopened workout. **Test:** Two tests named QA-062 in course_test.

### QA-063 · Medium · A workout past midnight gives two rest days in a rotation

- **Steps:** Rotation A, rest, B. Train A from 23:30 to 00:20. **Expected:** One rest day. **Seen:** Two rest days.
- **Cause:** The rotation advanced from the end date, not the day the workout belongs to.
- **Fix:** The rotation advances from the workout's own day. **Test:** QA-063 a workout past midnight is followed by one rest day, not two.

### QA-064 · Medium · Opening an old workout again makes the course harder and forgets the weight picked for next time

- **Steps:** Continue the same old workout and save it five times; separately, pick a weight for next time and edit an old workout. **Expected:** Nothing changes for the course; the picked weight stays. **Seen:** Hidden skill rose from 1.00 to 1.05; the picked weight was gone.
- **Cause:** Learning and clearing of the next weight ran on every save.
- **Fix:** The course learns only at the first save; the next weight is kept when an older workout is edited. The same mistake for a forgotten workout is QA-073. **Test:** Two tests named QA-064.

### QA-065 · Medium · "Continue" and "Log a workout" in the day sheet act on another, paused workout

- **Steps:** Pause a workout, open a past day in history, tap Continue or Log a workout. **Expected:** Not offered while a workout is open. **Seen:** Continue did nothing, or the picked exercise went into the paused workout.
- **Cause:** The sheet asked whether a session was running, not whether one was open.
- **Fix:** Uses `sessionOpen`. The pencil also opens the training day instead of the calendar day (that line has no test of its own). **Test:** QA-065 QA-069 the day sheet leaves an open workout alone and shows records in the own unit.

### QA-066 · Medium · A workout written down for today before noon is dated in the future

- **Steps:** In the morning: history, today, Log a workout. **Expected:** Dated now at the latest. **Seen:** Dated 12:00 today; muscles stayed fresh.
- **Cause:** Past-day logging always used noon.
- **Fix:** Today uses the current time. **Test:** QA-066 a workout written down for today is not dated in the future.

### QA-067 · Medium · The next course workout is off by an hour on clock-change days and by a day with an own start of the day

- **Steps:** Free time after midnight with an own day start; or a clock-change day. **Expected:** The free time as set. **Seen:** Wrong hour or wrong day.
- **Cause:** Times were built by adding durations to midnight and ignored the own start of the day.
- **Fix:** Built with `atClock`. **Test:** QA-067 a free time after midnight belongs to the evening before (rewritten by the reviewer; the change in today_state only differs on clock-change days and has no test).

### QA-068 · High · A course workout left halfway is not closed the next day; missed weeks are only noticed after a restart

- **Steps:** Leave a course workout halfway and open the app the next day; or keep the app open for weeks. **Expected:** Closed as "no time" with what was done; missed time taken into account. **Seen:** It stayed open; the course did not react.
- **Cause:** The course clean-up ran only on one path.
- **Fix:** It runs at start, when coming back and at the new day, with one hour of grace while someone is still training past midnight. **Test:** Three tests named QA-068 (one added and one strengthened by the reviewer, the hour of grace was not really tested before).

### QA-069 · Low · The record line of the day sheet shows kilograms for an exercise set to pounds

- **Steps:** Set an exercise to lb, open a day with a record. **Expected:** Pounds. **Seen:** The kilogram number.
- **Cause:** The label was written without the exercise id.
- **Fix:** Passes the id. **Test:** QA-065 QA-069 the day sheet ...

### QA-069b · High · A circuit spoils records, goals and the next weight

- **Steps:** Push-up record 15 reps and bench 60 kg, then a circuit with both. **Expected:** 15 reps, goal progress 15, next bench 60 kg. **Seen:** Record 0:40, goal best 0, 18 reps no record, next workout 0 kg.
- **Cause:** Circuits save sets with a time and no reps, and these were treated as normal sets.
- **Fix:** Such sets are left out of records, goals and suggestions for exercises counted in reps. **Test:** QA-069b a move done on the timer of a circuit leaves reps, records, goal and weight alone.

### QA-069c · Low · Breaks in a circuit count as training time

- **Steps:** 1 s of work, pause for 2.5 s, end. **Expected:** 1 to 3 s. **Seen:** 4 s.
- **Cause:** Wall time was used for the duration.
- **Fix:** Pauses are taken out. **Test:** QA-069c a break in a circuit is not training time, two quick taps start it once.

### QA-069d · Medium · The reminder still rings after a circuit, and stays away after today's workout is deleted

- **Steps:** Reminder set for today; do a circuit, or delete today's workout. **Expected:** No reminder after training; reminder back after deleting. **Seen:** The other way round.
- **Cause:** Reminders were not planned again on those paths.
- **Fix:** Both paths call syncTrainReminder. **Test:** QA-069d a circuit counts as trained today, a deleted workout does not.

### QA-069e · High · Two quick taps on Continue log a set nobody did, or skip the break

- **Steps:** Superset by sets, tap Continue twice within 80 ms on the page or in the notification. **Expected:** One set. **Seen:** Two sets, or the break skipped.
- **Cause:** The second tap was applied to the next step.
- **Fix:** Continue, skip, yes and back ignore taps for 350 ms after a change. Taps that cross to another page were still open, see QA-078. **Test:** QA-069e in guide_screen_test and live_session_test (the guard on "Yes" alone has no test).

### QA-069f · High · Importing the app's own CSV adds workouts a second time; NaN or Infinity stops the import

- **Steps:** Day with bench, plank and treadmill: export CSV, import it. **Expected:** 0 added. **Seen:** The day came in again (volume 500 to 1000). NaN, Infinity and 1e999 threw an error.
- **Cause:** The seconds column was not read, so the day looked different; numbers were not checked for being finite.
- **Fix:** Reads duration_s and ignores non-finite numbers. **Test:** Two tests named QA-069f.

### QA-069g · Medium · The report shows wrong records and leaves late workouts out of the sums

- **Steps:** Report with an exercise in lb, an assisted machine, and a workout at 02:30 with day start 4:00. **Expected:** Own unit, least help as best, workout in list and sums. **Seen:** Kilograms, most help as record, workout missing in the sums.
- **Cause:** Calendar day, general unit and plain maximum were used.
- **Fix:** Uses the training day, the exercise unit and the assisted rule. **Test:** QA-069g records in the report know own units, helping machines and the own start of the day.

### QA-069h · Low · The recap shows the most help of an assisted machine as the best

- **Steps:** Assisted machine with 50 kg and later 20 kg help, open the recap. **Expected:** 20 kg. **Seen:** 50 kg.
- **Cause:** The recap took the plain maximum.
- **Fix:** Uses the shared headline rule; the form comparison skips assisted machines (that second part has no test). **Test:** QA-069h the best of a helping machine in the recap is the least help.

### QA-069i · Medium · Time per muscle counts the planned time, not the time done

- **Steps:** Plank 3 x 30 s, stop each after 10 s. **Expected:** 200 s in the test case. **Seen:** 257 s.
- **Cause:** The planned length was used for timed sets.
- **Fix:** Uses the logged seconds, also for workouts without a length of their own. **Test:** QA-069i a set that was cut short counts the time that was done, not the planned one (one check added by the reviewer).

### QA-069j · Medium · A workout written down later is compared with workouts after it

- **Steps:** 70 kg last week, 90 kg yesterday; log a forgotten 77 kg four days back. **Expected:** A record, compared with 70 kg. **Seen:** No record and a wrong "since last time".
- **Cause:** The summary compared with all sessions.
- **Fix:** Only earlier sessions are compared. **Test:** QA-069j a workout written down later is compared with what came before it.

### QA-069k · Low · Home stays on "Later today" after the hours are over

- **Steps:** Choose "A few more hours", put the app in the background, come back later. **Expected:** The question again. **Seen:** Still "Later today".
- **Cause:** Coming back did not redraw Home when the day was the same.
- **Fix:** Coming back notifies the page. **Test:** QA-069k "A few more hours" are over when the app comes back.

### QA-069l · Medium · The "Previous" column shows another set than a tap takes over

- **Steps:** Last time with a warm-up 10x20 and 8x60; open the log page and tap the previous value. **Expected:** The column shows 8x60, the value that is filled in. **Seen:** It showed 10x20 and filled in 8x60.
- **Cause:** The column read last time's sets by position, the tap skipped warm-ups.
- **Fix:** Both use previousFor. **Test:** QA-069l the column with the last time shows the set that a tap takes over.

### QA-069m · Medium · The app opens straight on a workout paused since yesterday

- **Steps:** Start your own guided workout, leave it, open the app again 20 hours later. **Expected:** Home, with the paused workout waiting. **Seen:** The workout page.
- **Cause:** The rule for old workouts only looked at the running clock, but leaving always pauses.
- **Fix:** Course state steps back to Home when the last set is older than 6 hours. fit_state was not touched. **Test:** QA-069m a workout paused since yesterday waits on Home, one paused just now is opened.

### QA-069n · Medium · Corrections of a saved workout do not reach Health Connect

- **Steps:** Share workouts, then change the name, reps or sets of a saved one. **Expected:** The same record is updated. **Seen:** The old version stayed.
- **Cause:** Only taking out an exercise and changing the length were sent again.
- **Fix:** Rename, reps, added and removed sets call healthSave, with the same record id. This had a side effect for workouts of the band, fixed in QA-077. **Test:** QA-069n a changed name, set or rep count of a saved workout reaches Health Connect (checks the calls, not Android).

### QA-069o · Low · The typed weight for next time has no limit

- **Steps:** Three dots of an exercise, weight, type 99999999. **Expected:** At most 1000 kg, as elsewhere. **Seen:** The next workout starts with 99999999 kg.
- **Cause:** setNextKg only had a lower limit.
- **Fix:** Limited to 0 to 1000, non-finite ignored. **Test:** QA-069o a typed weight stays inside what a workout can hold.

### QA-069p · Low · Progress of a move without weight reads "0 kg" and "0 kg volume"

- **Steps:** Exercise page of Push-up, three dots, Progress, History. **Expected:** The reps or the time. **Seen:** 0 kg, 0 kg volume in each row.
- **Cause:** The row always printed weight and volume.
- **Fix:** Shows the best set when there is no weight; hides an empty volume. **Test:** QA-069p the history of a move without weight shows its reps, not 0 kg.

### QA-069q · Medium · After your own workout on a rest day of the course Home still says "Rest day"

- **Steps:** Course on, rest day, do your own workout, go Home. **Expected:** "Done for today" with that workout and the next date. **Seen:** "Rest day"; the map opened recovery.
- **Cause:** The rest-day card did not check whether you had trained.
- **Fix:** A trained rest day uses the done card. A stretch alone still leaves the rest day. **Test:** QA-069q a workout of your own on a rest day of the course is done for today.

### QA-069r · Low · The same workout has two lengths

- **Steps:** Workout of 25:50, compare the history list with the day sheet, report and recap. **Expected:** 26 min everywhere. **Seen:** 26 min in the list, 25 in the others.
- **Cause:** Some places rounded, others cut off.
- **Fix:** All round. **Test:** QA-069r a workout has the same length in the list, on the day and in the report (the two lines in the recap have no test).

### QA-069s · Low · A deleted exercise of your own stays in circuits, shown as its inner code

- **Steps:** Own exercise in a circuit, delete the exercise, open the circuit. **Expected:** The step is gone, as the delete question promises. **Seen:** A step with its inner code as name, whose time was missing from the saved workout.
- **Cause:** Deleting only cleaned routines.
- **Fix:** CircuitState also removes the step from circuits. Circuits damaged before this fix are not repaired. **Test:** QA-069s an exercise of your own that is deleted leaves its circuits too.

### Tests · Low · Tests that depended on the date or time they ran on

- **Steps:** Run the tests with a clock in January 2027, on a Monday just after midnight, on a clock-change day, and at 00:03. **Expected:** Pass. **Seen:** One failed in each case (home_test 'hábitos' from January 2027 on; course_test 'five steady weeks' at 00:03, found by the reviewer).
- **Cause:** Fixed dates and durations in the tests, not in the app.
- **Fix:** The tests use relative dates. **Test:** The same tests, run with a shifted clock.

### QA-070 · High · A workout from the history is lost after "Keep training"

- **Steps:** History, a past workout, Continue, Finish session, three dots, Keep training, then throw it away. **Expected:** The old workout is still there; the rotation stays where it was. **Seen:** 0 of 1 workouts left. When finished again instead, the rotation moved on.
- **Cause:** Finishing forgot that the workout came from the history.
- **Fix:** The mark is kept until "Keep training" and put back then. **Test:** QA-070 "Keep training" after "Continue" in the history can still be thrown away without losing the workout.

### QA-071 · Medium · "Continue" on last night's workout that ended after midnight opens it as a running workout without a next step

- **Steps:** Workout 23:31 to 00:01. The next day: history, that day, Continue. **Expected:** The page to change a past workout, as the question says. **Seen:** It was opened as a running workout with nothing left to do. From the code, the workout page then ends it at once; that last step was read, not seen on a screen.
- **Cause:** The day of the end was compared with today, not the day of the workout.
- **Fix:** Uses the workout's own day. **Test:** QA-071 a workout of last night that ended after midnight opens as a page to change, not as finished.

### QA-072 · Medium · A workout of today that goes on keeps its old end

- **Steps:** Finish at some time, later the same day Continue, add an exercise, finish. **Expected:** It ends now; muscles rest from now. **Seen:** The end stayed at the first finish (40 minutes too early in the probe) and the start moved back, so muscle rest and the band's heart rate used the wrong time.
- **Cause:** The saved entry always took the old date.
- **Fix:** When new sets were done it ends now, and the old record is taken out of Health Connect. Without new sets nothing moves. **Test:** QA-072 a workout of today that goes on ends when it really ends.

### QA-073 · Medium · Writing down a forgotten workout uses up the weight for next time and moves the rotation

- **Steps:** Weight for next time 72.5 kg, rotation next is B. Log a workout of routine C for 5 days ago. **Expected:** 72.5 kg and B stay. **Seen:** The weight was gone and the rotation moved to A.
- **Cause:** Every new entry was treated as the newest one.
- **Fix:** Both only change when no later workout has the exercise, or a routine of the rotation. **Test:** QA-073 a forgotten workout of an earlier day leaves the next weight and the rotation alone.

### QA-074 · Medium · Opening an old workout by time again makes the next one lighter

- **Steps:** By time, dumbbell press 3 x 5 at 8 kg. History, Continue, Finish. Start the exercise again. **Expected:** 8 kg, as before. **Seen:** 5 kg.
- **Cause:** The planned seconds of each set were not copied when the workout was opened again.
- **Fix:** They are copied. **Test:** QA-074 opening an old workout by time again does not make the next one lighter.

### QA-075 · Medium · Ending while the sides change loses the side that was done

- **Steps:** Side plank 30 s on one side, then End workout during "Switch sides". **Expected:** One set of 30 s is saved. **Seen:** A finished workout with 0 sets, nothing in the history.
- **Cause:** Only a set in progress was saved at the end, not the change of sides.
- **Fix:** The set counts with the side that was done, the same as when ending during the second side. **Test:** QA-075 ending while the sides change keeps the side that was done.

### QA-076 · Medium · A workout being written down gets three hours longer while the app is closed

- **Steps:** Log a workout for a past day, set 30 min, leave it open, open the app after 7 hours. **Expected:** 30 min. **Seen:** 210 min.
- **Cause:** The hand-written workout had a running clock, and the rule for old running workouts added 3 hours.
- **Fix:** A hand-written workout runs no clock. **Test:** QA-076 a workout being written down does not get longer while the app is closed.

### QA-077 · Medium · Naming or changing a workout of the band sends a second copy to Health Connect

- **Steps:** Share workouts, take over a run from the band, give it a name, or change its length or time. **Expected:** Nothing is sent, the band's own record is already there. **Seen:** A copy was sent.
- **Cause:** After the change it no longer looked like a workout of the band. The name and set cases came with QA-069n, the length case is older.
- **Fix:** Checked before the change. **Test:** QA-077 a workout of the band that gets a name or another length is not sent to Health Connect as a second one (checks the calls, not Android).

### QA-078 · High · A second quick tap counts on the next page

- **Steps:** Screen 412 x 892. a) Tap Start twice within 80 ms. b) Tap Continue twice on the last set of a course workout. c) The same in your own workout. **Expected:** One action. **Seen:** a) A set of 12 push-ups nobody did was logged. b) "Too hard" was answered and the course counted it so. c) The summary was closed at once.
- **Cause:** The new page took taps from its first moment, with a button at the same place.
- **Fix:** The workout page ignores Continue for 350 ms, the page at the end takes no taps for 500 ms. **Test:** Two tests named QA-078, in guide_screen_test and course_screen_test.

### QA-079 · Low · A workout past midnight is on the wrong day in the history of an exercise and has no length in a StrongLifts import

- **Steps:** a) Evening workout that ends after midnight, and another one the next evening; open the exercise history. b) StrongLifts file with 11:30 PM to 12:20 AM. **Expected:** a) Its own day, one point per day in the curve. b) 50 min. **Seen:** a) The day of the end, so two days became one point. b) 0 min.
- **Cause:** The end was used as the day; clock times were subtracted without the day change.
- **Fix:** History, records and curves of an exercise use the workout's own day; the import counts across midnight. **Test:** Two tests named QA-079, in records_test and import_test.

### QA-079b · High · A workout started from a shortcut while "How was it?" is open makes the course forget the one before

- **Steps:** Finish a course workout, leave the question open, start another workout from the app shortcut, tile or sticker, finish it. **Expected:** The course counts the first one: 1. **Seen:** 0.
- **Cause:** The new workout replaced the finished one before the course had counted it.
- **Fix:** A finished workout is closed and counted before another one starts or is opened again. **Test:** QA-079b a workout started from a shortcut while "How was it?" is open does not lose the course workout (starts it by the state call, not by a real shortcut).

### QA-079c · Low · Two quick taps on an exercise start a workout; "Make one" can make two

- **Steps:** a) Tap twice quickly on a row at the height of the Play button, or on "Add exercise". b) "Make one" twice in one frame. **Expected:** a) The exercise opens. b) One workout. **Seen:** a) A workout was started. b) Two empty workouts.
- **Cause:** The page of the exercise took a tap at once; making and opening were two steps without a check.
- **Fix:** The buttons of the exercise page wait 350 ms; "Make one" does nothing when the editor is already open. **Test:** QA-079c two quick taps on an exercise or on "Make one" do it once (the test fails at part a without the fix; part b was seen as 2 workouts in a probe).

## Round 1: Food and recovery

### QA-080 · High · The shake builder and the shake recipes lag when they open (reported by the owner)

- **Steps:** Food page, open the shake builder, tap Recipes. Same with 60 recipes. Probes: build/layout/paint time per frame in a widget test, and drawing time of one bottle with `flutter test --enable-impeller` (the phone's drawing engine on a software Vulkan driver). **Expected:** Both open smoothly, also with 60 recipes, and look the same. **Seen:** One drawing of the big shaker took 1050 to 1390 ms with the phone's engine (measured again by the second agent), about 12 ms with the normal test engine, so no test saw it. With 60 recipes the first two frames took 117 and 205 ms (debug).
- **Cause:** _VesselPainter._wrapped drew 24 strips twice, each with an ImageShader and a colour filter. Impeller renders the whole texture through the filter for every strip: 48 extra passes per bottle and drawing. All recipe rows were also built at once, redrawn for each frame of the switch, and drawn live before they were frozen.
- **Fix:** Strips are drawn plain into one layer that is coloured once. Recipes are a lazy list with values worked out once. Small bottles are one picture from the start. The big shaker stands still while the sheet slides in. After: 44 ms per drawing in the second agent's run (30 ms in the first), first two frames with 60 recipes 56 and 45 ms. With today's 16 recipes the first two frames are about as before, the gain is in the drawing. **Test:** test/food_look_test.dart, group 'QA-080 ...' (its test 'a bottle that does not move is one picture from the start' also passes without the fix).

### QA-081 · Low · A bottle that gets another drink kept the old colour

- **Steps:** Take a saved shake off the list, the next row moves up. **Expected:** The bottle shows the colour of its own drink. **Seen:** The frozen picture of the old drink stayed.
- **Cause:** PhotoVessel only redrew its still picture when the level changed, and the rows had no keys.
- **Fix:** A new colour drops the still picture; rows are keyed by food. **Test:** test/food_look_test.dart 'QA-081 ...'.

### QA-082 · Low · The row of ingredients ran over the right edge of the sheet

- **Steps:** Shake builder with 4 ingredients at 412 wide. **Expected:** The row ends at the edge of the sheet. **Seen:** The last chip was drawn on the dark area beside the sheet.
- **Cause:** Rows inside food sheets are not clipped while the sheet itself does not scroll.
- **Fix:** All food sheets built with _sheetFrame are clipped at their sides. **Test:** test/food_look_test.dart 'QA-082 ...'.

### QA-083 · Medium · Two quick taps logged a shake or a planned meal twice

- **Steps:** Tap the shake card twice (0 and 60 ms apart); tap Log on a planned meal twice in one frame. **Expected:** One entry each. **Seen:** Two entries. (Corrected: the plus of a dish in the ideas sheet was never logged twice, that sheet closes with the first tap. In the vitamins sheet it was, see QA-098.).
- **Cause:** These buttons log at once and stay on the screen.
- **Fix:** A second tap within 600 ms on the shake card is ignored; a planned meal is only logged while that meal is empty. Plus water still counts every tap on purpose. **Test:** test/food_look_test.dart 'QA-083 ...'.

### QA-084 · Medium · The batch sheet crashed with less than 5 g left

- **Steps:** Batch with 3 g or 0.7 g left, amount in g, tap plus or minus. **Expected:** The amount stays inside what is left, 0 g remain after logging. **Seen:** Error, clamp(5, 3) is not allowed.
- **Cause:** The lower limit was fixed at 5 g.
- **Fix:** The lower limit is never above what is left. **Test:** test/food_look_test.dart 'QA-084 ...'.

### QA-085 · High · Small typed amounts were raised

- **Steps:** Type 3 g broccoli, 5 ml milk, 0,25 servings of an own food with 1000 kcal. **Expected:** 3 g, 5 ml, 250 kcal. **Seen:** 5 g for the broccoli; by the code 10 ml and 500 kcal.
- **Cause:** _AmountDial._type raised every value to one step of the ruler.
- **Fix:** Typed values are taken as they are (at least 0.1 g or 0.01 servings). The display was completed in QA-091. **Test:** test/food_look_test.dart 'QA-085 ...'.

### QA-086 · Medium · Two foods from an AI answer were merged in the shaker with wrong values

- **Steps:** Pour 200 g oat drink (45 kcal per 100 g) and 30 g hemp hearts (550), both without an entry in the food list. **Expected:** Two ingredients, 230 g, 255 kcal. **Seen:** Only the second one was left, with the weight of both.
- **Cause:** The shaker compared only the food id, which is empty for such foods.
- **Fix:** Without an id the name, weight and energy are compared; taking out uses the ingredient itself. **Test:** test/nutrition_test.dart 'QA-086 ...'.

### QA-087 · Medium · Renaming a food, an entry or a batch changed its numbers

- **Steps:** Own food with kcal 123.45, protein 6.66, iron 0.26: change only the name. In lb: rename a batch of 1000 g with 700 g left. **Expected:** All numbers and the mark for estimated values stay. **Seen:** 123, 6.7, 0.3, mark lost; batch 1000.74 g with 700.74 g left.
- **Cause:** The fields show one decimal and were read back from the shown text.
- **Fix:** A field that was not touched gives back its exact value (class _Kept). **Test:** test/food_look_test.dart, three tests 'QA-087 ...'.

### QA-088 · Low · The steps of a dish did not go where the dish went

- **Steps:** Log a dish at lunch, move the meal to dinner. Clear the meal and log an apple. Log the dish twice and undo the second, also after the first was moved to another day. **Expected:** Steps at dinner; none with the apple; steps stay for the first dish, on its day. **Seen:** Steps stayed at lunch, showed with the apple, and were gone after the undo.
- **Cause:** Steps were tied to day, meal and name only. The first fix then looked only at the entries of the same day when undoing.
- **Fix:** A guide remembers the ids of its entries (new optional saved key 'e'); undo looks at all entries. **Test:** test/nutrition_test.dart, group 'QA-088 ...' (5 tests).

### QA-089 · Low · The shake card went empty when its food was deleted, until the next start

- **Steps:** Two shake foods, delete the picked one. **Expected:** The other one takes over at once. **Seen:** No shake until a restart.
- **Cause:** deleteFood cleared the choice, loading picked the next.
- **Fix:** deleteFood picks the next one too. **Test:** test/nutrition_test.dart 'QA-089 the shake of the card ...'.

### QA-089b · Medium · Back after typing a new name for a meal plan or a dish threw it away

- **Steps:** Open a plan or an own dish, change only the name, press Back. **Expected:** The question about unsaved changes. **Seen:** Closed, the name was lost.
- **Cause:** The name did not mark the page as changed in time.
- **Fix:** It does now. **Test:** test/food_look_test.dart, two tests 'QA-089b ...'.

### QA-089c · Low · A batch portion for the day a week ahead showed no day

- **Steps:** Pick the day 7 days ahead, open a batch. **Expected:** That day is shown and picked. **Seen:** The strip ended one day earlier.
- **Cause:** 7 days instead of kNutritionDaysAhead + 1.
- **Fix:** The strip has all days that can be picked. **Test:** test/food_look_test.dart 'QA-089c ...'.

### QA-089d · Low · Plus and minus for the servings of a dish made odd steps

- **Steps:** Minus twice, plus twice. Type 15, then plus. **Expected:** 0.5, 0.25, 0.5, 1 and 15.5. **Seen:** 0.5, 0.25, 0.75, 1.25; by the code 15 fell to 10.
- **Cause:** Fixed step of 0.5 from 0.25 and an upper limit of 10, while 20 can be typed.
- **Fix:** Goes to the next half, up to 20. **Test:** test/food_look_test.dart 'QA-089d ...'.

### QA-089e · Low · A fast that began yesterday starts an hour off on the day the clocks change · not proven

- **Steps:** Read in the code only: after a clock change pick a start time later than now. **Expected:** Yesterday at the picked time. **Seen:** 24 hours are taken off, one hour wrong on that day.
- **Cause:** subtract(Duration(days: 1)) in _pickFastStart.
- **Fix:** The calendar day before is used. **Test:** none, the test clock cannot be put on that day.

### QA-089f · Low · A new fast could start before the last one ended, hours counted twice

- **Steps:** Fast from 20 h to 4 h ago, start a new one 'from your last meal' 6 h ago. **Expected:** It starts at the end of the last one, and the sheet shows that end time beforehand. **Seen:** Two fasts lay on top of each other. After the first fix the sheet still announced an end 2 h too early.
- **Cause:** startFast did not look at saved fasts; the preview used the time of the meal.
- **Fix:** The start is moved to the end of the last fast, and the preview uses the same rule (fastStartFrom). One existing test used overlapping fasts and now uses real times. **Test:** test/nutrition_test.dart 'QA-089f ...', test/food_look_test.dart 'QA-089f the end shown ...'.

### QA-089g · High · 'Next' in a sauna or contrast session counted the skipped minutes as done

- **Steps:** Sauna 2 x 15 min with 5 min rest: 5 min heat, Next, 1 min rest, Next, 2 min heat, Finish. **Expected:** 7 min heat, 1 min rest. **Seen:** 17 min heat.
- **Cause:** Skipping moves the clock on, and the clock was taken as time done.
- **Fix:** The session remembers what was skipped per phase (new optional saved key 'x'); a round skipped at once is no round. The notification uses the same numbers. **Test:** test/recovery_test.dart, two tests 'QA-089g ...'.

### QA-089h · Low · With an own start of the day a session after midnight was in the wrong bar of the week

- **Steps:** Day starts at 4 AM, sauna at 1 AM. **Expected:** In the bar of the day before. **Seen:** In the next bar, or in none at the end of the week.
- **Cause:** The calendar date was used instead of the day of the app.
- **Fix:** The day of the app is used. **Test:** test/recovery_test.dart 'QA-089h ...'.

### QA-089i · Low · With an own start of the day the protein of a day was judged at midnight

- **Steps:** Day starts at 4 AM, 60 g eaten, 50 g more at 1:30 AM, 96 g needed. **Expected:** Chest rests 48 h. **Seen:** 60 h already at 1 AM.
- **Cause:** _restDays used the calendar date.
- **Fix:** A day is over when the day of the app is over. **Test:** test/muscle_rest_test.dart 'QA-089i ...'.

### QA-089j · Low · With an own start of the day 'ready on' named a day too early

- **Steps:** Day starts at 6 AM, a muscle is ready tomorrow at 5:30. **Expected:** Tomorrow morning. **Seen:** This morning.
- **Cause:** The own day and the rule for the late night were both applied.
- **Fix:** The calendar date of the moment is used. **Test:** test/muscle_rest_test.dart 'QA-089j ...'.

### QA-089k · High · Meals by AI: 3.125 g of protein was read as 3125 g

- **Steps:** Answer with "protein": "3.125 g", "carbs": "1,125", "iron": "1.125 mg"; amount "2 x 150 g". **Expected:** 3.125, 1.125, 1.125; 300 g. **Seen:** 3125, 1125, 1125; 150 g.
- **Cause:** Three decimals in quotes were always taken for thousands (what was left of QA-008).
- **Fix:** No thousands for protein, carbs, fat, their parts and iron; kcal and mg still know them. 'n x amount' is multiplied. Vitamins followed in QA-096. **Test:** test/meal_ai_test.dart 'QA-089k ...'.

### QA-089l · Medium · A running fast changed its length after a flight and a restart

- **Steps:** Two test runs with different time zones: start a fast 6 h ago in Toronto, load it in London and Vancouver. **Expected:** 6 h. **Seen:** 11 h in London, 4 h in Vancouver.
- **Cause:** The start was saved as a clock time without a zone.
- **Fix:** The exact moment is saved next to it (new optional key 'us' in fast); old data still opens. **Test:** test/nutrition_test.dart 'QA-089l ...'.

### QA-089m · Low · Tapping an ingredient that is in no list did nothing in a dish or a plan

- **Steps:** Dish with a food from an AI answer or a quick entry, tap it. **Expected:** Its amount can be changed. **Seen:** Nothing happened.
- **Cause:** The page looked the food up in the list and gave up.
- **Fix:** The values of the ingredient itself are used. **Test:** test/food_look_test.dart 'QA-089m ...'.

### QA-089n · Low · Undo after archiving a food did not bring its star back

- **Steps:** Star a food, archive it, undo. **Expected:** Star and place in the list as before. **Seen:** Star gone.
- **Cause:** Archiving removed the favourite.
- **Fix:** The favourite stays and is only hidden while archived. **Test:** test/nutrition_test.dart 'QA-089n ...'.

### QA-089o · Low · A meal plan lost its steps when it was shared or when one of its meals was removed

- **Steps:** Plan with steps: remove one of its meals in the settings; share it and import it. **Expected:** Steps stay. **Seen:** Steps stayed with the removed meal, the shared file had none.
- **Cause:** Only the foods were moved and exported.
- **Fix:** Steps move along and are part of the shared file (new optional key 'st'). **Test:** test/nutrition_test.dart 'QA-089o ...'.

### QA-089p · Low · Blending the same shake again erased its water and serving name

- **Steps:** Blend, set 200 ml water and '1 bottle' in the food, blend the same mix again. **Expected:** Both stay. **Seen:** Both empty.
- **Cause:** The food was saved anew without them.
- **Fix:** They are kept. **Test:** test/kitchen_test.dart 'QA-089p ...'.

### QA-089q · Low · 1,234.5 in a number field counted as nothing

- **Steps:** Quick add, kcal 1,234.5. **Expected:** 1234.5 kcal. **Seen:** Nothing was logged.
- **Cause:** Every comma became a point, two points are no number.
- **Fix:** With both signs the last one is the decimal sign. A second place with the same mistake (the water suggestion of an own drink) uses the same reading now; that second place has no test of its own. **Test:** test/food_look_test.dart 'QA-089q ...'.

### QA-089r · Medium · Every opening of the shake page left picture handles in memory

- **Steps:** Open the builder and the recipes and close them, 24 times, count live ui.Image handles. **Expected:** The number stays the same. **Seen:** 368 after 4 openings, 1948 after 24.
- **Cause:** PhotoVessel never released the image info it got from the loader.
- **Fix:** It is released on replacement and on closing: 52 after 4 and after 24 openings. **Test:** test/food_look_test.dart 'QA-089r ...'.

### QA-089s · Low · Cut texts on a phone 384 wide

- **Steps:** Batch sheet and, with all cards on, the food page at 384 x 832, normal and large text. **Expected:** Whole texts. **Seen:** '% of what is le', 'Vitamins and min...'; the plus after a vitamin share stood alone on the next line.
- **Cause:** Fixed padding and no scaling.
- **Fix:** Less padding, the title of a card scales down, the plus is tied to its number with an invisible sign (that part has no test in the repo; the second agent compared pixels, the sign is not drawn). **Test:** test/food_look_test.dart 'QA-089s ...'.

### QA-089t · Medium · Breathing counted the time the app was away

- **Steps:** 2 min paced: 40 s, app 20 min in the background, back. Retention: a few seconds of held breath, 9 min away, Finish. **Expected:** Goes on at 40 s and saves 120 s; best hold a few seconds. **Seen:** Ended at once when the app came back; best hold 544 s.
- **Cause:** The ticker jumps by the time away.
- **Fix:** The time in the background is left out. **Test:** test/recovery_test.dart, two tests 'QA-089t ...'.

### QA-089u · Low · A food moved to another day and back changed its place in the meal

- **Steps:** Three foods logged within one second, move the last one to yesterday and undo. **Expected:** A, B, C. **Seen:** C, A, B.
- **Cause:** The time lost its fractions of a second.
- **Fix:** They are kept. **Test:** test/nutrition_test.dart 'QA-089u ...'.

### QA-090 · Medium · A serving that is no whole number of grams was logged with the wrong calories

- **Steps:** Own food: 1 cookie = 12.5 g, 60 kcal. Open it and log it without a change. Also: open a cookie inside an own dish and save without a change. **Expected:** 60 kcal in both cases. **Seen:** By the code 13 g, 62.4 kcal in both. In the test the sheet did not show 12.5 before the fix.
- **Cause:** _LogFoodSheet rounded the starting amount to whole grams.
- **Fix:** The exact serving and the exact amount of an ingredient are used, and the big number shows 12.5. **Test:** test/food_look_test.dart 'QA-090 ...'.

### QA-091 · Low · The big number showed another amount than the one typed

- **Steps:** Type 2,5 g broccoli. Open the entry, type 0.7. **Expected:** 2.5 and 0.7 on the sheet. **Seen:** Another number on the sheet (by the code 3 and 1), while 2.5 g and 0.7 g were saved.
- **Cause:** Whole grams were shown even when the amount has a decimal (left over from QA-085).
- **Fix:** An amount with one decimal is shown with it; spoon amounts like 4.93 still show rounded. **Test:** test/food_look_test.dart 'QA-091 ...'.

### QA-092 · Low · Raw and back to cooked changed the amount

- **Steps:** Rice opens with 150 g cooked. Tap Raw, tap Cooked. Type 62 g and do it again. **Expected:** 150 g, 62 g. **Seen:** Not the same amount any more (rounded to 5 g in each direction).
- **Cause:** Both ways are rounded to 5 g.
- **Fix:** Going back without another change gives the amount from before. **Test:** test/food_look_test.dart 'QA-092 ...'.

### QA-093 · Medium · Duplicate and Archive threw away unsaved changes of a meal plan

- **Steps:** Open a plan, change its name (or its foods), then the three dots, Duplicate or Archive. **Expected:** The same question about unsaved changes as with Back. **Seen:** The page closed, the changes were lost without a word.
- **Cause:** Both closed the page directly.
- **Fix:** Both ask first when something is unsaved. Cancel leaves the page open with the changes and does nothing. **Test:** test/food_look_test.dart, two tests 'QA-093 ...'.

### QA-094 · Low · A shake recipe picked far down the list opened the builder below the shaker

- **Steps:** 8 saved shakes, open the recipes, scroll to the last one, tap it. **Expected:** The shaker with the recipe in it. **Seen:** The page stayed scrolled down, the shaker was about 500 px above the visible part. Without saved shakes it did not happen.
- **Cause:** Builder and recipes share one scroll position. It was like that before this run too, by the code.
- **Fix:** Picking a recipe goes back to the top. **Test:** test/food_look_test.dart 'QA-094 ...'.

### QA-095 · Medium · Two quick taps on Next or Finish in a recovery timer counted twice

- **Steps:** Sauna timer: tap Next twice (0 and 60 ms apart). Tap Finish twice in one frame. Breathing: Finish twice in one frame. **Expected:** One phase further; the result page; one entry. **Seen:** Two phases further (a rest and the start of the next round were gone); the sheet closed without the result; two breathing entries.
- **Cause:** The buttons had no guard, and finishing twice took the second, empty result as a reason to close.
- **Fix:** Next ignores a second tap within 600 ms, Finish and 'breathe again' only work once. **Test:** test/recovery_test.dart, group 'QA-095 ...' (3 tests).

### QA-096 · Medium · Meals by AI: 2.400 of vitamin B12 was read as 2400

- **Steps:** Answer with "vitaminB12_ug": "2.400", "zinc_mg": "1.125 mg", "thiamin_mg": "1,125". **Expected:** 2.4, 1.125, 1.125. Calcium "1,250 mg" stays 1250. **Seen:** 2400 for B12; zinc and thiamin read by the same rule.
- **Cause:** The rule of QA-089k was not used for vitamins and minerals.
- **Fix:** Only vitamin A, folate, calcium, magnesium and phosphorus know thousands (sodium and potassium as before). **Test:** test/meal_ai_test.dart 'QA-096 ...'.

### QA-097 · Low · A running sauna or cold timer lost its time after a change of the time zone and a restart

- **Steps:** Sauna running for 480 s, saved data read back in a zone 5 h ahead or 3 h behind (simulated by moving the saved clock time). Same while paused. **Expected:** 480 s. **Seen:** 0 s for 5 h ahead (the first case, the others did not run before the fix).
- **Cause:** The start and the pause were saved as clock times without a zone, like the fast in QA-089l.
- **Fix:** The exact moments are saved next to them (new optional keys 'su' and 'pu'); old data still opens. **Test:** test/recovery_test.dart 'QA-097 ...'.

### QA-098 · Medium · Two quick taps on the dish that helps with a vitamin logged two dishes

- **Steps:** Food page, Vitamins, tap the plus of the suggested dish twice (0, 60 or 200 ms apart). **Expected:** One dish. **Seen:** Two. In one frame the same dish twice; at 60 ms still wrong with the first agent's guard, because the row already shows the next dish.
- **Cause:** This sheet stays open after logging, and the first agent's guard compared the dish.
- **Fix:** One guard of 600 ms for the plus of all dishes. **Test:** test/food_look_test.dart 'QA-098 ...'.

## Round 1: Storage and sync

### QA-100 · Critical · Photos and alarm sounds were deleted before the change was saved

- **Steps:** Replace or delete a photo (own exercise, progress, moment, note, food) or the own alarm sound. Android closes the app within the 400 ms before saving, or the save is refused. Reopen. Same with 'Delete everything' on a full phone. Also: two foods share one picture, delete one. **Expected:** The saved data still names the old file, so the file is there. **Seen:** The file was gone for good. The second food lost its picture too.
- **Cause:** MediaStore.delete, MediaStore.clearAll and AlarmStore.clear ran at the moment of the change, before Store.save succeeded.
- **Fix:** Store.release: a file goes only after a successful save whose text no longer names it. **Test:** test/backup_write_test.dart QA-100, test/storage_flow_test.dart QA-100.

### QA-101 · High · Backup stopped with an error or lost a photo

- **Steps:** Export a backup while a photo is added or removed. Or: two progress photos of the same day and side, export, restore. **Expected:** A backup of the moment it began, with every photo. **Seen:** 'Concurrent modification' and no backup. One of the two progress photos was missing.
- **Cause:** buildBackupZip walked live lists between file reads. The path timeline/day/pose was not unique.
- **Fix:** Snapshot at the start, deletions wait while a backup reads, unique paths. **Test:** test/backup_write_test.dart QA-101 (2 tests).

### QA-102 · Low · 'Delete everything' kept the own alarm sound, the chosen notification sounds and an empty photo background

- **Steps:** Set an own alarm, a phone sound and a photo background. Delete everything. **Expected:** Gone, background back to dots. **Seen:** Alarm file and names stayed, background stayed on 'photo' without a photo.
- **Cause:** Missing in resetAllData.
- **Fix:** Cleared there. **Test:** test/settings_test.dart QA-102.

### QA-103 · High · Restoring a backup stopped or mixed the Xiaomi sync

- **Steps:** Signed in with Xiaomi, restore a backup of another account, one with the 'sign in again' mark, or one from before the sign-in. **Expected:** The sign-in of this phone goes on, no mixing. **Seen:** Sync stopped with 'sign in again', data of two accounts mixed; with an older backup steps and health were switched off although signed in.
- **Cause:** loadXiaomi took owner and 'again' from the backup while the keys on the phone belonged to someone else.
- **Fix:** The keys on the phone decide. After a backup from before the sign-in the band is switched on again. **Test:** test/storage_flow_test.dart QA-103 (2 tests).

### QA-104 · Medium · Health data came back after 'Delete everything'

- **Steps:** While Health Connect is being read, delete everything (or switch the value off). **Expected:** Stays empty. **Seen:** Days, last reading and steps were written and saved again.
- **Cause:** No check after the awaits in _syncHealth, _syncSteps and syncHealthExtras.
- **Fix:** Each answer checks whether its value is still wanted. **Test:** test/storage_flow_test.dart QA-104 (3 cases; the case 'metricsGranted' also passes without the fix).

### QA-105 · High · 30 days of health history vanished after a restore on a new phone

- **Steps:** Restore a backup with 60 days on a phone whose Health Connect has only today. Refresh. **Expected:** 61 days. **Seen:** 31 days, sleep 60 to 32 nights.
- **Cause:** A full read dropped every day of its window that Health Connect did not know.
- **Fix:** Only days since the first one Health Connect knows are replaced. Old days are pruned against the newest stored day. **Test:** test/storage_flow_test.dart QA-105, test/health_test.dart QA-105.

### QA-106 · Medium · A workout deleted while Health Connect refused stayed there for good

- **Steps:** Share workouts, delete one while Health Connect refuses, restart, refresh. Or delete or undo during a slow write. **Expected:** Health Connect equals the history. **Seen:** The workout stayed. A late write brought a deleted one back.
- **Cause:** The result of deleteWorkout was ignored.
- **Fix:** Ids are kept in the device note gm_goneWorkouts and tried again. Late writes are taken back. **Test:** test/storage_flow_test.dart QA-106 (2 tests).

### QA-107 · High · 'Delete everything' was undone by an older copy in the backup folder

- **Steps:** Backup folder with a file of an earlier installation or device. Delete everything, start again. **Expected:** Empty. **Seen:** All workouts were back.
- **Cause:** forgetHistory cleared the list of files already read, the next start joined them again.
- **Fix:** The time of deletion is kept, files from before it are not joined. Later files of other devices still arrive. **Test:** test/storage_flow_test.dart QA-107.

### QA-108 · Low · The weekly backup stopped after the clock had been ahead

- **Steps:** Last backup dated in the future, clock right again. **Expected:** Backup is due. **Seen:** Never due until that date.
- **Cause:** Negative time difference. In Kotlin, prune sorted by name, so a future-dated file made the new backup the 'oldest' (by reading).
- **Fix:** A future date counts as due. Files dated after the newest one are pruned first (Kotlin, that half has no test). **Test:** test/storage_flow_test.dart QA-108 (Dart part only).

### QA-109 · Low · Changes to an open workout were lost when another device's data arrived

- **Steps:** Open a past workout, a folder merge replaces the list, rename it. **Expected:** Saved. **Seen:** The page held an old object, the change was dropped.
- **Cause:** viewedSession and _filed pointed at replaced objects.
- **Fix:** Pointed at the same workout again after applyBackup. **Test:** test/storage_flow_test.dart QA-109.

### QA-109b · Low · A restore kept this phone's height unit and showed today as the first day of use

- **Steps:** Height unit inches, restore a backup with the automatic unit and without 'since'. **Expected:** Automatic unit, first day from the first workout. **Seen:** Inches stayed, first day was today until the next start.
- **Cause:** A missing key was read as 'keep'; the first day was only worked out at the start.
- **Fix:** Both handled in applyBackup. **Test:** test/storage_flow_test.dart QA-109b.

### QA-109c · High · A full phone left half photos, which a later merge took for real ones

- **Steps:** Space runs out while a picture is written during a merge. Try again with free space. **Expected:** Nothing left behind, the retry brings the whole photo. **Seen:** The half file stayed under its real name, the retry skipped the copy. Every failed restore left one more file.
- **Cause:** Files were written straight under their final name and not removed after an error.
- **Fix:** Written as .part and renamed. Files that no saved data names are cleared when older than a day, 20 s after a start (made safe in QA-112). **Test:** test/storage_flow_test.dart QA-109c (3 tests).

### QA-109d · High · Sharing to the app or the NFC sticker opened a second copy of it, and put a second home page on top · checked on the Android 16 test phone

- **Steps:** App open in the background, share a plan text from another app or scan the sticker. Return to the first copy. **Expected:** The one open app gets it. **Seen:** From Android's rules for singleTop, not seen on a phone: a second MainActivity with its own memory, the copy that saves last erases what the other added. On the host the first agent saw 2 AppShells from pushRouteInformation.
- **Cause:** SEND, VIEW, NFC and the health usage page went straight to a singleTop activity. Flutter's deep link handling is on by default.
- **Fix:** IncomingActivity without a screen forwards with NEW_TASK, CLEAR_TOP and SINGLE_TOP; shouldHandleDeeplinking = false; tiles and the workout notification use CLEAR_TOP too. Same commit: motion sensor and heart strap are let go when the app closes, a failed Health Connect page counts as failed. **Test:** test/android_setup_test.dart QA-109d only checks manifest and source text. Second agent: read all of it again, found no fault, and confirmed in flutter.jar that shouldHandleDeeplinking exists with that signature.

### QA-109e · Medium · Reports put a workout after midnight on the wrong day; joining exercises dropped the band numbers

- **Steps:** Start of the day 4 AM, workouts at 00:20 and 02:00, weight and body fat at 01:00, report for the evening before. / Join an own exercise that has heart rate and oxygen with another one. **Expected:** 2 workouts, 90 min, weight and body value in that report, same date in all CSV files. Band numbers kept. **Seen:** 1 workout, 60 min. Blood pressure and other body values stayed on the next day even after the first fix. Heart rate, peak and oxygen gone after joining.
- **Cause:** rangeReport and _measuresIn used the clock's day. mergeExerciseInto built a new entry without those fields.
- **Fix:** Own day everywhere, also in the CSV date column and for body values (added by the second agent). All fields carried over. **Test:** test/report_test.dart and test/custom_exercises_test.dart QA-109e.

### QA-109f · Medium · 'Couldn't read that backup' when steps arrived during a restore

- **Steps:** Restore a ZIP with photos while a step count comes in. **Expected:** Restored. **Seen:** Refused, everything put back.
- **Cause:** The whole state was compared before and after unpacking.
- **Fix:** The snapshot for going back is taken right before applying, no comparison. **Test:** test/storage_flow_test.dart QA-109f.

### QA-109g · High · The alert at the end of a fast never rang when the app was closed for more than an hour

- **Steps:** Signed in with Xiaomi, start a fast, let Android close the app, wait for the hourly sync. **Expected:** The job touches no notification. **Seen:** It cancelled the planned alert and could not plan a new one.
- **Cause:** loadNutrition calls _syncFast, also in the background run.
- **Fix:** BandJob.run switches ProgressReminder off in its isolate. **Test:** test/storage_flow_test.dart QA-109g.

### QA-109h · Low · A fast stopped right after starting left its notification and alert

- **Steps:** Start and stop within some milliseconds. Same for the photo reminder. **Expected:** No notification. **Seen:** Ids 1002, 1004 and 1005 stayed.
- **Cause:** Later steps of planning ran after the cancellation.
- **Fix:** Turn counters. **Test:** test/storage_flow_test.dart QA-109h.

### QA-109i · Low · Two quick taps on 'Sync now' said that the backup failed

- **Steps:** Two AutoBackup.run calls at once. **Expected:** One file, both succeed. **Seen:** The second returned false, shown as 'Couldn't save the last backup'.
- **Cause:** run() returned false while running.
- **Fix:** Both share the same run, unless something changed in between (QA-111). **Test:** test/storage_flow_test.dart QA-109i.

### QA-109j · Low · Every exported backup stayed in the app's cache

- **Steps:** Export a backup, look into the cache. **Expected:** The app's own copy is gone after sharing. **Seen:** One unencrypted ZIP per day stayed until Android cleared the cache.
- **Cause:** shareFiles never deleted its copy.
- **Fix:** Deleted after the hand-over, Android only. According to the first agent's reading of share_plus, that plugin makes its own copy for the receiving app. The second agent believes that one copy stays until the next share, but did not check it. **Test:** test/storage_flow_test.dart QA-109j.

### QA-109k · Medium · Workouts missing in Health Connect after a kill, or sent after being deleted

- **Steps:** Close the app while a workout is being sent. Or it is refused while the data is read again. Or turn sharing on and delete a workout while older ones are being sent. **Expected:** Health Connect equals the history. **Seen:** Never retried, or the deleted one was sent.
- **Cause:** Pending was noted only after the answer and compared objects instead of ids. The backfill used an old list.
- **Fix:** Noted before sending, compared by id, backfill checks that the workout exists. **Test:** test/storage_flow_test.dart QA-109k: the 3 named cases fail without the fix; the 4 random runs passed without it in my run, so they are extra cover, not proof.

### QA-109l · Low · A deleted band workout came back through the other source

- **Steps:** Import from Health Connect, delete it, the Xiaomi copy starts 130 s later. **Expected:** Stays deleted. **Seen:** Imported again.
- **Cause:** Only one minute of difference was allowed.
- **Fix:** Under 3 minutes counts as the same one, the shortest workout taken over. **Test:** test/storage_flow_test.dart QA-109l.

### QA-110 · Medium · 'Delete everything' left a full copy of the old data on the phone, and its photos

- **Steps:** Saved data that could not be opened completely once (the app keeps a copy aside). Later: Delete everything. **Expected:** Nothing left. **Seen:** The copy gymmane_v1_aside stayed for good. Since QA-100 it also kept every photo it names (1 of 1 file left).
- **Cause:** Nothing ever removed the copy, and Store.unnamed protects what it names.
- **Fix:** After the empty state is saved, the copy goes and the photos with it. If the save is refused, both stay. **Test:** test/storage_flow_test.dart QA-110.

### QA-111 · Medium · A change made while a backup was being written was missing from the backup, and the folder sync thought it was sent

- **Steps:** A slow backup is running (seen with a held write), add a workout, a second backup or the folder sync starts. **Expected:** The newest file holds 2 workouts. **Seen:** It held 1, and the sync mark said all is sent. The wrong mark came in with QA-109i. In the mode 'after a workout' the older code also skipped the second backup (by reading).
- **Cause:** The second call shared the running one, which held older data.
- **Fix:** It runs once more when something changed since. Backups within some seconds get rising times, because Android renames a second file of the same name (by reading), and other devices cannot read such a name. **Test:** test/storage_flow_test.dart QA-111.

### QA-112 · Medium · A gym pass taken back right after the start could lose its picture

- **Steps:** Pass with a photo older than a day. Start the app, delete the pass, the clearing of stray files runs (20 s after the start), tap Undo. **Expected:** Pass with its picture. **Seen:** Pass without a picture. Introduced by QA-109c, never released.
- **Cause:** dropStray looked only at the data of that moment.
- **Fix:** It also spares everything the data named at the start. **Test:** test/storage_flow_test.dart QA-112.

### QA-113 · High · Restoring a backup while the band was syncing left weeks of steps and heart rate out for good

- **Steps:** Signed in with Xiaomi, 28 days with steps. Open the app (a sync starts), restore a backup from 25 days ago during it, sync again. **Expected:** 28 of 28 days of steps, 6 of 6 days of heart rate. **Seen:** 5 of 28 and 1 of 6, depending on the moment of the restore. Later syncs never fetched the gap.
- **Cause:** The running sync had asked only for the days since its own last one. Its answer landed in the restored, older data and marked it as up to date.
- **Fix:** loadXiaomi stops a running sync, and a new one starts from what the loaded data holds. **Test:** test/storage_flow_test.dart QA-113 (restore at 15 different moments).

### QA-114 · Medium · Steps of the weeks in which the app stayed closed were never read

- **Steps:** Health Connect without the Xiaomi sign-in, one day already came from a band, app closed for 20 days, open it. **Expected:** All 20 days have steps. **Seen:** Only the last 7 days were read. The other health values are read for 30 days.
- **Cause:** _syncSteps read only the week as soon as one band day was known.
- **Fix:** It goes back to the last known day, 7 to 30 days, then 7 again. **Test:** test/storage_flow_test.dart QA-114.

### QA-115 · Medium · A restored backup was mixed again with a copy of an earlier installation

- **Steps:** Mode daily, folder with a file of an earlier installation (2 workouts) that was read long ago. Delete one, export, restore that backup, start the app again. **Expected:** 1 workout, as in the backup. **Seen:** The deleted one was back.
- **Cause:** forgetHistory cleared the list of files already read after every restore, in every mode.
- **Fix:** Only the sync mode and 'Delete everything' start that list over. Newer files of other devices still join. **Test:** test/storage_flow_test.dart QA-115.

### QA-116 · Low · The band was not read by itself after the clock of the phone had been ahead

- **Steps:** Last sync dated 40 days ahead, clock right again, an unforced sync. **Expected:** New steps arrive. **Seen:** Nothing was asked. Starting the app or pulling down still helped.
- **Cause:** Negative time differences counted as 'just now', in XiaomiSync.pull also with saved times.
- **Fix:** The distance counts, not the sign. Same change in refreshXiaomi, refreshXiaomiSoon, wakeBand, _freshen and _within; only the pull has its own test. **Test:** test/storage_flow_test.dart QA-116.

## Round 1: Everyday use on the phone

### QA-120 · High · The profile picture breaks loose and jumps over the cards when the page is pulled down

- **Steps:** Open the profile, drag down slowly (4 px per frame) at 384x832. Also wobble, hold still, use a second finger, swipe sideways, or let Android cancel the touch. **Expected:** The picture stays by its camera button. Pulling far and letting go opens the month. **Seen:** The picture went from (192,187) to (105,388), (194,435) and (280,364), over the cards. 1 px of finger wobble moved it about 3 px. Matches the owner's screenshot.
- **Cause:** While pulling, profile_screen.dart hid the real picture and drew a second one on a curve. Every finger was counted, and a cancelled touch counted as a release. 1.1.0 (45a7356) has the same code, so 1.1.1 did not bring it in.
- **Fix:** The picture is part of its card. One finger, a start distance, vertical only, reversible, and a cancel springs back. The flying picture and its rings on the profile page are gone. **Test:** test/profile_test.dart, group QA-120. Checked again in this pass: 2 of 3 fail on the old code; the third (opening the month) passes on both. I also looked at rendered frames of the pull and the spring back.

### QA-121 · Medium · The lower half of Copy request turns grey

- **Steps:** Food > Meals with AI at 384x832 with bottom inset 0. **Expected:** A main button that is fully visible keeps its colour. **Seen:** The lower half was grey, as in the owner's screenshot.
- **Cause:** The sheet was not at its end: about 36 px (the link that shows the request text) were hidden below, so the 36 px ScrollFade lay over the button.
- **Fix:** PrimaryButton and the main BigChoice register with ScrollFade, and the fade ends where a fully visible one begins, at the bottom and the top. Elsewhere the fade stays. **Test:** test/sheet_keyboard_test.dart, group QA-121. The 384x832 and the scrolling test fail on the old code; the two other sizes pass on both, because the button was never grey there. The top half was not separately seen failing.

### QA-122 · Medium · Back closed two sheets, and the whole app could go blank

- **Steps:** Profile > picture > Choose photo, then Back. **Expected:** One Back closes one sheet, and the app's page always stays. **Seen:** Both sheets closed. If the lower one was already closing, the first page was popped and the screen stayed white (reached from code, not by a normal tap sequence).
- **Cause:** The picture sheet popped after every return from the source sheet, and nothing protected the first route.
- **Fix:** It closes only after a picture was picked. The first route can't be popped. **Test:** test/shell_transition_test.dart QA-122, fails on the old code.

### QA-123 · High · Rapid double taps hit whatever comes next

- **Steps:** Tap twice 40 to 160 ms apart, or twice in one frame, on a card, Save, a door to another page, Done, Back, Undo or a photo. **Expected:** One action. **Seen:** A card opened and closed its sheet, Save also pressed the page below, a door opened a sheet on the next page, Done opened another tab, Back went two pages back, a photo opened twice, Undo restored a pass twice.
- **Cause:** Sheets, dialogs, pages and the bottom bar took taps while moving, and toasts ran their action on every tap.
- **Fix:** _StillRoute and StillPageRoute in glass.dart, a guard for the first 266 ms of a page change and for the bar when it comes back, a guard before the next frame after a route change, and one tap per toast. **Test:** test/gestures_test.dart, group QA-123: all 7 fail on the old code (checked again).

### QA-123b · Low · Two small changes made with QA-123 that have no test of their own · not proven

- **Steps:** Double tap the X of a progress photo. Leave the gym pass page while a picture is being cropped. **Expected:** Only the photo closes. No unused picture stays behind. **Seen:** The X double tap also left the timeline (seen by the first agent's crawler). The leftover picture was only read in the code.
- **Cause:** note_kit.dart used a plain PageRouteBuilder. addGymPass dropped the file name when its page was gone.
- **Fix:** StillPageRoute in note_kit.dart. The unused picture is deleted. **Test:** none.

### QA-124 · Medium · A double tap in the introduction skips a question

- **Steps:** Tap the arrow twice 100 ms apart. Or Next and Back within 60 ms. Or change the kind of a share picture every 90 ms. **Expected:** One step per tap, no error. **Seen:** Items and 'By sets or by time?' were left out silently. Duplicate GlobalKey errors in the other two cases.
- **Cause:** The leaving page still took taps, and the same GlobalKey was built twice inside AnimatedSwitcher.
- **Fix:** Pages take no tap while turning, and every visit gets its own key. **Test:** test/onboarding_test.dart and test/smoke_test.dart QA-124, both fail on the old code.

### QA-125 · Medium · Export runs twice, and fails without a word

- **Steps:** Settings > Data & backup: tap Export backup or CSV twice, or export when the file can't be written. **Expected:** One file shared, and a message on failure. **Seen:** Two files were made and shared. A failure showed nothing. Failure messages carried a green check mark.
- **Cause:** No guard and no error handling in the two export functions.
- **Fix:** One shared _export with a guard and the existing text 'Couldn't save. Is your phone's storage full?'. Failures show a warning icon (the icon is not tested). **Test:** test/less_clutter_test.dart QA-125, fails on the old code.

### QA-126 · Low · Tapping Dark switched AMOLED black off, and pressing Set changed the weight

- **Steps:** With AMOLED on, tap Dark on Settings. With 75.3 kg, open the weight and press Set. **Expected:** AMOLED stays, 75.3 kg stays. **Seen:** The theme became plain dark. The weight became 75.5 kg.
- **Cause:** The switch always set 'dark'. editBodyWeight rounded to half a unit when it opened.
- **Fix:** AMOLED is kept, and the weight opens with one decimal. **Test:** test/less_clutter_test.dart, two QA-126 tests, both fail on the old code.

### QA-127 · Low · The day and time of an entry run out of their row

- **Steps:** WhenRow with 'Yesterday' and large text on a narrow screen. **Expected:** It fits. **Seen:** RenderFlex overflow, which also made recovery_test #607 fail shortly after midnight.
- **Cause:** The right part of the row had no width limit.
- **Fix:** It is limited and scales down. **Test:** test/less_clutter_test.dart QA-127, fails on the old code.

### QA-128 · Low · Things lying over each other or in the wrong place

- **Steps:** Settings > Reminders > Training reminder > Fixed time. Open height, weight or rest with the ruler. Look at See all on the profile. **Expected:** The pencil stands beside the title, one sheet, See all at the right side. **Seen:** The pencil covered the first letters, a lighter default sheet looked out behind the ruler sheet, and See all stood next to the title.
- **Cause:** The title is no longer centred, showAppSheet without a colour used the Material default, and Spacer shared the free space with a flex 20 title.
- **Fix:** Laid out as a row, transparent by default (only the ruler sheet of 133 uses gave no colour, so nothing else changed), Expanded instead of Spacer. Not tested: red confirm buttons for the two big deletes, and 'Sex' instead of 'SEX'. **Test:** test/less_clutter_test.dart QA-128 (2) and test/profile_test.dart QA-128, all fail on the old code.

### QA-129 · Low · A long name runs out of the share picture and the barcode gym pass

- **Steps:** A name or username of about 40 letters or more, on the share picture or a Code 128 pass. **Expected:** It is shortened. **Seen:** Overflow of 212 to 2,108 px.
- **Cause:** The username and member name had no width limit.
- **Fix:** Both are limited and end with dots. The first version had changed every line end in gym_pass_card.dart; put back in b918aa2. **Test:** test/smoke_test.dart QA-129, fails on the old code.

### QA-130 · Medium · Typing a dumbbell you already have removes it

- **Steps:** Places > a place with dumbbells > Dumbbells, 20 kg is on > the plus chip (Other) > type 20. **Expected:** The list stays [20]. **Seen:** The list became empty.
- **Cause:** places_screen.dart used toggleDumbbell, which adds and takes away.
- **Fix:** Other only adds a size that is not there yet. **Test:** test/places_test.dart QA-130 (20, then 21,5 gives [20, 21.5]), fails on the old code.

### QA-131 · Low · A sheet that may not close yet stays lower and its handle is dead

- **Steps:** Recovery > start a timer > pull the sheet down on its content or tap its handle, then finish the timer and pull or tap again. **Expected:** It springs back, and closes later. **Seen:** In a generic sheet that refuses to close, the content stayed lower after the pull and later pulls did nothing. In the running recovery sheet I only confirmed that the handle tap is refused.
- **Cause:** _PullToClose set _closing before maybePop and never reset it when the sheet refused.
- **Fix:** After a refusal it springs back and listens again. **Test:** test/gestures_test.dart QA-131, fails on the old code.

### QA-132 · Low · The double tap protection was gone with Android's animations off

- **Steps:** Android setting 'Remove animations' on, tap a door, Done or a gym pass twice 80 ms apart. **Expected:** One action. **Seen:** 3 of the 7 QA-123 tests failed: the second tap landed on the next page. The app's own 'Reduce motion' is not affected (all 7 pass), so the first agent's suspicion was only right for the Android setting.
- **Cause:** Animations then last about 20 ms, and the pause ended with them.
- **Fix:** _TapPause in gymmane_app.dart pauses taps for 266 ms after a page or sheet change, only when Android's animations are off. **Test:** test/gestures_test.dart, group QA-132 (the 7 QA-123 tests again); 3 fail without the fix, 4 pass on both.

### QA-133 · Low · The search in Settings lists names that are not on the Home page and misses rows that are

- **Steps:** Settings > search 'Ready', 'Week checks', 'Activity', 'Order of sections'. **Expected:** Every row is found under its own name (FEATURE_REFERENCE: a new row must be in both). **Seen:** Four old names were listed ('Recommended on home' and so on), and the rows really on the page were missing. Those rows and 'Import from another app' did not light up either.
- **Cause:** _categories had its own list instead of the panel's.
- **Fix:** The names come from the panel (homeCardRows), and the row lights up. Four texts in app_en.arb are now unused (focusCard, homeRecommended, homeRoutines, homeWeekStats); I left them. **Test:** test/less_clutter_test.dart QA-133, fails on the old code. The lighting up is not tested.

### QA-134 · Medium · A photo that can't be saved disappears without a word

- **Steps:** Take a photo on Photos, the profile or the timeline while the copy fails (tested with a missing source file, which takes the same path as a full phone). **Expected:** The app says so. **Seen:** Nothing was shown and nothing was saved.
- **Cause:** addMoment and attachShot return false, and nobody looked at it. The same for the picture of a gym pass.
- **Fix:** showSaveTrouble in dialogs.dart with the existing text. Also covers several photos at once. 'Use picture' does nothing once its page is gone. **Test:** test/moments_test.dart QA-134 (bad and good photo on the three pages), fails on the old code. Gym pass and several photos at once are not tested.

### QA-135 · Low · The search for items lies behind the keyboard when the phone is sideways

- **Steps:** Settings > Your training > Items, phone sideways, tap the search field. **Expected:** The field stays visible, and the big button goes away while typing. **Seen:** At 832x384 the field was at y 206-222 with the keyboard from 192, overflow 82 px. The big button also stayed in portrait.
- **Cause:** The page asked MediaQuery for the keyboard, but the app's Scaffold takes that number away, so 'typing' was always false inside the app.
- **Fix:** KeyboardSpace in keyboard_guard.dart passes the number on from the top of the app. The heading is hidden when there is very little room. **Test:** test/onboarding_test.dart QA-135 (sideways and upright), fails on the old code.

## Round 1: Memory and lifecycle

### QA-140 · Medium · The Bluetooth heart rate sensor was started several times per workout, could stay on after the workout, and a late beat stayed on screen

- **Steps:** Heart strap paired. (a) Start a workout: five changes arrive while the first start is on its way. (b) End or discard while the sensor is still connecting. (c) A beat arrives after the end. **Expected:** (a) one native start; (b) a stop follows; (c) no heart rate shown. **Seen:** (a) five starts, each drops and reconnects Bluetooth; (b) the sensor stayed connected; (c) the number stayed.
- **Cause:** HeartRate.sync only knew 'running' after the answer to 'start', and beats were accepted at any time.
- **Fix:** One start at a time, the wish is checked again after the answer, a workout that began meanwhile is started afterwards, beats count only while running or starting. Second agent: one missing test added (workout that starts before the first start was sent). 1,500 made-up orders of events: never left on, never missing, never started while on; the old code started it while on 163 times. **Test:** test/lifecycle_test.dart, group 'the heart rate sensor', five tests QA-140.

### QA-141 · Low · A live notification that could not be closed was never closed again

- **Steps:** end (works), update, end (Android throws), end. **Expected:** the last end reaches Android. **Seen:** it was skipped.
- **Cause:** LiveChannel kept 'cleared' from the first successful end.
- **Fix:** update() resets it. **Test:** test/lifecycle_test.dart QA-141.

### QA-142 · Low · Two first beeps at the same time made four audio players, two never released

- **Steps:** Beeper.tick and Beeper.go in the same moment before any beep was played. **Expected:** 2 players. **Seen:** 4 players.
- **Cause:** _ready() checked _player before an await.
- **Fix:** the opening is remembered as one future. **Test:** test/lifecycle_test.dart QA-142.

### QA-143 · High · Back while a cut photo or sticker is being made closed the page underneath too: black screen

- **Steps:** Gym pass > use a picture > Use, then Back so that the picture is ready while the page fades out. Same with Done in the sticker cutter. **Expected:** only the cutter closes. **Seen:** the page below was popped as well.
- **Cause:** after the await only 'mounted' was checked, which stays true during the fade.
- **Fix:** also check that the route is still the current one. Second agent: that first fix left the Use and Done buttons locked for good when another page had opened above during the cut; now the button is released. **Test:** test/leftovers_test.dart, three tests QA-143 (the locked button is tested on the photo page only).

### QA-144 · Medium · Every turn of a photo kept another full picture in memory, and a photo that opened too late was never released

- **Steps:** Crop page, tap Rotate 12 times. Or leave the page while the photo is still loading. **Expected:** 1 picture alive, 0 after closing. **Seen:** 13 pictures alive; 1 left when the page had gone.
- **Cause:** all turned pictures were collected until dispose, the early return did not dispose.
- **Fix:** the picture before is released after each turn, the late one at once. **Test:** test/leftovers_test.dart, two tests QA-144.

### QA-145 · Low · The sticker maker read every photo twice, first in full size, and never closed the readers

- **Steps:** prepareCutout with a photo of 1800 x 1200. **Expected:** one picture of 900 x 600. **Seen:** 1800 x 1200 and 900 x 600 made, two codecs not disposed.
- **Cause:** the full picture was decoded only to learn its size.
- **Fix:** ImageDescriptor gives the size, one codec at the needed size, everything disposed. Checked again: same pixels as the old code on 8 files (turned photos 1/3/5/6/8, gif, grey, 1x1); a 5000x2 picture is refused by both. **Test:** test/leftovers_test.dart QA-145.

### QA-145b · Low · A line drawn in the sticker cutter vanished halfway

- **Steps:** Tap an area, then draw while the tap is still being worked out. **Expected:** the line stays visible until the finger is lifted. **Seen:** the line disappeared.
- **Cause:** the preview cleared all lines when the new mask was ready.
- **Fix:** the line under the finger is kept. **Test:** test/leftovers_test.dart QA-145b.

### QA-146 · Low · One overlay entry was left behind after every finished workout

- **Steps:** finish 10 workouts. **Expected:** 0 entries left. **Seen:** 10 OverlayEntry not disposed.
- **Cause:** celebrate() removed the entry without disposing it.
- **Fix:** remove and dispose. **Test:** test/leftovers_test.dart QA-146.

### QA-147 · Low · The snow woke the app every second all year, on every page and in the background

- **Steps:** Home in June, or the app in the background. **Expected:** no timer. **Seen:** a 1 s timer ran as long as the app lived.
- **Cause:** the watchdog of SnowLayer was started in initState.
- **Fix:** it runs only while snow falls and the app is in front. **Test:** test/snow_freeze_test.dart QA-147.

### QA-148 · Low · A moving drawing under another page kept asking for the fastest screen

- **Steps:** live drawing, open a full page over it. **Expected:** 'smooth' off while covered, on again afterwards. **Seen:** stayed on.
- **Cause:** a muted ticker still counts as active.
- **Fix:** ExerciseArt follows TickerMode. **Test:** test/lifecycle_test.dart QA-148.

### QA-148b · Medium · The stopwatch of an exercise did not follow real time while the phone sleeps

- **Steps:** start the stopwatch, 90 s pass while the app gets no time (simulated by moving the clock). **Expected:** 01:30. **Seen:** 00:00 in the test with the old code; not seen on a phone.
- **Cause:** Dart's Stopwatch uses a clock that, as far as known, Android does not advance in deep sleep.
- **Fix:** it compares real times (guideNow) like the workout clock, and redraws once a second instead of five times. **Test:** test/lifecycle_test.dart QA-148b.

### QA-150 · Low · A line drawn after Done went into the saved outline of a sticker but not into the sticker

- **Steps:** Own food photo > cutter > Done, draw a line at once, before the sheet closes. Open the cutter again later. **Expected:** the saved outline equals the saved picture. **Seen:** the outline had the line (first difference at pixel 35,210), the picture had not.
- **Cause:** cutout_editor.dart copied the outline after the picture was made.
- **Fix:** the outline is copied before, both use the same copy. **Test:** test/leftovers_test.dart QA-150.

### QA-152 · Low · The voice announced an exercise of a workout that was just thrown away

- **Steps:** First sentence after the app starts, workout discarded before Android's speech engine is ready. **Expected:** silence. **Seen:** 'stop', then the sentence was spoken.
- **Cause:** VoiceBridge.kt kept the waiting sentence; 'stop' only stopped what was already speaking.
- **Fix:** every sentence has a number, only the latest one is spoken, 'stop' raises the number. Kotlin change: compiled with the Kotlin compiler of the local Gradle against small stand-ins for Android and run, before and after. Not compiled in the real app. **Test:** 

### QA-153 · Low · With reduced motion (also in Saver mode) the drawings in the preview, the recap and the circuit kept moving

- **Steps:** Reduce motion on, open the preview of an exercise. **Expected:** still pose, no ticker, normal screen speed (DESIGN_SYSTEM: respect calm motion); the guide, the exercise page and the card for today already do it. **Seen:** 1 ticker, fastest screen requested.
- **Cause:** ExerciseArt never looked at the setting.
- **Fix:** ExerciseArt follows MediaQuery.disableAnimations, which already contains the app's own setting. **Test:** test/lifecycle_test.dart QA-153.

### QA-155 · Low · The video of an own exercise went on playing under another page

- **Steps:** Live video of an own exercise, open a full page over it; also when the video is ready only after that. **Expected:** 0 playing while covered, playing again afterwards. **Seen:** 1 playing.
- **Cause:** only the drawings followed TickerMode.
- **Fix:** the video pauses while covered and goes on if it was playing before. **Test:** test/leftovers_test.dart, inside the QA-044 test, reason 'QA-155'.

### QA-156 · Low · Beeps and message sounds stayed silent after the app's cache was cleared while the app was open

- **Steps:** Play a beep, delete the files of the cache folder, play tick, go and chime. **Expected:** the files are there when they are played. **Seen:** both beeps pointed to missing files.
- **Cause:** the sound files in the cache folder were written once per start of the app.
- **Fix:** missing files are written again before playing, once even when two sounds come together. **Test:** test/lifecycle_test.dart, inside the QA-142 test, reason 'QA-156'.

### QA-157 · Low · The gym pass lost its full brightness when a second one above it closed

- **Steps:** Open a pass, open it once more (tap the pass tile while it is shown), close the upper one. **Expected:** brightness stays until the last pass closes. **Seen:** calls on, on, off: the visible pass got dark.
- **Cause:** ScreenAwake.bright did not count its users.
- **Fix:** counted, like the fast screen. **Test:** test/lifecycle_test.dart QA-157.

## Round 2: Workouts and coaching

### QA-160 · Medium · A workout of today that was continued jumps back to its old end after Keep training

- **Steps:** Workout of today that ended 1 min ago, continue it from the history, add a set, Finish, Keep training, Finish (also with a restart in between). **Expected:** The end stays at the first Finish of the continued workout. **Seen:** The end was the old one again (60 s earlier in the test, 40 min in the reviewer's case).
- **Cause:** finishSession worked the end out again from loggedAt, which still held the date of the history entry. After Keep training no set counts as new any more.
- **Fix:** When nothing new was done, the date of the entry that was reopened is used. **Test:** continue_session_test: QA-160 ...

### QA-160b · Low · Opening a workout of today only to correct it makes it longer

- **Steps:** Continue a workout of today, change one weight, wait, Finish. **Expected:** Same length as before. **Seen:** The time on the page was added (2 s became 3 s in the test).
- **Cause:** The length came from the running clock.
- **Fix:** Without a new set the old length is kept. **Test:** continue_session_test: QA-160b.

### QA-160c · Low · A workout that Health Connect refused is never sent if it was continued and that was thrown away

- **Steps:** Refuse the write, continue the workout from the history, refresh, throw away (or finish without a set), refresh. **Expected:** The workout is in Health Connect. **Seen:** 0 of 1 there.
- **Cause:** While it was open the retry note was dropped, and putting it back did not send it again.
- **Fix:** Putting it back also calls healthSave. **Test:** continue_session_test: QA-160c.

### QA-160d · Low · A workout of today opened only to change it loses heart rate, calories and oxygen of the band

- **Steps:** Workout of today with band numbers, continue, change a weight, Finish. **Expected:** 120/150 bpm, 80 kcal, 97 % stay. **Seen:** All empty until the band is read again.
- **Cause:** _keepExtras kept the band part only for workouts written by hand.
- **Fix:** It is also kept when nothing new was done. **Test:** continue_session_test: QA-160d.

### QA-161 · Medium · A move with reps done in a circuit becomes a 0 kg record or a first record

- **Steps:** Assisted pull-up 30 then 25 kg help, then a circuit with it. Bench press in a circuit, then the first real sets. Open report, recap, trend. **Expected:** 25 kg everywhere, no record for the first bench press, change of the lift counted from real sets. **Seen:** Report 0 kg, recap best 0 kg, trend 30, 25, 0; the first bench press was listed as a record.
- **Cause:** Timed sets of a circuit were read as sets with 0 kg.
- **Fix:** New check onlyTimed(). Such entries are skipped for best, record, change and the line of helping machines. Sets and visits still count. The desktop history row no longer says 0 kg (that row has no test). **Test:** circuit_test: QA-161.

### QA-161b · Low · The report dates a record of a late workout one day too late

- **Steps:** 70 kg in a workout that ends 1 August 00:20, report for July. **Expected:** Record on 31 July. **Seen:** 1 August.
- **Cause:** perLift used the end of the workout.
- **Fix:** Uses the day the workout belongs to. **Test:** report_test: QA-161b.

### QA-161c · Low · Recap, month in the history and Strava list cut seconds off where the workout rounds

- **Steps:** One workout of 1590 s in the month. **Expected:** 27 min everywhere. **Seen:** 26 min in the recap total, average, bars, history month and Strava list.
- **Cause:** Whole-number division in several places.
- **Fix:** Rounded everywhere, sums are rounded once at the end. **Test:** logged_edit_test: QA-161c (numbers of the recap, history page, Strava sheet; the big number on the recap page itself is not looked at).

### QA-162 · Low · A refused restore leaves "How was it?" open for a workout that is not there

- **Steps:** Backup made at the question, answer, delete the workout, restore with the old state put back. **Expected:** No open page, count 1. **Seen:** The page stayed; an answer counted a workout that does not exist.
- **Cause:** loadCourse opens the waiting question but nothing closed it again.
- **Fix:** loadCourse closes it when its workout is not in the history. **Test:** course_test: QA-162.

### QA-163 · Low · Skipping ahead quickly on purpose loses taps, Forward right after Back does nothing

- **Steps:** Workout by time, skip 6 times 250 ms apart. Back, then Forward 100 ms later. **Expected:** Every tap counts, a double tap (80 ms) counts once. **Seen:** Only some of the taps moved on, Forward after Back was swallowed.
- **Cause:** Every change blocked the keys for 350 ms (from QA-069e/078).
- **Fix:** Skip waits 200 ms, Back blocks nothing. Continue and Yes keep their 350 ms. **Test:** guide_screen_test: QA-163.

### QA-164 · Medium · Workout editor: a double tap on the bin removes two exercises, on copy makes two copies, and the buttons cover the list while typing

- **Steps:** Tap the bin or copy twice, 0, 70, 80 or 300 ms apart. Tap the name with the keyboard open. **Expected:** One exercise, one copy, buttons slide away. **Seen:** Two exercises gone at 70 and 150 ms, a copy of the copy, buttons in the middle of the page.
- **Cause:** The next row or page is under the finger at once. viewInsets is always 0 there.
- **Fix:** 400 ms pause for bin and copy (swiping unchanged), KeyboardSpace.of(context) for the keyboard. **Test:** routine_edit_jump_set_test: QA-164.

### QA-164b · Medium · A double tap on an x takes away two sets or two steps

- **Steps:** Two taps 70 ms apart on the x in the set plan, in a progression, in the circuit editor, and in a saved workout. **Expected:** One is gone. **Seen:** Two were gone. In a saved workout nothing brings them back.
- **Cause:** The rows move under the finger at once.
- **Fix:** New small helper tap_once.dart (400 ms pause) used in these four places. **Test:** routine_edit_jump_set_test: QA-164b, logged_edit_test: QA-164c (set plan and saved workout seen failing; progression and circuit are in the same test after the first failure).

### QA-165 · Low · Un-ticking and ticking a place loses its dumbbells, plates, bar and id

- **Steps:** Home with dumbbells 10 and 20, plates 5 x 2, bar 15, then toggle the place twice. **Expected:** The same place. **Seen:** A new empty one.
- **Cause:** _savePlaces deleted the place, only the item list was remembered.
- **Fix:** The removed place is kept until it is ticked again. **Test:** free_week_test: QA-165.

### QA-166 · Low · Pause does not stop the sentence that is being spoken

- **Steps:** Voice on, start a workout, Pause. **Expected:** The voice stops. **Seen:** It spoke on.
- **Cause:** Pause stopped clock, alarm and timers only.
- **Fix:** VoiceCoach.stop() on pause. voice_coach.dart now asks host.dart for the platform so it can be tested. **Test:** guide_test: QA-166.

### QA-166b · Low · A very long first name pushes the button of the recap off the screen

- **Steps:** Name of 170 letters without a space, open the recap at 384x832, 412x892, 360x640. **Expected:** Button visible. **Seen:** Button at 1089 px of 832.
- **Cause:** No limit for the name.
- **Fix:** Two lines, then dots. **Test:** recap_fit_test: QA-166b.

### QA-167 · Low · "Make one" and Back leaves an empty workout in the list

- **Steps:** My workouts, Make one, Back. **Expected:** Nothing left behind. **Seen:** A nameless empty workout.
- **Cause:** It was saved when the page opened.
- **Fix:** On leaving it is removed if it has no name, exercise, group, colour or day. **Test:** routines_test: QA-167.

### QA-168 · Low · On an easy day Home ignores an own workout; with two workouts the map opens the first one

- **Steps:** Night of 3 hours, own workout, look at Home. Then a second workout. **Expected:** Done for today, the last workout opens. **Seen:** "Easy day" stayed, the first one opened.
- **Cause:** Only the rest day knew about own workouts. The list of the day is newest first, the code took the last entry.
- **Fix:** Easy days behave like rest days, the newest workout is taken. **Test:** course_test: a night of three hours ... (QA-168).

### QA-169 · Medium · "Save changes" with a new order makes a superset that nobody made

- **Steps:** Routine with bench and squat as superset plus a third move. In the workout move squat to the end, save the changes. **Expected:** No superset. **Seen:** Bench and the third move were a superset.
- **Cause:** The link belongs to the first exercise and pointed at whatever came next.
- **Fix:** For pairs that are new, the link of the workout is used. The rest of a chain stays when a middle move is removed. **Test:** supersets_test: QA-169.

### QA-169b · Low · A workout written down for today can begin later than now

- **Steps:** Log a workout for today, pick 23:55 as start. **Expected:** It ends now at the latest. **Seen:** It ended in the future and its muscles counted as rested until then.
- **Cause:** The picked time was taken as it was.
- **Fix:** A start after now puts the end at now. **Test:** continue_session_test: QA-169b.

### QA-169c · Low · With calm motion the weight in a workout throws an internal error (random run 501)

- **Steps:** Calm motion on, workout with weight, tap the weight. **Expected:** Opens without an error. **Seen:** RenderAnimatedSize was mutated in its own performLayout (seen in debug mode only).
- **Cause:** AnimatedSize with a duration of 0.
- **Fix:** 1 ms in the two places (the other is the swap list of the course, not tested on its own). **Test:** guide_screen_test: QA-169c.

### QA-169d · Low · A circuit counts the time while Android let the app sleep

- **Steps:** Circuit of 60 s, the app sleeps for 10 minutes in the first step (clock moved in the test). **Expected:** About 65 s. **Seen:** About 10 minutes more.
- **Cause:** Only pauses were taken off the length.
- **Fix:** More than 10 s over the end of a step counts as time away. The clock of the player is now guideNow so that it can be tested. **Test:** circuit_test: QA-169d.

### QA-169e · Medium · Own calories of a run without a distance are counted on top of an estimate; outdoor run and walk are worked out differently from the treadmill

- **Steps:** 30 min run without km, type 300 kcal. 5 km walk outside in 60 min at 70 kg. **Expected:** 300 kcal; 175 kcal like on the treadmill. **Seen:** 440 kcal; 280 kcal.
- **Cause:** Without a distance the time of the run counted as lifting. Outdoor run and walk were missing in the list of moves.
- **Fix:** The time of the sets counts as covered by the own number, both ids are in the list. **Test:** timed_and_cardio_test: QA-169e (2 tests).

### QA-169f · Low · A deleted own exercise stays in progressions and backups of a routine

- **Steps:** Own exercise as middle step of a progression and as backup, delete it. **Expected:** Gone everywhere, the next step follows. **Seen:** Its id stayed in the routine. From the code: the page shows that id and no next step was offered.
- **Cause:** deleteCustomExercise only removed the slots.
- **Fix:** Also removed from progressions and backups. **Test:** custom_exercises_test: QA-169f.

### QA-169g · Low · A corrected name or muscle of an own exercise does not reach past workouts

- **Steps:** Own exercise under chest, two sets, change it to back with another name. **Expected:** History, records and muscle map follow. **Seen:** Old name and chest stayed.
- **Cause:** Name and muscle are copied into each workout.
- **Fix:** The copies are updated, sets and band numbers stay (same way as joining two exercises). **Test:** custom_exercises_test: QA-169g.

### QA-169h · Low · The effect of sleep compares a workout after midnight with the night after it

- **Steps:** Start of the day 4:00, workouts at 1:30, short and long nights. **Expected:** -10 %. **Seen:** +11 %.
- **Cause:** The calendar date was used, not the day of the workout.
- **Fix:** Uses dayKey. With the start of the day at 0:00 nothing changes. **Test:** readiness_test: QA-169h.

### QA-169i · Medium · A workout picked for a day that was moved does not show up

- **Steps:** Move today's workout to tomorrow, then pick another workout for today in the week list. **Expected:** The picked one stands there. **Seen:** The day kept saying "Rest day".
- **Cause:** A moved day is fixed for this week and won over every later choice.
- **Fix:** Picking for a weekday clears or adjusts the moved days from today on. **Test:** weekly_plan_test: QA-169i.

### QA-169j · Low · Another saved week shows workouts moved in the week before

- **Steps:** Save a week, move a workout, start an empty saved week or change to another one. **Expected:** The days of the chosen week. **Seen:** The moved days stayed.
- **Cause:** Same as QA-169i.
- **Fix:** Changing the saved week clears the moved days from today on. **Test:** weekly_plan_test: QA-169j.

### QA-169k · Low · Start and length on the page for a workout written down run off a narrow screen

- **Steps:** 320 wide, large text, log a past workout. **Expected:** Both fit. **Seen:** 23 px too wide.
- **Cause:** A row that could not wrap.
- **Fix:** Wrap. **Test:** logged_edit_test: QA-169k.

### QA-169l · Low · "How was it?" is cut off when the phone lies on its side

- **Steps:** First course workout (with achievements), 832x384 or 740x360. **Expected:** All three answers can be reached. **Seen:** 51 px too high at 832x384.
- **Cause:** A fixed column.
- **Fix:** The page scrolls when it is too low. Positions of the last answer and the question at 384x832 are the same as before. **Test:** course_screen_test: QA-169l.

### QA-169m · Low · The pace of the body weight runs off a narrow screen with large text

- **Steps:** 320 wide, text 1.5, body weight sheet with 21 weigh-ins. **Expected:** Fits. **Seen:** 38 px too wide.
- **Cause:** Could not shrink.
- **Fix:** FittedBox. **Test:** logged_edit_test: QA-169m.

### QA-169n · Low · Confirming the length of a workout without changing it changes it

- **Steps:** Workout of 1590 s with 210 kcal, tap the time on the day sheet, press Set. **Expected:** Nothing changes. **Seen:** 1620 s and no calories. 400 min would have become 300.
- **Cause:** The shown, rounded or cut value was saved.
- **Fix:** Saved only if it was changed, ruler up to 24 h. **Test:** logged_edit_test: QA-169n.

### QA-169o · Medium · Typed numbers above the end of the ruler are cut without a word

- **Steps:** Log page, type 120 reps. Length, type 330 minutes. Editor: 120 planned reps, hold the reps. **Expected:** 120, 330, the window for the upper number opens. **Seen:** 100, 240, nothing opens (the ruler's minimum was above its maximum).
- **Cause:** Rulers ended at 100 reps, 240 or 300 min, 100 km.
- **Fix:** 999 reps, 24 h, 500 km in the log page and the editor. **Test:** logged_edit_test: QA-169o (reps and the upper number seen failing; minutes tested only with the fix; distance has no test).

### Tests · Low · Three test files fail on certain days

- **Steps:** three_pages_test on 1 February, home_test at 00:05, health_graph_test in the week of a US clock change. **Expected:** Pass or skip. **Seen:** Failed.
- **Cause:** Test data, not the app.
- **Fix:** Exact text and real fonts, fixed hour for today, health_graph_test is skipped as a whole in the seven days after a clock change. **Test:** Run with shifted clocks: 1 Jan 12:00 and 00:05, 1 Feb 12:00 and 00:05, 14 to 21 March 2027 and 1 Nov 2026 New York.

## Round 2: Food and recovery

### QA-170 · Medium · Meals by AI: '1/2 x 400 g' became 800 g, '1/2 kg' became 2 kg

- **Steps:** Paste an AI answer with an item whose amount is '1/2 x 400 g', '1 1/2 x 200 g', '1/2 kg', '3/4 lb', '½ x 400 g' or '1½ cups'. **Expected:** 200 g, 300 g, 500 g, 340 g, 200 g, 360 ml. **Seen:** 800 g, 400 g, 2000 g, 1814 g, 400 g, 1 g.
- **Cause:** _amountOf took only the last number before the x or before the unit, and signs such as ½ were unknown. The unit form (1/2 kg) was already wrong in the released version.
- **Fix:** Fractions, also as one sign, are turned into decimals before the amount or the count is read. '*' counts as x. **Test:** test/meal_ai_test.dart 'QA-170 a half or one and a half in front of the weight counts as that' (fails without the fix).

### QA-171 · Low · The steps of a dish showed twice after two meals with it were put together

- **Steps:** Log a dish with steps for breakfast and lunch, then move lunch to breakfast. **Expected:** The steps once. **Seen:** The steps twice, also after a restart.
- **Cause:** Steps follow their food since QA-088 and guidesFor did not join equal ones.
- **Fix:** guidesFor keeps the first of equal name AND equal steps. The suggested check by name alone was not used: two meals of one plan have the same name but different steps, and one would vanish (second test). **Test:** test/nutrition_test.dart, two tests 'QA-171 ...'.

### QA-173 · Medium · A saved shake was overwritten when another mix got the same name

- **Steps:** Blend milk + banana ('Banana shake'), then add oats and blend again. **Expected:** Both shakes are kept. **Seen:** One shake, the first one is gone without a word.
- **Cause:** The name only holds the two strongest flavours and blendShake updated whatever shake had that name.
- **Fix:** A mix with other grams, calories or protein is saved next to it as 'Banana shake 2'. The same mix again still updates the same shake (QA-089p stays). You will see the number at the end of the name. **Test:** test/kitchen_test.dart 'QA-173 another mix with the same name is a second shake, the first stays'.

### QA-174 · Low · A shared meal plan was the old version; an archived plan with days stayed in the archive

- **Steps:** 1) Open a plan, change name and days, three dots, Share. 2) Open an archived plan, give it days, save. **Expected:** 1) What the page shows is shared. 2) The plan is in use again. **Seen:** 1) The version saved before. 2) On the week, but still archived.
- **Cause:** The share row read the saved plan; saveMealPlan did not look at the archive.
- **Fix:** Sharing uses the plan on the screen with its days. Giving days takes the plan out of the archive. **Test:** test/food_look_test.dart 'QA-174 sharing a plan ...', test/nutrition_test.dart 'QA-174 an archived plan ...'.

### QA-175 · Low · The link 'See the request' lay below the edge on Meals with AI at 384 x 832

- **Steps:** Food > add > Meals with AI at 384 x 832. **Expected:** Copy request and the link under it are in sight. **Seen:** The sheet ended 33 points above the end and nothing hinted at it.
- **Cause:** The sheet could only be 88 % high.
- **Fix:** This sheet may be 92 % high, like the sheet for adding food, and the link has 2 points less space above and below. Pictures looked at for 384 and 412 wide, bottom inset 0 and 24. **Test:** test/food_look_test.dart 'QA-175 ...'.

### QA-177 · Low · The breathing sheet rebuilt everything in every frame

- **Steps:** Start a breathing exercise and count rebuilt widgets for 120 frames. **Expected:** Only the circle and its numbers change. **Seen:** 5,160 rebuilds, whole sheet repainted; now 1,440 and only the circle.
- **Cause:** setState of the whole sheet on every tick.
- **Fix:** The moving part listens to its own counter inside a RepaintBoundary. Looks the same. **Test:** test/recovery_test.dart 'QA-177 only the circle is drawn again while you breathe'.

### QA-178 · Medium · Folder sync moved the food page to today, so the next food went to the wrong day; planned food and food after a restore were missing in Health Connect

- **Steps:** a) Look at yesterday, a sync brings news from the other phone, log a food. b) Log food for tomorrow, keep the app closed for two days or more, open it. c) Restore a zip backup on a new phone with sharing of food on. d) A sync arrives while a past fast is being edited, then Save. **Expected:** a) Food on yesterday. b) 500 kcal in Health Connect. c) Food of the last 30 days (4 of 5 test meals). d) The change is saved. **Seen:** a) Food on today. b) Nothing, ever. c) 2 of 4. d) 'Overlap', the change was dropped.
- **Cause:** loadNutrition always set today. Food older than yesterday counts as sent at start, although planned food had never been sent. The same guess was used after a restore. Fasts were compared by identity.
- **Fix:** The chosen day stays unless everything is deleted. Planned food is kept in the note of open work. After a zip restore nothing counts as sent. Fasts are compared by their values. **Test:** test/storage_flow_test.dart, three tests 'QA-178 ...'.

### QA-179 · Medium · Glasses of water on a past day shrank to one with every folder sync; steps of a dish were lost when both phones logged one

- **Steps:** Go to yesterday, add 250 ml three times, let the folder sync run. Or log a dish with steps on each phone for the same day. **Expected:** 750 ml; steps of both dishes. **Seen:** 250 ml (69 glasses became 25 in a filled app); one dish without its steps.
- **Cause:** Water for another day always got 12:00:00.000, and the merge takes equal records for one. Steps were told apart by their day only.
- **Fix:** Every glass gets its own moment, also glasses saved before. Steps carry an additional key 'k' (meal and name) in the saved data; no old key changed. **Test:** test/storage_flow_test.dart 'QA-179 ...'.

### QA-179b · Low · What was typed for the AI (allergies, tastes) was still there after 'Delete everything'

- **Steps:** Type 'no nuts' and pick Vegan on Meals with AI, close, Settings > Delete everything, open it again. **Expected:** Empty. **Seen:** 'no nuts' and Vegan until the app was closed.
- **Cause:** Kept in static variables of the sheet.
- **Fix:** Moved into the food state and cleared with everything else. Still not saved to disk, as before. **Test:** test/food_look_test.dart 'QA-179b ...'.

### QA-179c · Medium · 1,200 kcal typed in food was read as 1.2

- **Steps:** Quick add, calories '1,200', Add. **Expected:** 1200 kcal (the app writes thousands with a comma itself). **Seen:** 1.2 kcal.
- **Cause:** A single comma was always a decimal comma.
- **Fix:** Three digits after the comma make it a thousand; 12,5 and 0,125 stay decimals. **Test:** test/food_look_test.dart 'QA-089q QA-179c ...'.

### QA-179d · Low · 2.5 g was shown as 3 g in the meal, 0.5 g as 1 g

- **Steps:** Log 2.5 g of a food and look at the line in the meal. **Expected:** 2.5 g. **Seen:** 3 g (the saved amount was right).
- **Cause:** The line rounded to whole grams (rest of QA-085 and QA-091).
- **Fix:** Amounts under 10 g show one decimal if they have one. Everything else is unchanged; of all usual portions only ginger (2.2 g) looks different. **Test:** test/nutrition_test.dart 'QA-179d ...'.

### QA-179e · Medium · Removing a meal of the day by mistake could not be taken back

- **Steps:** Food > three dots > page settings, tap the bin next to Dinner (it is next to the pencil). **Expected:** A way back, like for every other removal in food. **Seen:** All food ever logged as dinner moved to the meal before, and the real Dinner could not be added again.
- **Cause:** removeMealSlot changes the whole log and the plans at once, without undo.
- **Fix:** The usual message 'Removed' with Undo (existing texts). Undo brings back the saved data exactly as before. **Test:** test/food_look_test.dart 'QA-179e ...' (compares the saved JSON).

### QA-179f · Low · Two quick taps on a food opened two sheets

- **Steps:** Pick an ingredient, tap it twice while its picture is still loading. **Expected:** One sheet. **Seen:** Two, one under the other.
- **Cause:** The sheet opens after the picture is loaded, and a second tap in that moment started the same again.
- **Fix:** Only one opening at a time. On a phone the moment is short, in the test it was made longer. **Test:** test/food_look_test.dart 'QA-179f ...'.

### QA-179g · Medium · Photo with AI: a glass of wine got 16 kcal, a beer 82, drinks were shown in grams; right answers for erythritol, cocoa and vermouth were thrown away

- **Steps:** Paste a photo answer with red wine, 150 ml, 85 kcal per 100, 2.6 g carbs, liquid true. Or an answer with 150 g erythritol at 30 kcal. **Expected:** 127 kcal, 150 ml; 30 kcal. **Seen:** 16 kcal, 150 g; 600 kcal.
- **Cause:** Calories that do not fit protein, carbs and fat were always replaced by the sum of the three, which removes alcohol although the request asks for it. The food list was compared only after that. The answer's 'liquid' was not read.
- **Fix:** The extra calories of a drink, or of a food named wine, beer, gin and so on, are kept within a sane limit. A food of the list is accepted when the calories as given fit. 'liquid' is read. Other wrong sums are still put right. **Test:** test/meal_ai_test.dart group 'QA-179g drinks on a photo' (all 561 foods of the list given back as an answer).

### QA-179h · Low · Phone sideways: the field you type in was squeezed out of the dish and plan editors, and the food search had no room for results

- **Steps:** 832 x 384 with the keyboard open and large phone text: new dish, new plan, add food, What do you have. **Expected:** You see what you type. **Seen:** Field gone (dish, plan), 4 to 31 points cut (add food, kitchen).
- **Cause:** Title and Save button took all of the room of about 115 points.
- **Fix:** While typing sideways, title and Save button (in the food sheet also the meals and Done) step aside. Upright nothing changes. **Test:** test/food_look_test.dart, three tests 'QA-179h ...'. The change to the Done button (3fd9957) and the kitchen sheet were only seen in random and probe runs, not in a kept test.

## Round 2: Storage, sync, health and Android

### QA-180 · High · Switching a health value off deleted its whole history for good

- **Steps:** Heart rate, stress and sleep with 100 saved days and 100 nights. Switch them off, close the app, open it, switch them on. **Expected:** Used nowhere while off. All 100 days and nights are back when it is on again. **Seen:** Days and nights were deleted, and a refresh reads back only about 30. Also found: with Xiaomi on, a switched-off sleep came back with the next sync and was used in Ready to train. The switch for stress, resting pulse, HRV and breathing vanished from the list together with its data, and for stress 'Allow all' did not bring it back.
- **Cause:** setHealthMetric removed the maps. xiaomiLanded filled the nights without asking whether sleep is on. healthKnown looked only at the shown days.
- **Fix:** Removed days and nights are put aside in memory and in the new optional key health.aside. They are joined again whenever a value is switched on (switch, Allow all, Xiaomi sign-in, load). Delete everything clears them; backup, restore and folder sync carry them. Days of a value that is off, for example from another phone, are also put aside when loading. **Test:** storage_flow_test.dart, group 'QA-180 a health value that is switched off' (4 tests; 3 were seen failing before the fix, the one for Delete everything also passed on the old code). Extra fuzz: 80 seeds x 40 steps, always 200 of 200 days back, never shown while off.

### QA-181 · Medium · A band workout that is changed twice got a copy in Health Connect

- **Steps:** Take over a 30 min run of the band with writing to Health Connect on. Tap plus twice, or rename twice, or change length then name, or change distance and add a set, or open it from the history and finish. **Expected:** 0 copies in Health Connect. **Seen:** 1 copy in each of these cases.
- **Cause:** isWatchImport knows a band workout only by its untouched shape.
- **Fix:** New helper _fromBand, used only when sending: one exercise, no routine, no set timed inside the workout, and a start known from the band lies within it. This also works when opening it again moves the start or when Health Connect sends milliseconds. isWatchImport is unchanged. Side effect: a run written down by hand that the band also recorded is no longer updated in Health Connect after a change. **Test:** storage_flow_test.dart 'QA-181 ...' (seen failing before).

### QA-182 · Low · A workout Health Connect refused was never sent if it was open from the history during a refresh

- **Steps:** Write refused, open the workout from the history, refresh, leave it with discard, refresh twice. **Expected:** 1 in Health Connect. **Seen:** 0 for good.
- **Cause:** The retry loop did not find the workout in the history and cleared its note.
- **Fix:** The open workout counts as part of the history for the notes (new getter openedAgain) and is skipped until it is back. **Test:** storage_flow_test.dart 'QA-182 ...', also over a restart (seen failing before).

### QA-183 · Low · A finished workout that is only opened again got 3 hours longer after 6 hours

- **Steps:** Without a guide, or written by hand: open a workout from the history, app closed for 7 h, finish. **Expected:** Old length (60 s in the test, 1800 s in the finding). **Seen:** 3 hours more (12600 s).
- **Cause:** _restoreLiveSession added 3 hours to every old workout without a guide.
- **Fix:** Added only when it is neither hand-written nor reopened. The age of a paused workout is now taken from its last ticked set. **Test:** continue_session_test.dart 'QA-183 ...' (4 cases, seen failing before).

### QA-184 · High · Tapping a notification while the camera or sign-in is on top could start the app a second time · checked on the Android 16 test phone

- **Steps:** Phone only, NOT RUN. Open the camera from the app during a rest, wait for 'rest over', tap it, then look at 'adb shell dumpsys activity activities'. **Expected:** One MainActivity. **Seen:** By the library's source and Android's rules a second one starts, and both write the same data.
- **Cause:** flutter_local_notifications 22 starts the launch page without CLEAR_TOP/SINGLE_TOP. In addition, an app first started from a notification, tile or shortcut keeps another start intent, so a later tap on the app icon with the camera on top would also add a second copy.
- **Fix:** IncomingActivity now answers as the launch page (MAIN + INFO), so these taps pass the same door as shares and stickers. It turns them into a plain start from the icon. Tiles, the live notification and the shortcut are marked the same way. The compatibility restart names MainActivity directly. After the fix, tapping a notification closes the open camera or sign-in. **Test:** android_setup_test.dart 'QA-184 ...' checks only the sources. IncomingActivity was compiled against stand-ins and run (3 intents right). The other Kotlin files give the same unresolved Android names before and after, nothing new.

### QA-185 · Low · After Delete everything the old file of another device was copied and read again at every look

- **Steps:** Folder sync, one older ZIP of another device in the folder, Delete everything, look 5 times. **Expected:** 0 reads. **Seen:** 5 full reads, in sync mode every 2 minutes.
- **Cause:** The age was checked after the copy.
- **Fix:** The check now stands before the copy. **Test:** storage_flow_test.dart 'QA-107 ...' extended with a read counter (seen failing before).

### QA-185b · Low · A phone whose clock was ahead was ignored by the others until that date

- **Steps:** File dated 40 days ahead is read, clock corrected, next file. Also: many backups within a few seconds. **Expected:** The next file is read, and each file is named newer than the one before. **Seen:** 0 merged. Names could become older than earlier ones.
- **Cause:** The last read time was compared without looking at the present. The name was pushed on only within 5 s.
- **Fix:** A remembered time in the future no longer blocks. Names always rise within 5 minutes. **Test:** storage_flow_test.dart 'QA-185b ...' (seen failing before).

### QA-185c · Low · A restore that began while the folder was being read was refused with "Couldn't read that backup"

- **Steps:** Start a merge, restore a backup in the same moment. **Expected:** The restore waits and works. **Seen:** Refused.
- **Cause:** One shared lock for both.
- **Fix:** A restore waits for a running merge. Two restores at once stay excluded (QA-050 kept). A merge during a restore is tried again at the next look. **Test:** storage_flow_test.dart 'QA-185c ...' (seen failing before).

### QA-185d · Low · A backup cut off by Android stayed in the folder and counted as one of the copies to keep

- **Steps:** App killed while the ZIP is copied, then the next backup. **Expected:** The broken file goes. **Seen:** It stays and pushes out a good one.
- **Cause:** Nobody knew that it was unfinished.
- **Fix:** The name is noted before writing (optional 'open' in the backup note) and deleted with the next good backup. Small change in BackupBridge.kt. **Test:** storage_flow_test.dart 'QA-185d ...' (seen failing before). The Kotlin part was only checked by the compiler comparison.

### QA-185e · Medium · Every look at the band wrote a whole new backup into the folder, even without news

- **Steps:** Folder backup and Xiaomi on, look at the band 5 times with nothing new, run the backup after each. **Expected:** 1 ZIP. **Seen:** 5 ZIPs. With folder sync up to one every 2 minutes with all photos, so the copies to keep covered only minutes.
- **Cause:** The time of the last look is part of the saved data and counted as a change.
- **Fix:** xiaomi.at and xiaomi.done are left out of the comparison. Real new data still makes a copy. **Test:** storage_flow_test.dart 'QA-185e ...' (seen failing before).

### QA-186 · Low · Copies of shared backups, picked files and camera photos piled up in the app's cache

- **Steps:** Share or import a backup, take photos, look into the cache. Read in share_plus, file_picker and image_picker, simulated with files. **Expected:** Nothing stays for good, and nothing after Delete everything. **Seen:** image_picker keeps every photo, file_picker every picked file, share_plus the last share.
- **Cause:** The plugins copy into the cache and do not clear it. The QA-109j test uses a mock and does not cover this.
- **Fix:** clearHanded removes these files a day later, 20 s after the start, and at once with Delete everything. The app's own files of the last minute are left alone. **Test:** storage_flow_test.dart 'QA-186 ...' (the function is new, so there was no run without it).

### QA-186b · Medium · A past workout that is open again was missing from backups and came back twice after a restore

- **Steps:** Open a workout from the history, make a backup, restore it elsewhere. Or restore a backup while it is open, then finish or discard. **Expected:** In the backup once, in the history once. **Seen:** 1 of 2 workouts in the backup. After the restore the workout stood in the history twice.
- **Cause:** While open it is not in the list. The restore put it back beside the open one.
- **Fix:** backupState adds the open one to every backup and folder copy. applyBackup leaves out its twin. **Test:** storage_flow_test.dart 'QA-186b ...' (2 tests, seen failing before).

### QA-187 · Low · A page that closes late switched off the strap and the notification buttons of the new page · not proven

- **Steps:** Phone only, NOT RUN. App visible in split screen, long-press the icon, 'Start workout'. **Expected:** The new page keeps strap, band and buttons. **Seen:** By the code the shared parts are set to nothing, and the old engine could stay alive beside the new one.
- **Cause:** cleanUpFlutterEngine did not check whether the shared parts still belong to it.
- **Fix:** The newest engine is remembered, and only that one clears the shared parts or is kept. releaseKept also lets the strap go. **Test:** android_setup_test.dart 'QA-187 ...' checks only the source.

### QA-188 · Low · A plan with warm-up sets only gained empty working sets on another phone

- **Steps:** Exercise with 2 warm-up sets, export the plan, import it. **Expected:** 2 sets. **Seen:** 4 sets, two of them empty.
- **Cause:** The exported number of sets counted the warm-ups when there was nothing else.
- **Fix:** The number is left out in that case. **Test:** plan_import_export_test.dart 'QA-188 ...' (seen failing before).

### QA-189 · Medium · A changed exercise picture or background photo never reached the other phone

- **Steps:** Both phones have a picture for an exercise, change it on one, sync. **Expected:** The last one wins on both, the old file goes. **Seen:** The other phone kept the old one for good.
- **Cause:** A picture was only taken over when the phone had none.
- **Fix:** The time stamps of the folder ledger decide (changedThere in packages/sync). **Test:** storage_flow_test.dart 'QA-189 ...' with change, newer own picture and removal (seen failing before).

### QA-189b · Low · A damaged import line could set the body weight to 100,000 kg

- **Steps:** Import a weight CSV with 100000. **Expected:** The line is left out. **Seen:** It became the profile weight.
- **Cause:** Only zero and below was refused.
- **Fix:** 20 to 400 kg, as for weights from Health Connect. **Test:** import_test.dart 'QA-189b ...' (seen failing before).

## Round 2: Pages, buttons and sheets

### QA-190 · Medium · A swipe or tap right after a page change was lost, and quick taps on different tabs were swallowed

- **Steps:** 1) Tap a tab and start scrolling within 0.27 s. 2) Same with animations switched off, tapping two different tabs quickly. 3) Close a window and tap something else within 160 ms. **Expected:** Only a second tap at the same place is ignored. Swipes and taps elsewhere count. **Seen:** The whole area was blocked for about 0.27 s, so swipes and taps were lost.
- **Cause:** Round 1's guards (QA-123, QA-132) blocked at hit-test level: AbsorbPointer in the shell and _TapPause at the root.
- **Fix:** New SecondTap in glass.dart: a tap recognizer that enters the gesture arena first and wins only for a tap near the last finger-down (or anywhere while a page is turning). Drags still pass. Used by the shell, the root pause, sheets and the introduction. This changes QA-123/QA-132 but keeps their protection: a double tap still can't hit the page behind. **Test:** test/gestures_test.dart (4 tests in 2 groups), seen failing before.

### QA-191 · Medium · 1,234.5 could not be typed in the number window

- **Steps:** Open a number window and type 1,234.5 or 1.234,5. **Expected:** 1234.5. **Seen:** Not read as that number. NaN and Infinity were also possible.
- **Cause:** The comma was simply replaced by a dot before parsing.
- **Fix:** readNumber() in dialogs.dart, also used by the weight stack sheet. Text that is not a finite number gives null. **Test:** test/smoke_test.dart, seen failing.

### QA-192 · Low · Long words on a two-way switch were cut

- **Steps:** Large text, a switch with long labels. **Expected:** The whole word. **Seen:** Cut word.
- **Cause:** SegToggle label had no way to shrink.
- **Fix:** FittedBox with scaleDown around the label. **Test:** test/smoke_test.dart, seen failing.

### QA-193 · Low · Tapping Connect for the heart rate strap twice asked the phone twice

- **Steps:** Band sheet, double tap Connect for the strap. **Expected:** One request. **Seen:** Two 'pair' calls.
- **Cause:** pairHeart had no guard while the phone's window was coming.
- **Fix:** 1 second guard _pairAsked. **Test:** test/band_pages_test.dart (2 calls before, 1 after).

### QA-194 · Low · Trends said '+0 kg' or '-0 kg'

- **Steps:** Trend page with a change that rounds to 0. **Expected:** 0 without a sign. **Seen:** +0 / -0.
- **Cause:** The sign came from the unrounded value.
- **Fix:** The sign is set after rounding. **Test:** test/smoke_test.dart, seen failing.

### QA-195 · Low · Short pages could stop with two half-faded headings

- **Steps:** Open a page whose content is only a little taller than the screen and scroll to the end. **Expected:** One heading. **Seen:** Large and small heading both half visible. The 'DAYS WITH A PHOTO' label was also cut.
- **Cause:** The scroll length ended in the middle of the heading change.
- **Fix:** A filler lets the page dock fully. The photo label uses FitText. **Test:** test/smoke_test.dart, seen failing (0.25 instead of 1).

### QA-196 · Medium · The sleep page broke when new data removed the nap that was picked · not proven

- **Steps:** Pick a nap in the sleep graph, then a sync brings a night without that nap. **Expected:** The graph stays and nothing is picked. **Seen:** 'No element' while painting.
- **Cause:** The painter looked up the picked nap with firstWhere and no fallback.
- **Fix:** didUpdateWidget drops a picked nap that no longer exists. **Test:** test/health_graph_test.dart. The failure before the fix was derived from the code; the test was first run with the fix in place.

### QA-197 · Low · A background photo that can't be saved failed without a word · not proven

- **Steps:** Choose a background photo while the copy fails (no space, file gone). **Expected:** The usual message. **Seen:** Nothing happened.
- **Cause:** _pickBackground ignored the failed copy.
- **Fix:** showSaveTrouble when the copy fails. **Test:** test/less_clutter_test.dart (passes with the fix, not seen failing before).

### QA-198 · Medium · Opening weight or height and pressing Set changed the number

- **Steps:** Profile: open weight, change nothing, press Set. **Expected:** Same number. **Seen:** 80.25 became 80.3. With lb, 75 kg became 74.98. With inches, 175 cm became 175.26.
- **Cause:** The rounded ruler position was saved.
- **Fix:** The exact value is kept when the ruler was not moved. **Test:** test/less_clutter_test.dart, seen failing.

### QA-197b · Medium · Of several import files, only the first was read

- **Steps:** Data & backup, import from another app, choose two CSV files. **Expected:** Both are read. **Seen:** The first was read and the others left out silently.
- **Cause:** Only .fit and .gpx files were collected; for other files only the first was taken.
- **Fix:** All chosen files are read and merged into one result. **Test:** test/less_clutter_test.dart, seen failing ([3,3] instead of [3,3,5]).

### QA-199 · Low · 'Every 1 days' and similar for one · not proven

- **Steps:** Photo reminder every day; weight stack with one weight. **Expected:** Correct singular. **Seen:** Plural wording for one.
- **Cause:** Three texts had no plural form.
- **Fix:** Existing texts photoEveryDays, notifPhotoBody and stackCount got plurals. gen-l10n was run; no new keys. **Test:** test/i18n_test.dart. I have no record of a run without the fix.

### QA-199b · Low · 'Full view' of the sleep did nothing with only one night

- **Steps:** One night saved, open the sleep sheet, tap Full view. **Expected:** No button without a view. **Seen:** A button without effect.
- **Cause:** The button was always shown.
- **Fix:** Shown only with more than one sleep day. **Test:** test/health_graph_test.dart, seen failing.

### QA-176 · Medium · A running recovery timer could be dragged away by its sheet, and 1,200 was read as 1.2

- **Steps:** Drag the sheet of a running timer down. Type 1,200 in a number window. **Expected:** The timer stays; 1200. **Seen:** The sheet closed; 1.2.
- **Cause:** The pull-to-close ignored the lock; a single comma always counted as a decimal comma.
- **Fix:** The lead must not apply them again. **Test:** test/gestures_test.dart, test/smoke_test.dart. I ran them only with the fix; the proof before is the food agent's.

### QA-199c · Medium · A health card broke when its number became a word while still rolling in

- **Steps:** Open Health; within about 1.2 s new data changes the number to a word. **Expected:** The new text. **Seen:** FormatException while building, so the card can't be shown until the next rebuild.
- **Cause:** RollIn called int.parse on the digits of the new text without checking that there are any.
- **Fix:** Text without digits uses the normal rolling text. **Test:** test/smoke_test.dart, seen failing.

### QA-199d · Low · A finger still down on the profile page when that page goes away raised an error

- **Steps:** Pull the profile page and have it replaced before letting go. **Expected:** Nothing. **Seen:** AnimationController used after dispose.
- **Cause:** _move and _release ran after dispose.
- **Fix:** mounted check in both. **Test:** test/profile_test.dart, seen failing.

### QA-199e · Low · Question windows lost their buttons with the phone on its side, and long texts were cut off

- **Steps:** Landscape: rename something with the keyboard up. Or a confirm text taller than the window. **Expected:** Buttons visible, the whole text reachable. **Seen:** 28 to 77 px overflow over the edge; long text just ended.
- **Cause:** The window content could not scroll.
- **Fix:** scrollable: true in appDialog. **Test:** test/smoke_test.dart, seen failing.

## Round 3: Workouts, food and recovery

### QA-200 · High · A course workout was lost completely after 'Keep training', pause and a folder sync or restore

- **Steps:** Do a course workout to the end, three dots > Keep training, add an exercise, pause (or leave the page). A folder sync brings something new. **Expected:** The workout goes on. Finished later it is one workout of the course with 6 exercises, course count 1. **Seen:** Session gone, history 0 workouts, page Home, nothing saved.
- **Cause:** loadCourse took the running session for the open question 'How was it?', because continueSession leaves course.open set and _filed is null.
- **Fix:** loadCourse only treats a finished session as the question. **Test:** course_test 'QA-200 ...' (seen failing before). The sceptic's end-to-end probe with the real AutoBackup sync now keeps the live workout, also in the saved data.

### QA-200b · Low · A backup of the end of a workout, restored while you keep training, put the workout into the history twice

- **Steps:** Finish a course workout, back up while 'How was it?' is open, Keep training, add an exercise, leave the page, restore that backup, go on and finish. **Expected:** 1 workout with 6 exercises, course count 1. **Seen:** The old version stayed next to the new one (2 entries). Found while attacking the fix of QA-200.
- **Cause:** applyBackup takes the reopened workout out of the restored history only when it came from the history, not after 'Keep training'.
- **Fix:** finishSession removes the entry with the date of the reopened workout before it files the new one. **Test:** course_test 'QA-200b ...' (seen failing before).

### QA-201 · Medium · 'How was it?' stayed open on the second device and counted the course workout twice

- **Steps:** A finishes course workout 1 and leaves the question open until the sync ran, B takes it over. A answers, B syncs again, answer on B. **Expected:** count 1, step 1, question closed on B. **Seen:** count 2, step 2.
- **Cause:** When the merged course had already counted the workout, loadCourse still left the finished session standing, so the next exit settled it again.
- **Fix:** The question closes without counting when the course's count went up. This differs from the suggested `open == null`: a missing 'open' alone does not close it, otherwise an unanswered workout would never count. In that case the open question is kept and saved. **Test:** course_test 'QA-201 ...' (seen failing before). The two-device probe with ledgers ends at count 1, step 1, 1 workout.

### QA-202 · Low · Opening a workout of today and finishing it unchanged shortened the muscle rest

- **Steps:** Workout of today without a level, bench press 5 sets at effort 9.5. Reopen it from the history, finish without a change. **Expected:** Chest rests 72 h as before, level stays empty. **Seen:** 60 h with the app's middle level, 48 h with the lowest.
- **Cause:** finishSession wrote the app's level into the reopened workout.
- **Fix:** The app's level is not written when the workout was reopened without a new set. **Test:** continue_session_test 'QA-202 ...' for levels 0, 1, 2, also with Keep training after it (seen failing before).

### QA-203 · Low · After a folder sync during the summary, Keep training and Finish moved the end of a continued workout again

- **Steps:** Continue a workout of today, add a set, finish, sync while the summary is open, Keep training, Finish without a new set. **Expected:** The end stays. **Seen:** The end jumps to now.
- **Cause:** Set times read back from saved data have whole seconds, so old sets did not match and counted as new.
- **Fix:** _wentOn compares the start of the sets in whole seconds. **Test:** continue_session_test 'QA-203 ...'. It also checks that a really new set still moves the end. Fails without the fix.

### QA-204 · Low · Days with enough protein were lost for the achievement when the app stayed open for days

- **Steps:** Log enough protein on 8 days without closing the app and without opening Progress, then open Progress. **Expected:** 8. **Seen:** 1.
- **Cause:** countFeatDays only looks at today and yesterday and ran only at the start of the app, on a change of the day's start, or in Progress.
- **Fix:** It also runs in rollNutritionDay, which the app calls at the start of a day and on every return to the app. **Test:** feats_test 'QA-204 ...': yesterday's protein counts after rollNutritionDay (seen failing before). The 8-day run itself was not repeated with the fix.

### QA-205 · Low · A food moved more than 30 days back stayed on its old day in Health Connect

- **Steps:** Writing meals on. Log a food today, move it to a day 31 days ago. **Expected:** The record in Health Connect moves too. **Seen:** It stayed on today.
- **Cause:** The 30-day limit also held back changes of records that Health Connect already has.
- **Fix:** The limit only holds for food that was never sent. A record that was sent is updated under its old id, by the same path as every other change. **Test:** storage_flow_test 'QA-205 ...' (seen failing before; old food that was never sent still stays out). One expectation of an existing test in nutrition_test had to change: 40 days later the changed and already known entry is still sent, before it was nothing. A probe with the filled app showed that nothing is sent again after 3 save-and-load rounds.

### QA-207 · Medium · A double tap on the bin or x took away two meals of the day, past fasts, glasses of water, foods in the shaker or saved shakes

- **Steps:** Tap the bin of Dinner twice, 40, 120 or 250 ms apart. Same with the third fast, the third glass, a chip in the shaker and the x of a saved shake. **Expected:** One goes. Undo of the meal restores the same saved data. **Seen:** Two went, and Undo brought only one meal back.
- **Cause:** The list gets shorter after the first tap and the next row slides under the finger.
- **Fix:** New small private guard _OneAway in nutrition_screen.dart. After something is taken away, the sheet ignores taps and Back or a tap beside it for 0.4 s. I did not use tap_once.dart, because it does not stop taps on other things or on the dark area. The shaker and saved shakes were not in the findings, same mistake. **Test:** food_look_test 'QA-207 ...' at 3 speeds. It also checks that the next tap counts again. The meal bin was seen failing before the fix. For the fast, water, shaker and saved shake, removing each guard alone makes the test fail.

### QA-208 · Medium · A double tap on the x of an ingredient took away two, opened the amount of another food, or closed the pot editor and lost what was typed

- **Steps:** Pot, recipe, dish and plan with 1 to 4 ingredients, tap an x twice, 40, 120 or 250 ms apart. **Expected:** One ingredient goes, nothing else opens or closes. **Seen:** Two went, another sheet opened or the editor closed.
- **Cause:** The second tap lands on the next x, the row behind it, 'Add ingredient' or the dark area beside the shorter sheet.
- **Fix:** The same guard around the pot, recipe, dish and plan editors. **Test:** food_look_test 'QA-208 ...'. Removing any of the 4 guards alone makes it fail.

### QA-209 · Low · A double tap on 'Log the rest' logged the plan and then opened the plan editor

- **Steps:** Food page with a plan for today, two meals, nothing logged. Tap 'Log the rest' twice, 120 ms apart. **Expected:** 2 foods logged, no editor. **Seen:** 2 foods logged and the editor opened.
- **Cause:** The button is replaced by a check mark, so the second tap hits the card behind it.
- **Fix:** The card ignores a tap within 0.6 s of the button, with the existing _again. A quick second tap on the card itself is ignored too. **Test:** food_look_test 'QA-209 ...' (seen failing before). It also checks that the card opens again later.

## Round 3: Storage, sync, health and Android

### QA-210 · Medium · First start by shared text, a file, the NFC sticker or the Health Connect link: a later icon tap could open a second copy of the app · checked on the Android 16 test phone

- **Steps:** Close the app. Start it by shared text or the NFC sticker. Open a page of Android from the app, go Home, tap the icon. Proven on your test phone (run 52926637307, ways2.log). The Xiaomi sign-in coming back had the same cause by reading. **Expected:** One copy of the app. **Seen:** MainActivity at the bottom and IconDefault on top in one task. Both hold and save the data.
- **Cause:** IncomingActivity passed on the original action, data and categories. Android keeps the first intent of the task and compares it with the icon's (action, data, type, categories).
- **Fix:** IncomingActivity always starts MAIN + LAUNCHER. The text goes as EXTRA_TEXT, the file as ClipData with the read grant, the sticker as gymmane_open = nfc/today, the Health Connect link as gymmane_usage. MainActivity.takeOpen, takeIncoming, HealthBridge.takeUsage and NfcBridge.isToday read those. XiaomiBridge.front uses Intent.makeMainActivity. The reminder no longer passes on its unused notification extras. **Test:** test/android_setup_test.dart: QA-210 (new) and QA-184 (extended). They only read the Kotlin text. Both fail on the old Kotlin.

### QA-211 · Low · Coming back from the recent apps after Android closed the app repeats the shortcut, tile or shared text · checked on the Android 16 test phone

- **Steps:** NOT run on a phone. Shortcut 'Start workout', finish, Home, Android kills the app, open it from Recents. **Expected:** Home, nothing starts by itself. **Seen:** By the code, the kept intent brings gymmane_open again and a workout starts.
- **Cause:** Android gives the first intent of the page back when it makes the page again. The extras were removed only in the process that died.
- **Fix:** MainActivity.onCreate, before super.onCreate: with a savedInstanceState or FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY the intent is replaced by a bare makeMainActivity. A new tile or share that arrives in that moment should still come through onNewIntent (from memory of Android's code, not looked up). **Test:** test/android_setup_test.dart QA-211 (reads the Kotlin text, fails on the old one). The real proof is the end of ways_check.sh.

### QA-212 · Low · A strength workout of one exercise written down by hand was not sent to Health Connect when a band workout started inside it

- **Steps:** Writing on, 1 h workout with only Squat 2 x 5 x 100 kg, known band workout 10 min after its start. **Expected:** 1 workout in Health Connect, a new name also arrives. **Seen:** 0 sent.
- **Cause:** _fromBand (QA-181) took every one-exercise workout without a timed span as the band's own.
- **Fix:** Any set with repetitions makes it the owner's own workout, because workouts taken over from the band always have 0. **Test:** test/storage_flow_test.dart QA-212, failed before. QA-181 still passes.

### QA-213 · Low · After restoring a backup, Health Connect lacked the workouts that came back

- **Steps:** Writing on. Workouts 50, 3 and 2 days old. Backup. Delete one, rename one, add one. Restore. Restore the newer backup again. **Expected:** The workouts that came back are sent again. **Seen:** They were missing there.
- **Cause:** A restore did not compare workouts with what was sent. Food did.
- **Fix:** After a restore the workouts of the last 30 days that are missing there are sent. The app deletes nothing there because of a restore. Whether it should is a question for the owner. **Test:** test/storage_flow_test.dart QA-213, failed before. The reviewer's probe now gives 0 missing, 0 extra.

### QA-214 · Low · After a restore on a new phone the Health Connect switches were on, but Android's permission was never asked

- **Steps:** Backup with 'Save your meals' and writing workouts on. Restore on a phone without permission. **Expected:** Android asks for the missing permissions, then the last 30 days are sent. **Seen:** Nothing was asked and nothing was sent until the switch was turned off and on. Workouts were the same as meals.
- **Cause:** Only the switches themselves ask. A restore just loads them as on.
- **Fix:** healthRestored asks once for the missing permissions of the switches that are on, then sends. Nothing is asked if all are there. If the person says no, the switch stays on as before, and sending starts once the permission is given in Android. **Test:** test/storage_flow_test.dart QA-214 (allowed, refused, allowed later, same phone), failed before.

### QA-215 · Medium · Auto backup 'After each workout': a copy that failed or was cut off was never tried again

- **Steps:** Folder chosen, mode workout, add a workout, the write is refused once. Leave and come back, restart. **Expected:** The copy is made at the next look. **Seen:** 0 files, due = false, until the next workout.
- **Cause:** The copy hung only on a 3 s timer in memory, and due was always false for this mode.
- **Fix:** The open copy is noted in the saved settings ('owed') when the workout is added, cleared after a good copy, and due returns it. I did not take the suggested date comparison: it would miss workouts written down for a past day and would make a copy as soon as the mode is chosen. **Test:** test/storage_flow_test.dart QA-215, failed before.

### QA-216 · Medium · A second phone on the same folder that was closed for more than a week set the course back on the phone in use

- **Steps:** Reviewer's probe with 5, 12, 35 and 100 days, and an own test with 12, 40 and 100 days. **Expected:** Nothing changes on the phone in use. **Seen:** Seen in the new test before the fix (12 days): light week, other next day, weekly goal 4 became 2. The reviewer had shown step 8 and 14 becoming 1.
- **Cause:** The late phone counts missed days before it reads the folder. Those automatic changes get the newest stamps, and the course is merged field by field.
- **Fix:** mergeTracked takes the whole course from the phone with more finished workouts, but only if both have the same course and the late one counted missed days the other does not know. The automatic weekly goal in the profile goes along; a goal set by hand stays. The suggested patch was not used: 'newer made wins' would let a freshly set up phone wipe the whole course, and it would have left the weekly goal wrong. **Test:** test/storage_flow_test.dart QA-216 (failed before) and packages/sync/test/merge_test.dart QA-216 (written after the fix; also covers a fresh phone, a goal set by hand and a pause set later). Probe now SAME in all 4 cases.

### QA-217 · Low · 'Delete everything' removed at once the shared copy of the backup the person had just exported

- **Steps:** File in cache/share_plus, 0 s or 2 min old, resetAllData. **Expected:** The other app can still read it. **Seen:** Gone at once.
- **Cause:** Only the app's own gymmane files had a grace.
- **Fix:** share_plus gets one hour. The clean-up at a later start still takes it after a day. **Test:** test/storage_flow_test.dart QA-186, adapted (names QA-217), failed before.

### QA-218 · Low · A plan imported with its days did not show up on days that were moved this week

- **Steps:** Routine A on today, move it to tomorrow, import a plan with days = today. **Expected:** The new plan today, A tomorrow. **Seen:** Nothing today.
- **Cause:** applyPlan wrote weeklyPlan but left the moved days, which win over it.
- **Fix:** _dropMoves(d) for each day the plan sets, the same as picking a workout for a day. **Test:** test/weekly_plan_test.dart QA-218, failed before.

## Round 3: Pages, buttons and sheets

### QA-220 · Low · Double tap on the bin of a free time removes two times of the day

- **Steps:** Your training, When are you free, a day with 7:00-8:00, 11:40-12:40, 16:40-18:20. Tap the bin of the first time twice, 40, 120 or 250 ms apart. **Expected:** Only the first time is gone, two stay. **Seen:** 3 -> 1, without a way back.
- **Cause:** The next row slides under the finger and the bin had no guard.
- **Fix:** SetupPaneState uses the existing TapOnce mixin; the bin calls once(...), so it ignores further taps for 0.4 s. A later tap works again (tested). **Test:** test/onboarding_test.dart 'QA-220 a double tap on the bin of a free time takes away one time' (seen failing before the fix).

### QA-221 · Low · Page with the items cannot be used sideways while a workout waits

- **Steps:** Start a course workout, leave it (paused bar at the bottom), turn the phone sideways, course, three dots, Your training, Items. Also in robot sideways SEED=2003 and SEED=2105 (they print as #2034 and #2136). **Expected:** Search field and list can be seen and scrolled. **Seen:** Overflow by 29 px at 740x360 (39 px with status and gesture bar): the search field was cut and no item was visible. At 832x384 with system bars and no waiting workout, about 9 px were left for the list by my calculation.
- **Cause:** Not the page change, as round 2 supposed. The bar of the waiting workout takes 86 px, and title, Done button and margins take the rest.
- **Fix:** app_shell.dart: the bar of the waiting workout stays away from setup/* and make-course when the screen is lower than 480, as it already does while typing. It comes back on every other page and upright. setup_panes.dart: on the items page the title goes when the card is lower than 200 + 60 x text size, as it already did with the keyboard. At 832x384 one full item now shows, and the list scrolls. **Test:** test/onboarding_test.dart 'QA-221 the items stay in reach sideways while a workout waits' (740x360, 832x384 at text 1.0 and 2.0, 892x412 at text 1.3, 384x832; from Your training and in the setup of the course, the latter without 740x360). Seen failing before the fix.

### QA-222 · Low · Long holiday names on Home touch the year pill

- **Steps:** Open Home on 24, 25, 31 December or 1 January with at least one workout in that year, at 360, 384 or 412 wide. **Expected:** A gap between the name and the pill. **Seen:** Gap of 0.0 px at all three widths for Christmas Eve, Christmas Day, New Year's Eve and New Year's Day; Epiphany also at 360 and 384. Nothing is cut or overlapped, because the title shrinks to fit, but the letters stand directly at the pill.
- **Cause:** The title may use all the room up to the first key, and the year pill had no space of its own before it.
- **Fix:** 10 px margin at the start of YearPill (used only on Home). The title gets slightly smaller on those days. **Test:** test/snow_app_test.dart 'QA-222 the long names of the days do not touch the year' (seen failing before the fix).

## Faults between two areas, joined by the lead

### QA-143b · High · Back while the video of an own exercise is copied closed the page underneath too

- **Steps:** Own exercise, add a video, press Back while it is copied. **Expected:** Only the sheet closes. **Seen:** The page below closed as well.
- **Fix:** Only the page that is on top is closed. **Test:** `save_and_back_test.dart`, QA-143b.

### QA-149 · Medium · The screen went dark during a circuit, a breathing exercise or a gym pass

- **Steps:** Start a circuit while something new arrives from the band. **Expected:** The screen stays on. **Seen:** The wish to stay on was dropped by the next change in the app.
- **Fix:** Every page that needs the screen holds its own wish. **Test:** `screen_awake_test.dart`, QA-149.

### QA-149b · Low · A still picture or a paused workout kept the screen at its fastest

- **Fix:** The fastest rate is only asked for while a drawing moves. Saves battery. **Test:** `idle_screen_test.dart`, QA-149b.

### QA-149c · Low · The shaker and the big graphs kept pictures and helpers in memory

- **Fix:** They are given back when the page closes. **Test:** `page_leftovers_test.dart`, QA-149c.

### QA-149d · Medium · An own alarm sound went on ringing after the workout was paused, finished or thrown away

- **Fix:** The sound stops with the workout, also when both happen in the same moment. **Test:** `alarm_stops_test.dart`, QA-149d.

### QA-149e · Low · During a timed set the whole page was painted again every moment

- **Fix:** Only the ring and the drawing are painted again. **Test:** `guide_repaint_test.dart`, QA-149e.

### QA-151 · Low · The alarm sound that is being tried went on after its sheet was closed

- **Fix:** It stops with the sheet. **Test:** `alarm_stops_test.dart`, QA-151.

### QA-154 · Low · The photo of an own exercise was opened at full size

- **Fix:** It is opened at the size it shows. **Test:** `save_and_back_test.dart`, QA-154.

### QA-172 · Medium · A workout after midnight was compared with the night after it

- **Steps:** Workouts that end at 1:00, strong after good nights, weak after short ones. **Expected:** "Sleep and strength" says 10 % less after short nights. **Seen:** 11 % more.
- **Fix:** When the night of that date ended after the workout began, the night before counts, with any start of the day. **Test:** `readiness_test.dart`, QA-172.

### QA-230 · High · Of two workouts written down for the same time, one was deleted when the other was opened again and finished

- **Steps:** Write down two workouts for the same day and time, open one again from the history, finish. **Expected:** Both stay. **Seen:** The other one was gone. Never in an APK: it came with the fix QA-200b of the same day, the random memory robot found it (seed 9315). A restore while one of them was open did the same (QA-186b).
- **Cause:** The copy that a restore can bring back was recognised by its time alone.
- **Fix:** The routine, the length and every set have to be the same too, and only one copy is taken out. **Test:** `continue_session_test.dart`, QA-230, eight combinations; four robot runs afterwards without a find.

### Smaller ones without a number

- A superset with an exercise nobody knows no longer joins the next one on import. **Test:** `plan_import_export_test.dart`.
- The sheet for body weight scrolls when the phone lies on its side. Checked by the analyzer and by hand, no test of its own.
- Web only: damaged data from the server no longer leaves the app unable to save. By reading, not run.

## What each agent tried and found right

**Round 1, Workouts and coaching**

- Review of the first agent: each of the 76 changed places in its app code was undone alone in a copy and the tests were run. About 50 were noticed by a test, 16 or so could not be undone alone (the code no longer compiled), 11 went unnoticed. For the ones that did not compile, ten more targeted undos were run: nine noticed, one not.
- New random test: 380 runs with up to 150 random actions each (own, course and past workouts, circuits, changes in the history, continue, keep training, throw away, votes, restarts). After every action the number of workouts and a mirror of Health Connect (id, start, end, name, notes, sets) were compared: 0 differences in the app. One reported difference came from the test itself, an old copy of the app that was still running.
- Phone robot after the fixes: seeds 77 and 501, 555 and 641 different things tapped, 0 findings.
- Memory robot after the fixes: seeds 77 and 900, 18,663 and 17,726 actions with saving and opening again, 0 findings. Its first run found a counting problem in one of the reviewer's own changes, corrected in 51d110b.
- Clock set to 2027-03-14 01:50 New York (clock change): 211 tests in 7 files pass. Set to 2027-01-01 00:03: 210 of 211, the last one was a test fault and passes now.
- From the first agent, not repeated: 60 made-up routines with up to 120 random taps, app killed and loaded after every action: the saved workout was the same as without kills (0 of 60 differ).
- From the first agent, not repeated: 300 hand-logged workouts x 60 random actions with restarts: logged sets = ticked sets, slots unique.
- From the first agent, not repeated: 25 x 150 random workouts over 400 days with day start 0, 2 and 4 h: totals, week, month and year sums, muscle sets, recap, report, streak and record counts equal a second, separate count.
- From the first agent, not repeated: 8 x 330 days with the coach (skips, swaps, waits, sick, 1 to 45 days away, killed halfway or at the question): the course count was exact, the next day never in the past.
- From the first agent, not repeated: 11,818 random routine and rotation actions with the app reopened after each, 347 undos exact; 300 x 1 to 3 routines exported and imported, the same apart from the 17 warm-up-only plans; 605 of 606 exercise names lead back to the same exercise.
- From the first agent, not repeated: texts of Home, progress, history, day sheet, records, course page, recap and summary read against known data at 1080 x 2340.

**Round 1, Food and recovery**

- Review: every library change of the first agent was undone on top of the branch with the tests kept. Every test named for a defect failed without its fix, except 'a bottle that does not move is one picture from the start', which the first agent had already said. QA-089e has no test.
- Double taps at 0, 50 and 120 ms on the log, save, delete, repeat, copy and blend buttons, run again after all changes: the number of entries is right everywhere.
- Random food ledger (log, dish, batch, copy, move, edit, clear, undo, water, save and load), day starting at 0 and at 4 AM, run again after all changes: totals, water, ids and what is left in a batch are right.
- Two more random robots over food, recovery and ready pages at 412 x 892, 60 s each, 555 and 487 different things tapped: nothing found, saved data reads back.
- A day change while a sheet is open (done by moving the start of the day): log food and quick add go to the new day, like the page. The batch sheet keeps the day it shows, which is then called Yesterday.
- The sheet for a sauna entry: two taps on Save in one frame keep one entry.
- The invisible sign in '72%+' (QA-089s) changes no pixel, in plain and in rolling text.
- Food list: the parts of fat are above the total fat only for lamb (3.2 g against 4.2 g) and fennel (0.2 against 0.4, rounding size).
- By the first agent, not repeated: rest times by hand (bench 72 h, legs 84 h and 72 h, whole body 68 %), units kg/lb/oz/ml/kcal/kJ, 39 sheets at 384 x 832 searched for cut text, pictures of the shake pages before and after, ids and pictures of 561 foods and 59 dishes.
- 'dormir poco' in readiness_test: the app is right, the date of a workout is its end. The test uses fixed hours now and passes at 00:15 and 23:16 local time.
- Five main test files at 23:16 local time all pass. At 00:15 only the known group '#607' in recovery_test fails (11 tests, given to the everyday agent).

**Round 1, Storage and sync**

- Review: the fixes of the first agent were undone in the app code with the tests kept, commit by commit or by hand where the patch no longer applied. For every fix with a Dart test at least one of its tests failed. Exceptions: the Kotlin parts, and dropStray, which is new code.
- 100 random runs of 50 steps with everything mixed (add and delete workouts, photos, gym passes with undo, backup, restore, merge, Xiaomi sync in flight, Health Connect, refused saves, restarts, clearing stray files): steps equal the known truth, no workout twice, no band workout twice, no picture lost, saved JSON equals memory at the end.
- Restore at 45 moments (0 to 396 ms) of a running Xiaomi sync: 28 of 28 days, 6 of 6 heart days, 4 of 4 band workouts each time after QA-113.
- A backup with about 95 settings at other values than the default restored, then one with default values over it: nothing of the first stayed. The only differences were the first day of use, the feats worked out from steps, the device's own alarm question, and one test value (30 min) that did not survive loading, probably because the app does not offer it; that was not looked up.
- The saved text equals the live data after filling the app with 60 workouts, food, health and notes (no stale parts from the text cache).
- Restore with 300 old photos and 0.8 MB of data: 1,330 ms before and 652 ms after batching the clean-up (measured, no test of its own).
- First agent: restore stopped at each of 6 file writes and merge at each of 4: saved JSON, memory and 6 files equal byte for byte, the retry works, a second merge changes nothing.
- First agent: pictures under random use, 70 runs of 120 steps; merge engine 400 runs of 40 changes on 2 to 3 devices plus 400 with entries of the same second, plus 30 with two whole app states and photos.
- First agent: 26 Xiaomi requests, each stopped once as offline, busy and failed (78 runs) equal an unbroken sync; hourly job: 0 writes of the app's data, find taken over once (1,000 + 500 = 1,500).
- First agent: Health Connect against the history 260 runs of 60 steps; band workouts from Xiaomi, Health Connect and own 150 runs of 50 steps.
- First agent: backups of 2.9.0, 1.0.0 and 1.1.0 restore complete; 700 damaged backups (305 refused with everything as before, 395 restored); 10 wrong values for every top-level key; 6,000 damaged FIT, GPX and EXIF inputs without an exception.
- Time zones: storage_flow and health_steps in New York, storage_flow and report 12 hours ahead: all pass. First agent also: daylight saving the day before in both directions, Toronto.

**Round 1, Everyday use on the phone**

- Review: with all of lib at c3995c0 and the tests of this branch, 22 of the 25 QA-12x tests fail. The 3 that pass on both are opening the month, and Copy request at the two sizes where it never was grey.
- Pulling the profile page frame by frame (90 steps of 5 px) and letting go: the picture stays by its camera button. Turning the phone in the middle of a pull: no error. The month opens only after about 510 px of pull, the same distance as before.
- Delete everything: the saved data equals that of a new app, except for the theme, which is kept on purpose.
- Introduction closed at the first page with birthday, sex, home and lb set: all kept after a restart, it begins again at the first page.
- Setup, places, compare, timeline, health and ready pages with normal and large text, kg and lb, 384x832 and 832x384: no overflow. Text, number and confirm windows with a half-height keyboard, upright and sideways: the buttons stay visible.
- Hostile robot on the Android copy, 7 seeds of about 100 s, about 17,000 steps, 235 to 347 different controls each: single, double and two-finger taps, cancelled drags, turning, theme, units, text size, leaving and returning, Back twice. Three seeds with the phone throwing, missing or answering no. Real find: QA-135. The rest were single frames while turning with the keyboard open, or 1.3 px while numbers count up.
- From the first agent: every control of its own pages once and twice, large text and sideways, 57 settings search rows, keyboard with 10 text fields, Meals with AI (2 foods, 333 kcal, added once, same after restart), 8 odd names, extreme body values, 83 pages in dark and about 40 in light. I did not repeat these.
- The owner's phone is about 384x832 logical, inferred by the first agent from the screenshots, not 412x892.

**Round 1, Memory and lifecycle**

- Review: 18 single changes of the first agent's fixes undone one at a time, tests kept: 17 tests failed as they should; the one that did not (start of a workout that begins before the first start was sent) has its own test now and fails too.
- Heart sensor: 1,500 random orders of start, end, new workout, Bluetooth off, permission refused, slow answers and errors: 0 left on, 0 missing, 0 started while on (old code 163).
- New and old sticker reader compared on 9 files including turned photos: same result.
- Joined copy: circuit, sauna, breathing, stopwatch 18 cycles each: heap 174.0 to 177.0 MB, no ticker or state left; workout 40 times to the background and back: one 1 s timer before, during (the day timer stops) and after.
- Joined copy: media 33 rounds: pictures 88 / 98 / 98 MB, plateau at Flutter's limit; stacks of sheets closed halfway: all counters 0; delete everything / apply backup / load during a workout: no timer left.
- Joined copy: robot left_behind, 60 s, 321 different things tapped, 0 found, 52 of 24,360 page parts held (they wait for files that do not load in that test).
- 74 sheets left open for about 10 s: only the title of the recap, the glass of the shaker and the drawing on the page behind still move, as designed.
- The Android side of notification, foreground service, strap and shake sensor read again for races: nothing new found; storage already lets go of strap and shake sensor when the app closes.

**Round 2, Workouts and coaching**

- 2,100 random edits of 28 kinds on 150 made-up histories with food, nights and stress: 22 groups of numbers (muscle rest, burned calories, calorie budget, tiredness, course, ready, report, recap, trends, records, CSV, achievements and more) equal those of a freshly started app after every edit. Weeks and nights were filled in by the test, not by a band.
- The reviewer's model test on my branch: 420 seeds x 250 steps with a moving clock, restarts and a mirror of Health Connect, in UTC, New York and Madrid, most of them with backup and restore. No crash, no lost or doubled workout apart from the hits that the reviewer had already traced to the rules of the test (restore while a summary is open, all sets skipped). I judged them by reading, I did not trace each one again. It ran before QA-169i to QA-169o.
- Three years (561 workouts): 12 pages and 30 sheets at 384x832 kg and 412x892 lb: no layout error, slowest first frame 445 ms (exercise list, debug mode), records 181 ms, load 92 ms.
- 200 times enter, park, come back, discard or finish, by sets and by time: page parts 1,477 to 1,486, page history 0, saved data the same size. No growth.
- Crawler (each control once, twice in a frame, twice 70 ms apart, two levels deep) on workout editor, history, my workout, my workouts, exercise page, exercises, train, workout page, progress, AI plan: only the x buttons of QA-164b.
- One more message (Null check) comes from Flutter's own date window.
- Tests of my area and neighbours: 1,781 passed, 2 skipped on 309e3b4 in three runs; after the last two commits the touched files again: 251 passed. Analyzer: the same 8 hints.

**Round 2, Food and recovery**

- 60 food and recovery sheets, opened and left in 5 ways (Back, tap outside, drag at the head, keyboard open with text typed and then Back, drag in the body), at 384 x 832 and 412 x 892, normal and large text, kg and lb: 992 openings. No error, no overflow, the field stays above the keyboard, leaving saves nothing.
- The same sheets at 360 x 740 and sideways at 832 x 384 and 892 x 412 with phone text 1.3: only QA-179h, nothing left after the fix.
- Health Connect export of food: 40 random runs of 80 actions (log, portions, other day, other meal, values, delete, undo, clear, repeat, one refusal in four, restarts). At the end Health Connect holds exactly the log.
- Two phones with one folder: 25 random runs of 120 changes with random syncs. Food, water and recovery are the same on both at the end; water adds up to the millilitre. A food deleted on one phone and changed later on the other comes back (last change wins).
- Everything deleted or loaded again under an open sheet, then its main button tapped (all 60 sheets, both ways): no error, nothing lost.
- A year of food (5,110 entries, 2,920 glasses, 1.9 MB): page, sheets, saving and loading measured in debug, no page noticeably slower than with an empty log.
- Memory: add food, log food and shake builder opened and closed 100 times, the other sheets 12 times, food and recovery pages 100 times: nothing left over except 12 cached pictures.
- Numbers by hand from the food list: egg 116 g, cooked rice 150 g, banana 120 g, milk 250 ml, oil 13.5 g = 740.02 kcal, 28.7 g protein, 88.7 g carbs, 30.3 g fat, 3.9 g fibre, 289 mg sodium, 10.9 mg vitamin C, 3.28 mg iron. The page shows 740 of 2,000, 1,260 left, 89 / 29 / 30 g; in kJ 3,096 of 8,368, 5,272 left.
- 17 ways to type a number in quick add (kcal and kJ), the amount dial (g and oz) and water (ml and fl oz). Empty and 0 do nothing, 99999 stops at 4000 g and 5000 ml; the rest is QA-179c.
- The same data through 5 app starts with a shifted clock (Toronto: evening before the clock change, the morning after, 01:30 with the day starting at 4:00, both days of the November change): planned food arrives on its day, fasts of 10 h 30 and 15 h 00, water at 01:30 on the day before.
- Seven main test files (333 tests) at 00:38 and 23:39 local time pass.
- The food ledger of round 1 again after all changes (60 seeds), three random robots (about 1,550 different things tapped) and the hostile robot with 6 runs of about 2,700 steps on food, recovery and ready: only the Done button sideways, fixed.
- All 561 foods of the list given back as an AI answer, raw and cooked: all keep their calories now.

**Round 2, Storage, sync, health and Android**

- A day of real use in 36 steps (setup, sign-in, night and steps of the band, breakfast, water, course workout with photo and pause, answer, edit, name, weight, dinner, delete, Health Connect, backup): app killed after every step and in the middle of every step, 72 runs, same result as the unbroken day. Exceptions: a Health Connect switch stays off when the app dies while its permission question is open, and in one step the workout had no length because the test left it paused.
- Two phones sharing a folder, whole app, about 75 kinds of actions with changes, deletes and edits on both sides: 110 seeds x 60 to 150 steps, both equal at the end and the last change wins, apart from the two rare cases under suspicions.
- The same with workouts left open or parked, refused saves and restores in between: 30 seeds x 70 steps, all equal.
- Health values: 80 seeds x 40 steps of switching without waiting, refreshes, restarts, restores, merges and Xiaomi on/off: never used while off, all 200 days and nights back.
- Saves of 1.0.0, 1.1.0 and 1.1.1 load and restore exactly as with the round 1 code (0 differences in about 1,040 records each).
- Importers: 9 text formats x 500 damaged files, 1,500 damaged plan and meal plan files, 1,600 damaged binary files x 11 readers: nothing throws and the saved data always opens again.
- storage_flow, continue_session and health tests in Toronto, Auckland and Kolkata; storage_flow and continue_session also on the night the clocks go back; storage_flow also at 00:04. When the test clock is moved into the future, tests that check file ages can fail, because file times do not move with it.
- Folder clean-up does not touch the beeps, web pages or saved photos. The alarm sound is made again by its library if its cache is gone (read).
- Robot memory_test: 15,725 actions, 0 findings.
- Read again without a new fault: HealthBridge.kt, BandSync.kt, LiveNotifier.kt, NfcBridge.kt, reminders, Xiaomi reading, steps, settings and library state.

**Round 2, Pages, buttons and sheets**

- Pictures and overflow: 37 pages and about 120 to 135 sheets with a first day, one of everything and 3 years of data; 384x832 and 412x892; text 1, 1.3 and 2.0; dark, AMOLED and light, over 7 runs that did not cover every combination. No overflow, no exception. I looked at about 600 of the pictures myself.
- Open and close: 37 pages 44 times and about 130 sheets 34 times. No counted object grows and the last openings are not slower than the first.
- Introduction: 5 place combinations with Back at each step and with the app killed at each step. Nothing lost. A random robot did 20,390 steps and finished it 37 times without breaking it.
- Every control tapped once, twice (70 and 200 ms) and held, saved data compared before and after. With 3 years of data, every control that changed nothing visible was already chosen, at its limit, or switched off by design.
- Hostile robots: 4 seeds (11 to 14) and 6 more seeds (21 to 26) with new data arriving, data deleted and the app reloaded while pages were open. The real finds became QA-199c and QA-199d.
- Denied, missing or failing phone functions on health, alerts, home, data, training, photos, passes, timeline, settings, places, band and about pages: no exceptions (6 runs).
- Home with every card, 3 text sizes, 2 system text sizes, kg and lb, 3 data states, 2 widths: no overflow at rest.
- The repository's own robots (phone, small screen, large text, sideways, left behind) all pass on this branch.

**Round 3, Workouts, food and recovery**

- All tests in 62 test files that touch the changed code (food, course, workouts, guide, rest, history, home, storage, sync, backup, health, band, recovery): 1388 passed.
- The new tests also at 00:33 local time (other time zone), and the state and storage ones also with New York time.
- The sceptic's probes a, b and d run again on the fixed code: real AutoBackup sync keeps the 5 done sets and the saved live workout, two devices end at count 1 and step 1, the end moves 0 ms with and without a sync, the rest stays 72 h.
- Undo after the double tap on a meal gives exactly the same saved data as before.
- Tests for QA-061, QA-062, QA-072, QA-160, QA-162, QA-178 still pass.
- Filled app: 52 foods sent to Health Connect once, nothing again after 3 save-and-load rounds.

**Round 3, Storage, sync, health and Android**

- Regular runs after the fixes: 25 test files with 521 tests and 24 files with 465 tests (some files in both), all passed. The first of these runs used -j 2 by mistake instead of -j 1.
- packages/sync 20, server 23 and mcp 6 tests pass. Analyzer: the same 8 hints.
- The changed Kotlin parts were type-checked with the Kotlin compiler that comes with the local Gradle, against Android stubs I wrote by hand: no errors. This is not the real build.
- Story model (16 seeds x 60 days, 3,860 actions, 1,049 restarts, 29 restores, 41 syncs, 358 workouts): only seed 900 differed. It gives the same differences on a73dbcf: the pot rule, a food deleted on one phone and edited on the other (the deletion seen last wins), and a food total on day 60 that I did not trace further.
- New rules attacked: a fresh phone with its own new course never replaces the old course; a pause set after a sync still reaches the other phone; an own weekly goal stays; a restore back and forth ends right; a settings change alone makes no extra 'after a workout' copy.

**Round 3, Pages, buttons and sheets**

- 325 tests in 21 files that touch the changed code pass: onboarding, free_week, snow_app, gestures, home, course_screen, settings, new_look, less_clutter, shell_repaint, shell_transition, route_stack, sheet_keyboard, smoke, leftovers, page_leftovers, live_session, save_and_back, theme, health, three_pages.
- Analyzer: the same 8 hints, nothing else.
- Robot sideways SEED=2003 and SEED=2105, 120 s each after the fixes: 0 found, saved data reads back.
- Own changes attacked: turning the phone six times on the items page with typed text and a waiting workout gives no error and the text stays; the bar of the waiting workout is hidden sideways there and is back upright and on the course page. Keyboard focus on turning behaves the same as before the change.
- Pictures with the app's real fonts looked at: items page 832x384 with and without a waiting workout, 384x832 with and without keyboard, 'How hard' and the course sideways, Home on 31 December at 384 (text 1.0 and 1.3) and 412.

**Round 2, the agents that only tried to break it**

- Method: a model test with a clock the test itself moves (days, midnight, clock changes). In all about 100,000 random actions with about 8,000 restarts through persistNow and a fresh loadFromStore, in UTC, America/New_York and Europe/Madrid, day start 0:00 and 3:00, guided and by hand. The last versions also mixed in backup and restore.
- Actions in it: course, routine, single and hand-written workouts, circuits, tick, pause, park, skip, back, swap, end, answer, keep training, count for the course, reopen, edit, delete, food, dishes from a batch, undo, water, fasts and sauna/cold timers.
- Held in every run: no double or lost workout, no NaN or infinite number, no negative reps, seconds or weights. Weight records equal the largest weight in the history.
- Saved data and about 20 calculated figures (records, streak, food totals, water, next weights, next course day, recovery week, fasting week, muscle sets) are the same before and after a restart. Left out of that comparison on purpose: the live workout, feats, and timers older than 6 h that are closed at start.
- Food totals per day equal the sum of the entries, no entry appears twice, and fasts never overlap each other or the running fast.
- The course counted each finished workout once, also when the app was closed at 'How was it?', on the next day and after midnight. Marked workouts were never more than counted ones.
- A stand-in for Health Connect held exactly the workouts of the history after each action, by start, end, name and exercise list. It hooks healthSave and healthForget, not the real channel.
- Rule breaks traced to the test and not to the app: restoring while the summary page is open, sets with 0 reps and a weight, a workout whose sets were all taken back with Back, and spans of a workout whose length was shortened by hand.
- A batch whose cooked weight is lowered below what was already eaten, then changed back or an entry removed, shows more left than total minus eaten. Older behaviour, needs an odd edit, not listed as a finding.
- Read in the diff without finding a fault: QA-063 and QA-073 rotation, QA-066 noon rule, QA-067 free times after midnight, QA-068 warm hour (rollNutritionDay and finishStaleRecovery do not close a warm workout), QA-069f import, QA-069i time per muscle, QA-075 side change, QA-097 clock with microseconds, skipped recovery phases, _sessionForm, the notification double tap, alarm ring counter, beeper files, screen hold.
- The insight 'stronger' already leaves out helping machines, so that is not a second place of the same mistake.
- Whole diff of lib/app, lib/screens and lib/widgets read; lib/theme has no change in this range.
- Same design: 26 pages and 50 sheets rendered from c3995c0 and from HEAD with the real fonts, in dark, light, AMOLED with 170 % text, and 1100 x 800 with blur. Only intended differences: main buttons no longer half grey, 'Sex' instead of 'SEX', 'See all' at the right, weight sheet without the lighter corners, the shortened handle on the share picture. Colours of the workouts differ between runs, probably because each run makes them new. The shake builder is the same.
- Guided workout (ready, work, pause), summary, circuit, recap, blood pressure, night and the introduction look the same before and after (dark, 384 x 832).
- Screen readers: the number of nodes and of tappable nodes is the same before and after on 10 pages once the page has settled; no page stays blocked.
- Bottom bar with animations on: four tabs 50, 100, 200 and 300 ms apart all open, as before.
- Plus tapped 10 times 40 ms apart in a dish: the same result as before.
- Name typed and Save tapped in the same moment: one exercise is created, as before.
- The 600 ms lock on the plus of a dish: the sheets for ideas, saved meals and 'can make' close after the first dish, so no second dish is lost there. Only the vitamins sheet stays open, with one dish.
- A second tap 60 ms after the introduction ends no longer opens Health or Food (it did on c3995c0).
- Two taps in one frame in a sheet over a sheet close only the upper one.
- A date or time picker opened with a double tap stays open.
- A second tap 80 ms after starting a circuit behaves as on c3995c0. It can still land on Pause if it hits that spot, but the Start button is not there.
- Profile pull: the picture stays in its card, pulling down and pushing back up in one move goes on into normal scrolling (280 px), no month opens by mistake.
- Time of a page change and of opening a sheet, 26 frames each, build and layout only: page changes 42 to 81 ms now against 39 to 71 ms before, sheets 41 to 47 against 36 to 45. No clear slowdown except perhaps Food (81 against 71 ms); one run each.
- From reading: the day shown for a workout after midnight is not moved twice (dayOf leaves pure days alone); the keyboard space changes only the introduction and the setup pages; the soft copy is released when the sheet closes; the new fade keeps its child when it is switched on and off.
- Kotlin read as the compiler would (compileSdk/targetSdk 36, minSdk 24): imports, nullability, const flags and overrides look right in all 9 changed files. shouldHandleDeeplinking exists as a public method in this Flutter version's FlutterActivity. Nothing was compiled.
- IncomingActivity: NoDisplay theme with finish() in onCreate is allowed, exported is needed, setFlags drops foreign flags, action, data, extras and clip data are copied, the read grant is passed on with a fallback without grant, aliases keep their names. By reading.
- Quick Settings tiles and live notification: CLEAR_TOP added correctly. By reading.
- HealthBridge returns null instead of part of the rows when a page fails; the Dart side treats null as 'failed, keep the old values'.
- BackupBridge.prune keeps the file just written when others in the folder are dated ahead. VoiceBridge drops a sentence that waited for the engine and always answers. By reading.
- Old saves: real 1.0.0 (69b006d), 1.1.0 (eebac34) and 1.1.1 (9213809) code wrote synthetic saves (91 workouts, 52 foods, 60 days of health values, routines, a running fast, an open workout). The present code loads each. Differences are dropped or migrated settings of 1.0.0, added fields, the open workout coming back paused, and resting heart rate days of my synthetic data (see notChecked). A second save and load is identical.
- The older code reads the new saves without losing workouts, food or the running fast. It only drops fields it does not know (fast 'us'; in 1.0.0 and 1.1.0 also feats).
- ZIP backup, Delete everything, restore: identical apart from the open workout and test photos that had no file.
- Media deleted after the save: a refused save keeps the photo, the next good save removes it. A restore refused at the save puts data and files back; only an empty 'member since' date is filled in.
- Health Connect against history: 120 seeds x 40 steps with reopening, discarding, renaming, set edits, refusals and restarts. No workout stayed behind in Health Connect after deletion; the only misses are the discard case reported above.
- foodLeft against goneWorkouts: separate notes, no race found by reading. A food deleted during a running write is noted and removed in the next round. hcFoodChanges takes 2.4 ms with 4,800 entries, a whole save 6.4 ms.
- The 12 storage, media, Health Connect, Xiaomi, reminder and lifecycle test files pass on the joined code (222 tests).
- Storage, health and Xiaomi tests also pass in three time zones; storage and health tests pass at 00:07 and in the autumn clock change night. In the spring night one test (stray files) fails because the clock helper does not shift file times, not because of the app.
- heart_rate, beeper, rest_alarm, progress_reminder, screen_awake, live_channel, band_job, steps and Xiaomi changes read line by line: no further fault found.

**Round 3, the agents that only tried to break it**

- Known lead, a workout of the history that is open and folder sync: c3995c0 did tell the other device that it was deleted (probe: entry in 'gone', 2 of 3 workouts in the file). Now it does not: while open, after Finish, after Keep training and after throwing away the ledger has no deletion, and the file holds 3 of 3 workouts.
- A course workout that was not finished before, paused, with a folder sync that brings news: it stays (5 exercises, paused).
- Reopened without a new set (QA-160b, QA-160d, QA-181): date, length, 300 kcal and heart rate 150 of a band run stay, 0 copies in Health Connect.
- Own calories (QA-169e): band run 30 min with 300 kcal gives 300 on the day, also after opening it again and after adding a squat, with weight 75 kg. By reading and hand calculation: 5 km walk in 60 min at 70 kg = 175 kcal; 30 min run with own 300 kcal plus 30 min lifting at 75 kg = 450.
- Reopened, closed by Android, 7 h later (QA-183): without new sets length and end stay (60 min; c3995c0 made 240 min).
- Undo of a removed meal (QA-179e) with a reload of the whole state, one more food logged and undone in between: the saved food data is identical to before. Only without batches, dish steps or meal plans in it.
- Saved shake (QA-173): the same mix with the same name stays one shake. An archived one stays archived after mixing it again, as in c3995c0.
- By reading only, no fault found: night before a workout (sleptBefore) with the start of the day at 0:00 and at 4:00, exerciseHistory dates of late workouts, days in the report, own moments of water glasses, food day after a sync around midnight, dropping moved days when a plan is changed by hand.
- Pictures before (c3995c0) and after with the real fonts, every route and about 140 sheets, with scrolling. Setups: 384x832 dark with 3 years of data; 412x892 light with one of everything; 384x832 with text 1.3, the app's large text and calm motion; 892x412 light. A program compared the pixels. I looked at the largest differences, about 35 pairs, myself. I saw only intended changes: whole main buttons, 'See all' at the right, no pale frame around the height and weight rulers, end of short pages, the AI meal sheet, no '+0 kg', centred vitamin line, 'Sex' instead of 'SEX', 'Full view' gone with one night. Routine colours are random per run in the test data.
- Course, guide, pause, 'How was it?', summary, circuit, log page and the introduction before and after in 4 setups. Only confetti and drawing moments differ, plus two intended changes: 'How was it?' sideways no longer runs over the edge, and the log page shows no previous value for a warm-up set.
- One result each when tapped twice: course answer 'Too hard' (40 and 120 ms), Done after a workout, Log food and Log dish (40 to 450 ms), Finish session on the log page (40 to 400 ms). After Finish session the summary now stays; in c3995c0 the second tap closed it.
- Back at 0, 60 and 160 ms into the opening of about 100 sheets and pages (405 openings): nothing stays open, no error, the counter of open sheets is 0.
- Fling, slow drag and tap on the handle: all sheets close except new plan, plan and dish editor, whose handle is only drawn. That is the same in c3995c0; X and Back close them.
- The weight sheet sideways scrolls to Save. The released state ran 38 px over the edge.
- Screen reader tree of all routes and sheets before and after (7,508 lines each): the same names and actions apart from intended texts and clock times. The new drag recognizer adds no scroll action.
- Four tabs 50 to 300 ms apart all arrive, also with animations off. A swipe that begins 100 ms after a page change scrolls. The back arrow works from about 300 ms after a page change. Ten fast taps on plus all count.
- Guide, Continue key: taps 400 ms or more apart move exactly as in c3995c0. Faster taps are ignored while the page is new, as intended by the guard.
- Read: the closed first route, the extra layer under sheets, the refused pull, fade and button measuring, blurred background and keyboard space. I found no path that leaves a page dead.
- health.aside: saving, restart, backup ZIP and restore, switching on again, Delete everything and the shared folder (existing QA-180 tests run again, all pass). Own probe: 100 days put aside survive another phone with an app version that does not know the key, and all 100 are back after switching on there. Only a downgrade on the same phone loses them, and the released version deleted them anyway.
- Folder copy after QA-185e: only xiaomi.at and xiaomi.done are left out of the comparison. Days, nights, steps, sports, last, told and all other data still count. Comparison and ZIP are made from the same state. A change during writing leads to a second copy (_moved). Sync mode starts dirty after every start, daily and weekly try again after a refusal. The only gap found is the mode 'After each workout'.
- The names of cut-off files (QA-185d) are only deleted after a good new copy exists. A complete copy that was wrongly noted as cut goes only then too.
- Cache clean-up at the start (QA-186): the age is read after the 20 s wait. Each picked file, camera photo and share changes the time of its own file or top folder, so anything from the running session is younger than a day. Imports of backups are read into memory (withData), so nothing depends on the cached file. Beeps and web pages are not matched. Checked against the sources of share_plus 12.0.2, file_picker 8.3.7 and image_picker_android 0.8.13+17.
- Media clean-up: .part files, files named in the saved, the just sent or the set-aside data, and files younger than a day are kept. Copying a video uses .part and rename, so a half file never gets a real name. An unlinked temporary file does not stop a copy that is already open.
- QA-189: newest stamp decides, no ping-pong between two phones by reading (the stamps are taken over, not made new), and the old file goes only when nothing names it.
- Two phones with one folder, whole app, round 2 fuzz with 30 new seeds (700-729) x 70 steps: all passed. One made-up resting pulse day with several values differed once, which the loader drops on purpose.
- Merge during restore and restore during merge (QA-185c), the workout that is open again (QA-186b), undo after a refused save: read line by line, no fault. test/storage_flow_test.dart and test/android_setup_test.dart: 63 passed.
- Ways into the app read line by line: icon, live notification, rest and reminder notifications, both tiles, shortcut, app info 'Open', graphics restart: all now MAIN + LAUNCHER for MainActivity. PendingIntents are immutable, and live notification and tiles have different request codes, so their extras do not mix. No code uses a notification payload, so replacing SELECT_NOTIFICATION loses nothing.
- Manifest: exported and permission values, the order of the aliases behind their target, NoDisplay with finish() in onCreate, and the read grant with fallback look right.
- QA-187: in onDetach the clean-up runs before the question whether the engine is destroyed, so the order works for a late closing page, a kept engine and a page made again.
- HealthBridge.kt: errors in the middle of paging now return null (old days stay) instead of half a result, and every path answers once. BandSync, StrapBridge, ShakeBridge, NfcBridge, SoundBridge, AppIconBridge, LiveService: read, no new fault.
- Method: a random story with bookkeeping of its own (zz_story_test.dart), 60 simulated days per seed, clock moved by clock.so, in UTC, New York and Madrid. The finished runs hold about 270 stories, more than 60,000 actions, 18,000 restarts, 300 restores, 1,600 phone-to-phone syncs and 6,500 guided workouts. A Madrid run of 80 more stories broke off after about 45 of them because I disturbed its clock file; it had no new hit until then. The first runs had fewer kinds of actions.
- Covered: introduction by calling the same functions as the pages, course workouts, own workouts, single moves, runs with distance, circuits, workouts written down for past days, continued and only opened workouts, pauses, leaving and coming back, restarts in the middle and at the summary, ending early for all four reasons, moved, sick and switched-off course, workouts over midnight, start of the day 0, 3, 4 and 5, kg and lb, supersets, planned warm-up and drop sets.
- No workout was lost, doubled or changed. Sets, weights, seconds, both sides, names, start, end and length agreed with my own list after every day and after every restart.
- History per day, month numbers, recap, week, month and year bars, muscle map of the week, records, total sets and report (workouts, sets, minutes, days, food, weight) agreed with my own sums.
- Streak: equal to plain days in a row without a course or plan, and never lower with one. How far course breaks may stretch it was not worked out separately.
- Muscle recovery and Ready to train, rebuilt by hand from the tables in ARCHITECTURE section 9: about 90,000 muscle values and 8,000 scores in the last two big runs, all equal once the rule 'too hard' was in my model.
- Food: totals per day, portions, moves, undo, copies, dishes, quick add, shakes, water, batches with a new cooked weight, removed meals of the day, fasting, sauna with pause and restart. All equal on one phone.
- Health: steps and sleep from the mock band (FakeXiaomi) and from the Health Connect mock, runs recorded by the band and by another app taken over once, weigh-ins from another app taken once, also after restores.
- Health Connect: workouts (start, end, name, repetitions) and food equal to my list on one phone, also when writes were refused for days and allowed again.
- Photos: body photos and workout photos kept their bytes and their workout through edits, restores and syncs. No file was left without an owner once the deletion or the start-up clean-up had run.
- Two phones, also with work on both between two syncs, including deletions: only the pot and the course from the findings differed.
- Delete everything: state back to the start except the unit kg or lb, no files left, no sign-in left. A short list of food ids can stay in the note 'foodLeft'. By reading it does no harm.
- 12 end states opened as pages at 384 x 832: Home, Progress, History, Food and Ready show the counted numbers, and none of the 13 pages threw an error.

## What still needs a real phone, band or watch

**Round 1, Workouts and coaching**

- Notification buttons and lock screen during a workout, including the 350 ms guard against double taps.
- How the short pauses of 350 and 500 ms feel under a real thumb on the Start, exercise and end pages.
- Rest alarm, exact reminders and the workout service with the screen off and in battery saving.
- A real close by Android at "How was it?" and in the middle of a workout.
- Starting a workout from the app shortcut, the tile or the NFC sticker while "How was it?" is open.
- Health Connect: one record after renaming, correcting or continuing a workout of today, and no second record for a run from the band (only checked up to the call from Dart).
- Heart rate of the band for a workout of today that was continued later.

**Round 1, Food and recovery**

- Whether the shake pages are really smooth on the Galaxy S26+. The cause was measured with the phone's drawing engine on a software driver, not on the phone.
- Whether the moving shake on the food page now uses less battery.
- Breathing, sauna and cold with the app in the background and the screen off, and 'Next' from the notification.
- A real change of time zone or clock with a running fast or sauna timer.

**Round 1, Storage and sync**

- The second agent changed no Kotlin.
- QA-109d on the Galaxy S26+: app open in the background, share text from another app and scan the NFC sticker. Expected: the open app comes to the front with its data, no second entry among recent apps, one Back leads home.
- Opening a .json plan from a file manager, cold and with the app open (hand-over of the read permission).
- Real Health Connect: refusals, taking the permission away, order of write and delete, first refresh after a restore on a new phone.
- The alert at the end of a fast after the app was closed for more than an hour, signed in with Xiaomi.
- Restoring a backup right after opening the app with a real Xiaomi account (QA-113): the days up to today must fill in afterwards.
- A really full phone, and a hard power cut.
- Backup folder of a real provider (Drive, SD card), including the new pruning and two backups within a second.
- Band, heart strap and motion sensor are let go after swiping the app away.
- A real Xiaomi account, and a paired Wear watch.

**Round 1, Everyday use on the phone**

- Pull the profile page down on the Galaxy S26+ with a real finger, also with a photo as the picture.
- Copy request on the phone, to confirm the measured size and bottom inset.
- Double taps and quick swipes right after opening a page or sheet: does the short pause feel right? Also with Android's animations off.
- Search for an item with the Samsung keyboard, upright and sideways.
- Export backup with many real photos, the share sheet, and a really full phone, also for new photos.
- Real permission windows, camera, photo picker, gym pass brightness, NFC, Quick Settings tiles, notification sounds, app icon change.
- Back gesture together with the Samsung keyboard.

**Round 1, Memory and lifecycle**

- Bluetooth heart rate from the Mi Band: one connection per workout, quick end, pause, next workout.
- Voice: throw a workout away within the first second after a cold start (QA-152), headphones, audio focus.
- Stopwatch, circuit and breathing with the screen off for minutes (deep sleep).
- Screen staying on during a circuit and brightness of the pass, also with the pass tile tapped twice.
- Real refresh rate and battery use on the S26+ (patches B and F, QA-153), graphics memory of photos and drawings.
- Notification and foreground service when a close fails.
- Real video players: pause under another page, low memory, the system closing the app.
- Own alarm sound with headphones: stop in the moment the rest ends.

**Round 2, Workouts and coaching**

- That Pause really silences the phone's voice engine (only the call was tested).
- How long Android lets the app run in the background during a circuit, and the length that comes out (QA-169d was tested with a moved clock).
- Whether 200 ms for skipping and 400 ms for bin, copy and x feel right under the finger.
- Health Connect on a real phone after continuing, refusing and throwing away a workout (tested with a stand-in).
- That heart rate and calories of a real band stay after a workout of today was only corrected.

**Round 2, Food and recovery**

- Whether the breathing exercise now uses less battery and is smooth on the phone.
- Real Health Connect: food planned ahead, the first sending after a restore on a new phone, and refused permission.
- A real folder shared by two phones.
- Drinks in answers of a real chatbot to a real photo.
- The height of the Meals with AI sheet next to the camera hole. By calculation it starts at the same height as the sheet for adding food.

**Round 2, Storage, sync, health and Android**

- QA-184: during a rest open the camera from the app, tap 'rest over'. 'adb shell dumpsys activity activities' must show MainActivity once. Repeat with a planned reminder, the fasting alert and the Xiaomi sign-in on top.
- QA-184: close the app, start it from a notification, a tile and the shortcut, open the camera, go to the home screen, tap the app icon: the camera must still be there and MainActivity only once.
- Switch the compatibility drawing mode in Settings on and off: the app must restart by itself.
- 'Open' right after installing the APK must start the app.
- QA-187: app in split screen, long-press the icon, 'Start workout' during a workout with the strap: pulse and the Pause and Skip buttons must still work.
- QA-185d: kill the app while a large backup is written to the folder. After the next backup the broken file must be gone.
- QA-186: share and import a backup, take photos, open the app a day later: 'adb shell run-as com.gymmane.app ls cache' must not list share_plus, file_picker or old photos.
- Real Mi Band and Mi Fitness: switch sleep off and on after a sync, and rename a band run twice, then check Health Connect.

**Round 2, Pages, buttons and sheets**

- The feel of quick taps and swipes right after a page change at 120 Hz (QA-190).
- The phone's own pairing window for the heart rate strap (QA-193).
- Own-video thumbnails: memory and speed with many videos.
- Landscape typing with a real keyboard height (QA-199e).
- Screen reader order and names with TalkBack.

**Round 3, Workouts, food and recovery**

- How the 0.4 second pause after taking something away feels to the finger.
- That Android's Health Connect takes a food record with a date more than 30 days back as an update. The code path is the same as for every other change, tested only with a stand-in.

**Round 3, Storage, sync, health and Android**

- These must turn OK: 'the icon after a first start by shared' and '... by sticker' (open once, did not start again), and 'coming back from the recent apps starts nothing by itself'.
- Content must still arrive, first start and while open: shared text opens its page once, the sticker opens today.
- A plan .json opened from the Files app and one shared as a file, first start and while open: the import page must show the plan. This tests the read permission that now travels with ClipData.
- The Health Connect link: am start -a android.intent.action.VIEW_PERMISSION_USAGE -n com.gymmane.app/.IncomingActivity must show the explanation once, then page of Android on top, Home, icon: one copy.
- Shared text as first start, Home, kill the process, open from Recents: the text must not be offered again. The same with a tile.
- First start by a file, close with Back, open from Recents: the app must open.
- Xiaomi sign-in in the browser that ends while the app is not in front, then a page on top, Home, icon: one copy (needs the owner's account).
- Restore on a phone without Health Connect permission: Android's own permission page appears once after the import. Restore again after allowing: no page.

**Round 3, Pages, buttons and sheets**

- Items page sideways on the S26+ with a paused workout: the search and at least one item are visible, and the paused bar is back after leaving the page.
- Home on 31 December and 1 January at the phone's own display size: a small gap between the name of the day and 2026.
