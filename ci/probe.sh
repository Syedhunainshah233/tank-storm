#!/bin/bash
# Test only: what happens without internet. Never opens the online 1 VS 1 page's search. Google sample ad units.
PKG=com.syedtechdevelopers.tankstorm; SDK="$ANDROID_HOME"; IMG="system-images;android-34;google_apis;x86_64"
mkdir -p shots "$HOME/.android/avd"; export ANDROID_USER_HOME="$HOME/.android" ANDROID_AVD_HOME="$HOME/.android/avd"
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules
sudo udevadm control --reload-rules; sudo udevadm trigger --name-match=kvm
yes | "$SDK/cmdline-tools/latest/bin/sdkmanager" emulator "$IMG" > /dev/null
echo no | "$SDK/cmdline-tools/latest/bin/avdmanager" create avd -f -n t -k "$IMG" -d pixel_6
A="$SDK/platform-tools/adb"; ADB() { timeout 60 "$A" "$@"; }
(cd android/build 2>/dev/null && ./gradlew --stop) || true
SLOW=""; [ "$T" = slow ] && SLOW="-netdelay 9000:12000 -netspeed 60"
"$SDK/emulator/emulator" -avd t -no-window -no-audio -no-boot-anim -no-snapshot -gpu $GPU -memory 3072 -cores 4 $SLOW > emulator.log 2>&1 & EMU=$!
timeout 300 "$A" wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done'; sleep 15
ADB shell settings put global window_animation_scale 0; ADB shell settings put secure immersive_mode_confirmations confirmed
ADB logcat -G 16M; ADB logcat -c; "$A" logcat > live.log 2>&1 &
ADB install -r test/T.apk
shot() { ADB exec-out screencap -p > shots/$1.png; [ -s shots/$1.png ] || rm -f shots/$1.png; }
crashes() { grep -c "FATAL EXCEPTION" live.log; }
top() { ADB shell dumpsys activity activities | grep -m1 -E "topResumedActivity|ResumedActivity" | sed 's/.* u0 //; s/ t[0-9]*.*//'; }
st() { kill -0 $EMU 2>/dev/null || { echo "$1: EMULATOR DEAD" | tee -a result.txt; return; }; echo "$1: $(top) | crashes $(crashes) | $(ADB shell dumpsys window | grep -c 'Not Responding') not-responding | net $(ADB shell dumpsys connectivity | grep -m1 'Active default network')" | tee -a result.txt; }
go() { ADB shell monkey -p $PKG -c android.intent.category.LAUNCHER 1; }
tap() { ADB shell input tap $((24*$1/10)) $((108*$2/100)); }
net() { ADB shell svc wifi $1; ADB shell svc data $1; sleep 6; echo "--- internet $1" | tee -a result.txt; }
save() { ADB shell am force-stop $PKG; printf '[save]\n\ncoins=1200\ndiamonds=6\nlevel=%s\nwins=1\nseen=true\ngift_day="%s"\n' "$1" "$(ADB shell date +%Y-%m-%d | tr -d '\r')" > save.cfg; ADB push save.cfg /data/local/tmp/save.cfg; ADB shell "run-as $PKG sh -c 'cat /data/local/tmp/save.cfg > files/tank_game_save.cfg'"; }
# the app has to be opened once so its folder exists; HOME makes the game save itself
if [ "$T" != firstoff ]; then net disable; go; sleep 25; ADB shell am force-stop $PKG; sleep 2; save 2; go; sleep 24; ADB shell input keyevent 3; sleep 3; fi
again() { ADB shell am force-stop $PKG; sleep 2; go; sleep 24; }
case "$T" in
  start3) for n in 1 2 3; do again; shot a$n; st "try $n: home"; tap 217 560; sleep 5; tap 640 760; sleep 4; st "try $n: START dabaya"; shot b$n; sleep 6; ADB shell input keyevent 4; done ;;
  host) again; tap 415 560; sleep 5; shot a1; st "1 VS 1 page"; tap 620 785; sleep 5; shot a2; st "HOST dabaya"; again; tap 415 560; sleep 5; tap 795 785; sleep 5; shot a3; st "JOIN dabaya" ;;
  watch) again; tap 337 866; sleep 5; shot a1; st "shop"; tap 286 333; sleep 5; shot a2; st "WATCH dabaya" ;;
  daily) net enable; again; sleep 20; net disable; again; tap 429 866; sleep 5; shot a1; st "daily"; tap 415 560; sleep 3; shot a2; tap 217 560; sleep 5; shot a3; tap 480 760; sleep 4; shot a4; st "briefing ka ad button"; ;;
  onoff) net enable; again; sleep 25; shot a1; st "home, net on"; net disable; sleep 30; shot a2; st "net band 36 s"; tap 217 560; sleep 5; shot a3; tap 640 760; sleep 6; shot a4; st "START"; sleep 8; tap 975 57; sleep 3; shot a5; st "ad band"; sleep 25; shot a6; st "battle"; for r in 1 2 3; do tap 953 900; sleep 28; st "shot $r"; done; shot a7 ;;
  slow) net enable; again; for i in 1 2 3 4 5 6 7 8; do sleep 5; st "slow net $((24+i*5)) s"; done; shot a1; tap 217 560; sleep 5; tap 640 760; sleep 5; shot a2; st "START" ;;
  slowads) net enable; ADB root; sleep 6; "$A" wait-for-device; ADB shell iptables -I OUTPUT -p tcp --dport 443 -m string --string fundingchoices --algo bm -j DROP 2>&1 | tee -a result.txt; ADB shell ip6tables -I OUTPUT -p tcp --dport 443 -m string --string fundingchoices --algo bm -j DROP; ADB shell iptables -I OUTPUT -p udp --dport 443 -j DROP
    ADB shell am force-stop $PKG; go; for i in 1 2 3 4 5 6 7; do sleep 3; st "$((i*3)) s"; shot k$i; done; tap 217 560; sleep 3; shot a2; tap 640 760; sleep 4; shot a3; st "START (Google ki ijazat wali jaanch slow)"; sleep 10; shot a4; st "10 s baad" ;;
  firstoff) net disable; go; sleep 45; shot a1; st "pehli dafa, net band"; for r in 1 2 3 4 5 6; do tap 953 900; sleep 28; st "shot $r"; done; shot a2 ;;
esac
grep -A45 -E "FATAL EXCEPTION|Fatal signal" live.log | cut -c1-260 | head -220 > crash.log; grep -E "FATAL|has died|Killing|ANR in|Force finishing|am_crash|Fatal signal|WIN DEATH|Force stopping" live.log | cut -c1-240 > game.log; gzip -kf live.log; tail -40 emulator.log > emu.log; [ -f result.txt ]
