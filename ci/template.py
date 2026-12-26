"""Phone ki setting badle (SIM ka network, HDR rang) to Android game ki screen dobara na banaye, warna Godot band ho jata hai.
Usage: template.py android_source.zip"""
import re, shutil, sys, zipfile
src = sys.argv[1]; out = src + ".new"; done = 0
with zipfile.ZipFile(src) as a, zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as b:
    for i in a.infolist():
        d = a.read(i)
        if i.filename.endswith("AndroidManifest.xml") and b"configChanges" in d:
            t = d.decode()
            m = re.search(r'android:configChanges="([^"]*)"', t)
            have = m[1].split("|")
            have += [x for x in ("mcc", "mnc", "touchscreen", "colorMode", "grammaticalGender") if x not in have]
            d = (t[:m.start()] + 'android:configChanges="%s"' % "|".join(have) + t[m.end():]).encode(); done += 1; print(i.filename, have)
        b.writestr(i, d)
assert done, "configChanges not found"
shutil.move(out, src)
