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
st() { if ! kill -0 $EMU 2>/dev/null; then echo "$1: EMULATOR DEAD"; elif ADB shell dumpsys window | grep -q "Not Responding"; then echo "$1: NOT RESPONDING"; elif ADB shell dumpsys activity activities | grep ResumedActivity | grep -q $PKG; then echo "$1: game running (crashes so far: $(crashes))"; else echo "$1: GAME CLOSED (crashes so far: $(crashes))"; fi | tee -a result.txt; }
go() { ADB shell monkey -p $PKG -c android.intent.category.LAUNCHER 1; }
tap() { ADB shell input tap $((24*$1/10)) $((108*$2/100)); }
net() { ADB shell svc wifi $1; ADB shell svc data $1; sleep 6; echo "internet $1: $(ADB shell ping -c1 -W3 8.8.8.8 2>&1 | grep -c '1 received')" | tee -a result.txt; }
save() { ADB shell am force-stop $PKG; printf '[save]\n\ncoins=1200\ndiamonds=6\nlevel=%s\nwins=1\nseen=true\ngift_day="%s"\n' "$1" "$(ADB shell date +%Y-%m-%d | tr -d '\r')" > save.cfg; ADB push save.cfg /data/local/tmp/save.cfg; ADB shell "run-as $PKG sh -c 'cat /data/local/tmp/save.cfg > files/tank_game_save.cfg'"; }
# the app has to be opened once so its folder exists
if [ "$T" != offfirst ]; then [ "$T" = slow ] || net disable; go; sleep 25; ADB shell am force-stop $PKG; sleep 2; save 2; fi
case "$T" in
  offmission) for n in 1 2 3; do go; sleep 26; st "try $n: home page, internet off"; shot h$n; tap 190 560; sleep 6; shot b$n; st "try $n: briefing"; tap 640 760; sleep 4; st "try $n: 4 s after START"; shot s$n; sleep 22; st "try $n: battle"; shot w$n; done ;;
  offblue) go; sleep 26; st "home page, internet off"; tap 453 568; sleep 5; shot p1; st "1 VS 1 page"; tap 640 700; sleep 5; shot p2; st "after Bluetooth HOST"; sleep 10; shot p3; st "10 s later" ;;
  offshop) go; sleep 26; st "home page, internet off"; tap 296 874; sleep 5; shot q1; st "shop"; for x in 200 420 640 860; do for y in 420 620 780; do tap $x $y; sleep 2; done; st "shop taps x=$x"; done; shot q2 ;;
  onoff) net enable; go; sleep 45; shot o1; st "home page, internet on"; tap 60 60; sleep 3; tap 975 57; sleep 5; net disable; sleep 40; shot o2; st "internet off for 40 s"; tap 190 560; sleep 6; tap 640 760; sleep 5; shot o3; st "START without internet"; tap 60 60; tap 975 57; sleep 25; shot o4; st "battle without internet"; sleep 60; st "one minute later" ;;
  slow) go; for i in 1 2 3 4 5 6 7 8; do sleep 5; st "slow internet, $((i*5)) s"; done; shot l1; tap 190 560; sleep 6; shot l2; tap 640 760; sleep 5; shot l3; st "START on slow internet"; sleep 25; shot l4; st "battle on slow internet" ;;
  offfirst) net disable; go; sleep 45; shot f1; st "first launch, internet off"; for r in 1 2 3 4; do tap 953 900; sleep 28; st "shot $r"; done; shot f2; sleep 60; shot f3; st "3 minutes in mission 1" ;;
esac
grep -A45 -E "FATAL EXCEPTION|Fatal signal" live.log | cut -c1-260 | head -220 > crash.log; tail -c 3000000 live.log | grep -E " godot|FATAL|AndroidRuntime|DEBUG  |ANR|lowmemory" | tail -250 > game.log; tail -40 emulator.log > emu.log; [ -f result.txt ]
