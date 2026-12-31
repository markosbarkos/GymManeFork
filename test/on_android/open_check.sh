#!/usr/bin/env bash
set -u

app=com.gymmane.app
band=com.xiaomi.wearable
now=$1
older=${2:-}
kind=${KIND:-update}
data=/data/data/$app
graphics=$data/shared_prefs/gymmane_graphics.xml
work=$(mktemp -d)
pictures=${PICTURES:-$work/pictures}
taken=0
failed=0
mkdir -p "$pictures"

say() { printf '\n=== %s  [%s]\n' "$*" "$(date -u +%H:%M:%S)"; }
a() { timeout "${patience:-60}" adb "$@"; }
shell() { a shell "$@" 2>&1 | tr -d '\r'; }
crashes() { a logcat -b crash -d -v brief 2> /dev/null | grep -cE "Process: $app[, ]|>>> $app"; }
pid() { shell pidof "$app" | grep -oE '^[0-9]+' | head -1; }
must() { "$@" || failed=1; }

picture() {
  taken=$((taken + 1))
  a exec-out screencap -p > "$pictures/$(printf '%03d' "$taken")-$(tr -cs 'A-Za-z0-9' '-' <<< "$1" | cut -c1-60).png" 2> /dev/null
}

here() {
  [ "$(timeout 15 adb get-state 2> /dev/null)" = device ] && return 0
  say "The test phone itself is gone"
  tail -12 "${EMULATOR_LOG:-/dev/null}" | cut -c1-300
  counted
  echo "--- the last it said"
  grep -vE 'AssetManager2|chatty|OpenGLRenderer|AiAi|GmsCore|Finsky' "$work/log.txt" | tail -40 | cut -c1-200
  free -m
  df -h / | tail -1
  sudo dmesg 2> /dev/null | grep -iE 'oom|killed|segfault|qemu' | tail -5
  exit 2
}

still_open() {
  local seen ended
  seen=$(pid)
  ended=$(crashes)
  here
  if [ -n "$seen" ] && [ "$ended" = 0 ]; then
    picture "$1"
    echo "OK     $1"
    return 0
  fi
  echo "CRASH  $1 (crashes: $ended, process: ${seen:-gone})"
  return 1
}

open_app() {
  here
  a logcat -b crash -c
  shell am start -n "$app/.MainActivity" > /dev/null
  sleep "$2"
  still_open "$1"
}

start_times() {
  local all=()
  for _ in 1 2 3 4 5; do
    all+=("$(shell am start -S -W -n "$app/.MainActivity" | sed -n 's/^TotalTime: //p')")
    sleep 5
  done
  echo "Until the first picture, $1: ${all[*]} ms"
}

load() {
  shell dumpsys meminfo "$app" | grep -E 'TOTAL PSS|Graphics:|Native Heap:' | head -3
  shell top -b -n 1 -m 4 | tail -4
}

inside() {
  shell cat "$graphics" | grep -E 'stuck|strikes|mode' || echo "graphics: normal"
  shell dumpsys package "$app" | grep -m1 'ACCESS_NETWORK_STATE: granted' || echo "network state: not allowed"
  echo "Workouts saved: $(shell cat "$data/shared_prefs/FlutterSharedPreferences.xml" | grep -o 'Barbell Bench Press' | wc -l)"
}

counted() {
  echo "--- counted by the app"
  grep -o 'check [0-9]*s: .*' "$work/log.txt" | tail -"${1:-30}"
}

screen() {
  shell uiautomator dump /sdcard/ui.xml > /dev/null
  echo "On the screen:"
  shell cat /sdcard/ui.xml | grep -oE '(text|content-desc)="[^"]+"' | head -"${1:-30}"
}

put() {
  patience=200 a install -r "$1" || { here; exit 1; }
  shell pm grant "$app" android.permission.POST_NOTIFICATIONS
}

stand_in() {
  local tools jar
  tools=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 | sort -V | tail -1)
  jar=$(find "$ANDROID_HOME/platforms" -name android.jar | sort -V | tail -1)
  mkdir -p "$work/src/check" "$work/out"
  cat > "$work/AndroidManifest.xml" <<XML
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="$band" android:versionCode="1" android:versionName="1">
  <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="35"/>
  <application android:label="Band stand-in">
    <activity android:name="check.Door" android:exported="true">
      <intent-filter>
        <action android:name="android.intent.action.MAIN"/>
        <category android:name="android.intent.category.LAUNCHER"/>
      </intent-filter>
    </activity>
    <provider android:name="check.Shelf" android:authorities="$band.check" android:exported="true" android:process=":device"/>
  </application>
</manifest>
XML
  echo 'package check; public class Door extends android.app.Activity {}' > "$work/src/check/Door.java"
  cat > "$work/src/check/Shelf.java" <<'JAVA'
package check;
import android.content.ContentProvider;
import android.content.ContentValues;
import android.database.Cursor;
import android.net.Uri;
public class Shelf extends ContentProvider {
  @Override public boolean onCreate() { return true; }
  @Override public Cursor query(Uri u, String[] p, String s, String[] a, String o) { return null; }
  @Override public String getType(Uri u) { return null; }
  @Override public Uri insert(Uri u, ContentValues v) { return null; }
  @Override public int delete(Uri u, String s, String[] a) { return 0; }
  @Override public int update(Uri u, ContentValues v, String s, String[] a) { return 0; }
}
JAVA
  (
    set -e
    cd "$work"
    javac -nowarn -source 8 -target 8 -classpath "$jar" -d out src/check/*.java 2> /dev/null
    "$tools/d8" --lib "$jar" --output . out/check/*.class
    "$tools/aapt2" link -o raw.apk --manifest AndroidManifest.xml -I "$jar"
    zip -qj raw.apk classes.dex
    "$tools/zipalign" -f 4 raw.apk band.apk
    keytool -genkeypair -keystore k.jks -storepass android -keypass android -alias k -keyalg RSA -dname CN=check 2> /dev/null
    "$tools/apksigner" sign --ks k.jks --ks-pass pass:android band.apk
    a install -r band.apk
  )
}

a root > /dev/null
a wait-for-device
sleep 3
a logcat -G 8M
adb logcat -v time > "$work/log.txt" 2> /dev/null &

if [ "$kind" = older ]; then
  say "The older version, again and again"
  put "$older"
  for turn in 1 2 3 4 5; do
    a logcat -c
    open_app "older version, start $turn" 25
    a logcat -d -v time | grep -E ' [IWE]/WM-|FATAL|SecurityException|JobScheduler.*gymmane' | cut -c1-230 | head -14
    shell am force-stop "$app"
    shell "sed -i '/stuck/d; /strikes/d' $graphics"
  done
  exit 0
fi

if [ "$kind" = slow ]; then
  say "This version in its slow graphics mode"
  put "$now"
  shell am start -n "$app/.MainActivity" > /dev/null
  sleep 15
  shell am force-stop "$app"
  shell "sed -i 's#</map>#<string name=\"mode\">compat</string></map>#' $graphics"
  inside
  for turn in 1 2 3; do
    must open_app "slow graphics, start $turn" 25
    load
    shell am force-stop "$app"
  done
  exit "$failed"
fi

if [ "$kind" = workout ] || [ "$kind" = pages ] || [ "$kind" = coach ] || [ "$kind" = drawings ] || [ "$kind" = ways ] || [ "$kind" = measure ]; then
  . "$(dirname "$0")/helpers.sh"
  . "$(dirname "$0")/${kind}_check.sh"
  exit "$failed"
fi

if [ -n "$older" ]; then
  say "The older version"
  put "$older"
  open_app "older version, start 1" 15
  a logcat -b crash -d -v brief | head -24
  open_app "older version, start 2" 15
  start_times "older version"
  shell am force-stop "$app"
  shell "sed -i '/stuck/d; /strikes/d; s#</map>#<int name=\"strikes\" value=\"2\" /><boolean name=\"stuck\" value=\"true\" /></map>#' $graphics"
  inside
fi

say "This version"
put "$now"
must open_app "first start" 50
counted
inside
load
screen 40
start_times "this version"

as_android_would() {
  shell input keyevent HOME
  sleep 3
  shell kill -9 "$(pid)"
}

closed() {
  sleep 2
  [ -z "$(pid)" ] && return 0
  echo "STUCK  $1: the app is still running"
  here
  return 1
}

for turn in 2 3 4; do
  shell am force-stop "$app"
  must closed "before start $turn"
  must open_app "start $turn, after a forced stop" 12
done
for turn in 5 6; do
  as_android_would
  must closed "before start $turn"
  must open_app "start $turn, after Android closed it" 12
done

hourly() {
  local turn
  for turn in 1 2 3; do
    one_hour "$1" "$2" && return 0
    [ "$(crashes)" = 0 ] || return 1
  done
  return 1
}

one_hour() {
  local job
  shell settings put global auto_time 0
  shell date "@$(($(shell date +%s) + 7500))" > /dev/null
  job=$(shell dumpsys jobscheduler "$app" | grep -E "JOB .*$app" | grep -oE 'u[0-9]+a[0-9]+/[0-9]+' | head -1 | cut -d/ -f2)
  a logcat -b crash -c
  a logcat -c
  shell cmd jobscheduler run -f -n androidx.work.systemjobscheduler "$app" "${job:-0}"
  sleep "$2"
  here
  a logcat -d -v time | grep -E "check hourly|check [0-9]*s.*asked [1-9]|/GymMane|WM-.*BandSync|FlutterJNI|FATAL" | cut -c1-190 | tail -9
  if [ "$(crashes)" != 0 ]; then
    echo "CRASH  $1"
    a logcat -b crash -d | head -40
    return 1
  fi
  if a logcat -d | grep -qE 'Worker result SUCCESS.*BandSyncWorker'; then
    echo "OK     $1"
    return 0
  fi
  echo "STUCK  $1: it did not run"
  a logcat -d -v time | grep -E ' [VDIWE]/WM-|JobScheduler' | cut -c1-200 | tail -15
  return 1
}

say "The hourly check"
shell dumpsys jobscheduler "$app" | grep -E "JOB .*$app|Required constraints" | head -4
as_android_would
must closed "before the hourly check"
must hourly "hourly check with the app closed" 30
must open_app "start after the hourly check" 15
must hourly "hourly check with the app open" 30
must still_open "after the hourly check"

say "With a stand-in for Mi Fitness"
if stand_in > /dev/null 2>&1; then
  shell am force-stop "$app"
  must open_app "start with the stand-in" 20
  echo "Stand-in woken: $(shell pidof "$band:device" | grep -cE '[0-9]')"
  shell dumpsys activity providers "$band" | grep -iE 'gymmane' | head -5
  shell am force-stop "$band"
  sleep 5
  must still_open "the stand-in was closed while held"
  sleep 60
  must still_open "after a minute"
  as_android_would
  must closed "before the hourly check with the stand-in"
  must hourly "hourly check with the stand-in, app closed" 70
  must open_app "start after that" 15
fi

say "Random taps"
a logcat -b crash -c
shell am start -n "$app/.MainActivity" > /dev/null
sleep 6
patience=150 shell monkey -p "$app" --throttle 60 --pct-syskeys 0 --pct-appswitch 0 --pct-anyevent 0 -s 7 900 | tail -3
sleep 3
here
if [ "$(crashes)" = 0 ]; then echo "OK     random taps"; else echo "CRASH  random taps"; a logcat -b crash -d | head -60; failed=1; fi

say "A first install"
a uninstall "$app" > /dev/null
put "$now"
must open_app "first install" 20

if [ "$failed" != 0 ]; then
  say "What went wrong"
  a logcat -b crash -d | head -80
fi
exit "$failed"
