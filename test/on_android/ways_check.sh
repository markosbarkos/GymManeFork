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
  shell rm -f "$data/cache/ask" > /dev/null
  for _ in 1 2 3 4 5 6; do
    sleep 1
    [ "$(pages)" = 0 ] && break
  done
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

files=check.files

file_app() {
  local tools jar
  tools=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 | sort -V | tail -1)
  jar=$(find "$ANDROID_HOME/platforms" -name android.jar | sort -V | tail -1)
  mkdir -p "$work/files/src/check/files" "$work/files/out"
  cat > "$work/files/AndroidManifest.xml" <<XML
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="$files" android:versionCode="1" android:versionName="1">
  <uses-sdk android:minSdkVersion="24" android:targetSdkVersion="35"/>
  <queries><package android:name="$app"/></queries>
  <application android:label="Files stand-in">
    <activity android:name="check.files.Door" android:exported="true"/>
    <provider android:name="check.files.Shelf" android:authorities="$files" android:exported="false" android:grantUriPermissions="true"/>
  </application>
</manifest>
XML
  cat > "$work/files/src/check/files/Door.java" <<JAVA
package check.files;
import android.content.*;
import android.net.Uri;
public class Door extends android.app.Activity {
  @Override protected void onCreate(android.os.Bundle b) {
    super.onCreate(b);
    Uri file = Uri.parse("content://$files/plan.json");
    boolean send = "send".equals(getIntent().getStringExtra("how"));
    Intent to = new Intent(send ? Intent.ACTION_SEND : Intent.ACTION_VIEW);
    if (send) to.setType("application/json").putExtra(Intent.EXTRA_STREAM, file); else to.setDataAndType(file, "application/json");
    to.setClassName("$app", "$app.IncomingActivity");
    to.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_GRANT_READ_URI_PERMISSION);
    startActivity(to);
    finish();
  }
}
JAVA
  cat > "$work/files/src/check/files/Shelf.java" <<'JAVA'
package check.files;
import android.content.*;
import android.database.Cursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
public class Shelf extends ContentProvider {
  @Override public boolean onCreate() { return true; }
  @Override public ParcelFileDescriptor openFile(Uri u, String mode) throws java.io.FileNotFoundException {
    java.io.File f = new java.io.File(getContext().getCacheDir(), "plan.json");
    try (java.io.FileOutputStream o = new java.io.FileOutputStream(f)) {
      o.write("{\"name\":\"File plan\",\"exercises\":[{\"name\":\"Barbell Bench Press\",\"sets\":3}]}".getBytes("UTF-8"));
    } catch (java.io.IOException e) { throw new java.io.FileNotFoundException(); }
    return ParcelFileDescriptor.open(f, ParcelFileDescriptor.MODE_READ_ONLY);
  }
  @Override public Cursor query(Uri u, String[] p, String s, String[] a, String o) { return null; }
  @Override public String getType(Uri u) { return "application/json"; }
  @Override public Uri insert(Uri u, ContentValues v) { return null; }
  @Override public int delete(Uri u, String s, String[] a) { return 0; }
  @Override public int update(Uri u, ContentValues v, String s, String[] a) { return 0; }
}
JAVA
  (
    set -e
    cd "$work/files"
    javac -nowarn -source 8 -target 8 -classpath "$jar" -d out src/check/files/*.java 2> /dev/null
    "$tools/d8" --lib "$jar" --output . out/check/files/*.class
    "$tools/aapt2" link -o raw.apk --manifest AndroidManifest.xml -I "$jar"
    zip -qj raw.apk classes.dex
    "$tools/zipalign" -f 4 raw.apk files.apk
    keytool -genkeypair -keystore k.jks -storepass android -keypass android -alias k -keyalg RSA -dname CN=check 2> /dev/null
    "$tools/apksigner" sign --ks k.jks --ks-pass pass:android files.apk
    a install -r files.apk
  )
}

say "A file from another app"
if file_app > /dev/null 2>&1; then
  for how in view send; do
    close_all
    shell am start -n "$files/.Door" --es how "$how" > /dev/null
    sleep 14
    until_says "$how: a file with the closed app" 10 "File plan"
    one "$how: a file with the closed app"
    cover
    home
    icon
    one "the icon after a first start by a file, $how"
    fresh
    shell am start -n "$files/.Door" --es how "$how" > /dev/null
    sleep 3
    until_says "$how: a file with the open app" 10 "File plan"
    one "$how: a file with the open app"
  done
else
  wrong "the stand-in for a file manager is built"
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
