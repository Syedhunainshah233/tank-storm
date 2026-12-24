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
"$SDK/emulator/emulator" -avd t -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect -memory 4096 -cores 4 > emulator.log 2>&1 &
ADB="$SDK/platform-tools/adb"
timeout 400 "$ADB" wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done' || exit 1
sleep 10
"$ADB" shell settings put global window_animation_scale 0
"$ADB" shell settings put secure immersive_mode_confirmations confirmed
"$ADB" install -r test/TankStormTest.apk || exit 1
"$ADB" logcat -G 16M; "$ADB" logcat -c
W=2400; H=1080
shot() { "$ADB" exec-out screencap -p > "shots/$1.png"; }
tap() { "$ADB" shell input tap $(( W * $1 / 1000 )) $(( H * $2 / 1000 )); }
run() { "$ADB" shell monkey -p $PKG -c android.intent.category.LAUNCHER 1; }
# 1. first launch: no ad, straight into mission 1
run; sleep 12; shot a1; sleep 14; shot a2; sleep 14; shot a3; sleep 12; shot a4
"$ADB" shell input swipe 1300 600 1500 420 700; sleep 2; shot a5_aimed
tap 945 900; sleep 2; shot a6_fired; sleep 5; shot a7; sleep 12; shot a8_enemy
# 2. internet off and on again
"$ADB" shell svc wifi disable; "$ADB" shell svc data disable; sleep 30; shot b1_offline
"$ADB" shell svc wifi enable; "$ADB" shell svc data enable; sleep 30; shot b2_online
"$ADB" shell pidof $PKG && echo "RUNNING AFTER MISSION 1" >> shots/alive.txt
# 3. later launch: app open ad, home page, mission 2 with an ad before it
"$ADB" shell am force-stop $PKG
printf '[save]\n\ncoins=1200\ndiamonds=6\nlevel=2\nwins=1\nseen=true\ngift_day="%s"\n' "$("$ADB" shell date +%Y-%m-%d | tr -d '\r')" > save.cfg
"$ADB" push save.cfg /data/local/tmp/save.cfg; "$ADB" shell "run-as $PKG sh -c 'cat /data/local/tmp/save.cfg > files/tank_game_save.cfg'"; rm save.cfg
run; sleep 30; shot c1; sleep 10; shot c2; "$ADB" shell input keyevent 4; sleep 8; shot c3_home
tap 190 560; sleep 5; shot c4_brief; tap 640 760; sleep 14; shot c5_ad; "$ADB" shell input keyevent 4; sleep 16; shot c6; sleep 16; shot c7_battle
"$ADB" shell pidof $PKG && echo "RUNNING AFTER MISSION 2 START" >> shots/alive.txt
"$ADB" logcat -d > all.txt
grep -E "godot|Godot|FATAL|AndroidRuntime|poing|This request|test device" all.txt | grep -v "GMA Debug" | tail -500 > emulator-game.log; rm -f all.txt
"$ADB" emu kill || true
cat shots/alive.txt; test "$(wc -l < shots/alive.txt)" = 2
