#!/usr/bin/env bash
set -u

app=com.gymmane.app
band=com.xiaomi.wearable
now=$1
older=${2:-}
work=$(mktemp -d)
failed=0

say() { printf '\n=== %s\n' "$*"; }
a() { timeout "${patience:-60}" adb "$@"; }
shell() { a shell "$@" 2>&1 | tr -d '\r'; }
crashes() { a logcat -b crash -d -v brief 2>/dev/null | grep -cE "Process: $app[, ]|>>> $app"; }
pid() { shell pidof "$app"; }

still_open() {
  local seen ended
  seen=$(pid)
  ended=$(crashes)
  if [ -n "$seen" ] && [ "$ended" = 0 ]; then
    echo "OK     $1"
    return 0
  fi
  echo "CRASH  $1 (crashes: $ended, process: ${seen:-gone})"
  return 1
}

here() {
  [ "$(timeout 15 adb get-state 2>/dev/null)" = device ] && return 0
  say "The test phone itself is gone"
  tail -25 "${EMULATOR_LOG:-/dev/null}"
  free -m
  exit 2
}

open_app() {
  here
  a logcat -b crash -c
  shell am start -n "$app/.MainActivity" > /dev/null
  sleep "$2"
  still_open "$1"
}

must() { "$@" || failed=1; }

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

if [ -n "$older" ]; then
  say "The older version"
  patience=200 a install -r "$older"
  shell pm grant "$app" android.permission.POST_NOTIFICATIONS
  open_app "older version, start 1" 12
  a logcat -b crash -d -v brief | head -45
  for turn in 2 3 4; do open_app "older version, start $turn" 10; done
  shell dumpsys activity exit-info "$app" | grep -E 'reason=' | head -6
  shell cat "/data/data/$app/shared_prefs/gymmane_graphics.xml"
  echo "Workouts saved: $(shell cat "/data/data/$app/shared_prefs/FlutterSharedPreferences.xml" | grep -o 'Barbell Bench Press' | wc -l)"
fi

say "This version"
patience=200 a install -r "$now" || exit 1
shell pm grant "$app" android.permission.POST_NOTIFICATIONS
must open_app "first start" 50
shell cat "/data/data/$app/shared_prefs/gymmane_graphics.xml"
echo "Workouts saved: $(shell cat "/data/data/$app/shared_prefs/FlutterSharedPreferences.xml" | grep -o 'Barbell Bench Press' | wc -l)"
shell uiautomator dump /sdcard/ui.xml > /dev/null
echo "On the screen:"
shell cat /sdcard/ui.xml | grep -oE '(text|content-desc)="[^"]+"' | head -40

for turn in 2 3 4; do
  shell am force-stop "$app"
  sleep 1
  must open_app "start $turn, after a forced stop" 12
done
for turn in 5 6; do
  shell input keyevent HOME
  sleep 3
  shell am kill "$app"
  sleep 2
  must open_app "start $turn, after Android closed it" 12
done

say "The hourly check with the app closed"
shell input keyevent HOME
sleep 3
shell am kill "$app"
sleep 2
echo "Process before: $(pid)"
shell dumpsys jobscheduler "$app" | grep -E "JOB .*$app|Required constraints|Requires: network" | head -8
job=$(shell dumpsys jobscheduler "$app" | grep -oE '#u[0-9]+a[0-9]+/[0-9]+' | head -1 | cut -d/ -f2)
a logcat -b crash -c
a logcat -c
shell cmd jobscheduler run -f -n androidx.work.systemjobscheduler "$app" "${job:-0}"
sleep 45
a logcat -d -v brief -s 'WM-WorkerWrapper:*' 'WM-Processor:*' 'GymMane:*' 'flutter:*' 'AndroidRuntime:*' | tail -15
if [ "$(crashes)" = 0 ]; then echo "OK     hourly check"; else echo "CRASH  hourly check"; a logcat -b crash -d | head -40; failed=1; fi

say "With a stand-in for Mi Fitness"
if stand_in; then
  shell am force-stop "$app"
  must open_app "start with the stand-in" 20
  echo "Stand-in woken: $(shell pidof "$band:device" | grep -cE '[0-9]')"
  shell dumpsys activity providers "$band" | grep -iE 'gymmane' | head -5
  shell am force-stop "$band"
  sleep 5
  must still_open "the stand-in was closed while held"
  sleep 60
  must still_open "after a minute"
fi

say "Random taps"
a logcat -b crash -c
shell am start -n "$app/.MainActivity" > /dev/null
sleep 6
patience=150 shell monkey -p "$app" --throttle 60 --pct-syskeys 0 --pct-appswitch 0 --pct-anyevent 0 -s 7 900 | tail -3
sleep 3
if [ "$(crashes)" = 0 ]; then echo "OK     random taps"; else echo "CRASH  random taps"; a logcat -b crash -d | head -60; failed=1; fi

say "A first install"
a uninstall "$app" > /dev/null
patience=200 a install "$now"
must open_app "first install" 20

if [ "$failed" != 0 ]; then
  say "What went wrong"
  a logcat -b crash -d | head -80
fi
exit "$failed"
