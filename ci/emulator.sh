#!/bin/bash
# Starts an Android emulator on the build machine, plays a little and takes pictures.
# This build uses Google's own sample ad units ("emulator_test"), never the real ones.
set -x
PKG=com.syedtechdevelopers.tankstorm
SDK="$ANDROID_HOME"; IMG="system-images;android-34;google_apis;x86_64"
mkdir -p shots "$HOME/.android/avd"
export ANDROID_USER_HOME="$HOME/.android" ANDROID_AVD_HOME="$HOME/.android/avd"
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules
sudo udevadm control --reload-rules; sudo udevadm trigger --name-match=kvm
yes | "$SDK/cmdline-tools/latest/bin/sdkmanager" "emulator" "$IMG" > /dev/null
echo no | "$SDK/cmdline-tools/latest/bin/avdmanager" create avd -f -n t -k "$IMG" -d pixel_6
ADBX="$SDK/platform-tools/adb"
ADB() { timeout 60 "$ADBX" "$@"; }
(cd android/build 2>/dev/null && ./gradlew --stop) || true      # free the memory used by the APK build
start_phone() {
  "$SDK/emulator/emulator" -avd t -no-window -no-audio -no-boot-anim -no-snapshot -gpu ${GPU:-swiftshader_indirect} -memory 3072 -cores 3 >> emulator.log 2>&1 &
  EMU=$!
  timeout 300 "$ADBX" wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done' || return 1
  sleep 10
  ADB shell settings put global window_animation_scale 0
  ADB shell settings put secure immersive_mode_confirmations confirmed
  ADB logcat -G 16M; ADB logcat -c
}
# keeps the log of the game; if the emulator itself died it says so and starts it again
note() {
  echo "== $1" >> emulator-game.log
  ADB logcat -d 2>/dev/null | grep -E "godot|Godot|FATAL|AndroidRuntime|poing|test device|DEBUG  |lowmemorykiller" | grep -v "GMA Debug" | tail -250 >> emulator-game.log
  if kill -0 $EMU 2>/dev/null && ADB shell true; then return 0; fi
  echo "EMULATOR ITSELF STOPPED after: $1" | tee -a emulator-game.log shots/alive.txt; free -m >> emulator-game.log
  kill -9 $EMU 2>/dev/null; sleep 5; start_phone
}
start_phone || exit 1
ADB install -r test/TankStormTest.apk || exit 1
W=2400; H=1080
shot() { ADB exec-out screencap -p > "shots/$1.png"; [ -s "shots/$1.png" ] || rm -f "shots/$1.png"; }
tap() { ADB shell input tap $(( W * $1 / 1000 )) $(( H * $2 / 1000 )); }
run() { ADB shell monkey -p $PKG -c android.intent.category.LAUNCHER 1; }
alive() { if ADB shell dumpsys window | grep -q "Not Responding"; then echo "NOT RESPONDING: $1" | tee -a shots/alive.txt; return; fi; ADB shell dumpsys activity activities | grep -E "ResumedActivity" | grep -q $PKG && echo "GAME RUNNING: $1" | tee -a shots/alive.txt; }
# 1. first launch: no ad, straight into mission 1
run; sleep 12; shot a1; sleep 24; shot a2; sleep 8; shot a3
# 2. internet off and on again
ADB shell svc wifi disable; ADB shell svc data disable; sleep 32; shot b1_offline; alive "offline"
ADB shell svc wifi enable; ADB shell svc data enable; sleep 25; shot b2_online; alive "online again"
note "mission 1, internet off and on"
# 3. later launch: app open ad, home page, mission 2 with an ad before it
ADB shell am force-stop $PKG
printf '[save]\n\ncoins=1200\ndiamonds=6\nlevel=2\nwins=1\nseen=true\ngift_day="%s"\n' "$(ADB shell date +%Y-%m-%d | tr -d '\r')" > save.cfg
ADB push save.cfg /data/local/tmp/save.cfg; ADB shell "run-as $PKG sh -c 'cat /data/local/tmp/save.cfg > files/tank_game_save.cfg'"; rm save.cfg
run; sleep 20; shot c1; sleep 8; shot c2; tap 60 60; sleep 3; tap 975 57; sleep 8; shot c3_home; alive "home page"
tap 296 874; sleep 9; shot e1_shop; tap 75 60; sleep 3
tap 453 568; sleep 5; shot e2_1vs1; tap 75 60; sleep 3
tap 190 560; sleep 5; shot c4_brief; tap 640 760; sleep 12; shot c5_ad; tap 975 57; sleep 14; shot c6; sleep 14; shot c7_battle; alive "mission 2"
note "home page, ads, mission 2"
# 4. fire a few rounds. If the emulator's own graphics stop, try again with its other graphics mode
fire_test() {
  ADB shell input swipe 1300 600 1450 480 600; sleep 2
  for r in 1 2 3; do tap 953 900; sleep 4; shot d_$1_${r}a; sleep 5; shot d_$1_${r}b; sleep 26; done
  alive "after firing, $1"; note "firing, $1"
}
fire_test swiftshader
if grep -q "STOPPED after: firing" shots/alive.txt; then
  ADB emu kill || true; kill -9 $EMU 2>/dev/null; sleep 6
  # fresh first launch: no ads at all, straight into mission 1, so no tap can land on an ad
  GPU=swangle_indirect; start_phone && {
    ADB shell pm clear $PKG; sleep 5; run; sleep 75; shot d0_swangle; alive "mission 1, swangle"; fire_test swangle; }
fi
ADB emu kill || true
cat shots/alive.txt; grep -q "GAME RUNNING: after firing" shots/alive.txt
