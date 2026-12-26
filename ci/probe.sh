#!/bin/bash
# one emulator, one build: first launch (no ads), three shots, then the Tiger entrance
PKG=com.syedtechdevelopers.tankstorm; SDK="$ANDROID_HOME"; IMG="system-images;android-34;google_apis;x86_64"
mkdir -p shots "$HOME/.android/avd"; export ANDROID_USER_HOME="$HOME/.android" ANDROID_AVD_HOME="$HOME/.android/avd"
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules
sudo udevadm control --reload-rules; sudo udevadm trigger --name-match=kvm
yes | "$SDK/cmdline-tools/latest/bin/sdkmanager" emulator "$IMG" > /dev/null
echo no | "$SDK/cmdline-tools/latest/bin/avdmanager" create avd -f -n t -k "$IMG" -d pixel_6
A="$SDK/platform-tools/adb"; ADB() { timeout 60 "$A" "$@"; }
(cd android/build 2>/dev/null && ./gradlew --stop) || true
"$SDK/emulator/emulator" -avd t -no-window -no-audio -no-boot-anim -no-snapshot -gpu $GPU -memory 3072 -cores 4 > emulator.log 2>&1 & EMU=$!
timeout 300 "$A" wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done'; sleep 15
ADB shell settings put global window_animation_scale 0; ADB shell settings put secure immersive_mode_confirmations confirmed
ADB logcat -G 16M; ADB logcat -c; ADB shell setprop log.tag.ActivityTaskManager DEBUG; "$A" logcat > live.log 2>&1 &
ADB install -r test/T.apk
shot() { ADB exec-out screencap -p > shots/$1.png; [ -s shots/$1.png ] || rm -f shots/$1.png; }
st() { if ! kill -0 $EMU 2>/dev/null; then echo "$1: EMULATOR DEAD"; elif ADB shell dumpsys window | grep -q "Not Responding"; then echo "$1: NOT RESPONDING"; elif ADB shell dumpsys activity activities | grep ResumedActivity | grep -q $PKG; then echo "$1: game running"; else echo "$1: OTHER SCREEN"; fi | tee -a result.txt; }
go() { ADB shell monkey -p $PKG -c android.intent.category.LAUNCHER 1; }
tap() { ADB shell input tap $((24*$1/10)) $((108*$2/100)); }
go; sleep 45; st "FIRST"; for i in 1 2 3; do st "launch $i" | grep -q "game running" && break; go; sleep 45; done; sleep 15; shot a; st "mission 1"
ADB shell input swipe 1300 600 1450 480 600; sleep 2
for r in 1 2; do tap 953 900; sleep 4; shot f${r}a; sleep 6; shot f${r}b; st "shot $r"; sleep 22; done
if [ -n "$TIGER" ]; then
  ADB shell am force-stop $PKG; printf '[save]\n\ncoins=0\nlevel=10\nseen=false\n' > save.cfg
  ADB push save.cfg /data/local/tmp/save.cfg; ADB shell "run-as $PKG sh -c 'cat /data/local/tmp/save.cfg > files/tank_game_save.cfg'"
  go; sleep 14; for i in 01 02 03 04 05 06 07 08 09 10 11 12 13 14; do shot t$i; sleep 1; done; sleep 20; shot t_end; st "tiger"
fi
grep -E "onfig|Relaunch|relaunch|GodotActivity|V Godot " live.log | grep -v "GMA\|Gradle" | head -400 > cfg.log; tail -c 3000000 live.log | grep -E " godot|FATAL|DEBUG  |ANR|lowmemory|HostConnection|EGL_emul" | tail -300 > game.log; tail -60 emulator.log > emu.log; [ -f result.txt ]
