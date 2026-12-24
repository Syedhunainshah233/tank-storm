#!/bin/bash
# Starts an Android emulator on the build machine, installs the game and takes pictures.
# (AdMob always shows test ads in emulators.)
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
"$ADB" install -r test/TankStormTest.apk || exit 1
"$ADB" logcat -c
"$ADB" shell am start -W -n "$PKG/com.godot.game.GodotApp" || "$ADB" shell monkey -p $PKG -c android.intent.category.LAUNCHER 1
shot() { "$ADB" exec-out screencap -p > "shots/$1.png"; }
for i in 1 2 3 4 5 6; do sleep 12; shot "start$i"; done
"$ADB" shell wm size
read -r W H < <("$ADB" shell dumpsys window displays | grep -oE "cur=[0-9]+x[0-9]+" | head -1 | sed 's/cur=//;s/x/ /')
tap() { "$ADB" shell input tap $(( W * $1 / 1000 )) $(( H * $2 / 1000 )); }
"$ADB" shell input keyevent 4; sleep 8; shot back1
# big BATTLE button, then START
tap 190 560; sleep 10; shot brief
tap 633 760; sleep 25; shot start_match
sleep 20; shot battle1; "$ADB" shell input keyevent 4; sleep 15; shot battle2
tap 945 900; sleep 6; shot fire
"$ADB" shell pidof $PKG && echo "GAME STILL RUNNING" | tee shots/alive.txt
"$ADB" logcat -d > emulator-logcat.log
grep -E "godot|Godot|FATAL|AndroidRuntime|Ads|admob|AdMob" emulator-logcat.log | tail -600 > emulator-game.log; rm -f emulator-logcat.log
"$ADB" emu kill || true
test -s shots/alive.txt
