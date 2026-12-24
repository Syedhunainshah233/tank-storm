# Tank Storm

2D artillery tank game for Android, made with Godot 4.8 (GL Compatibility).
10 tanks with their own rockets, 5 upgrade slots with 5 parts each, two-tank fights, 20 enemy bases with soldiers, airstrikes and parachute drops.

- **Download the APK:** [latest release](https://github.com/Syedhunainshah233/tank-storm/releases/tag/latest) → `TankStorm.apk`
- App page: https://syedhunainshah233.github.io/tank-storm/
- Package: `com.syedtechdevelopers.tankstorm`

## How the APK is built
Every push to `main` runs `.github/workflows/android.yml`. It imports the project with Godot, builds the APK with Google AdMob and Unity Ads mediation, tries it in an Android emulator and puts it in the `latest` release. The log is in the `build-log` branch.

Without signing secrets the APK is signed with the public test key in `ci/`, which is fine for testing but not for Google Play.
For Google Play add these repository secrets (Settings → Secrets and variables → Actions); the build then also makes `TankStorm.aab`:
`TANK_KEYSTORE_BASE64`, `TANK_KEY_ALIAS`, `TANK_KEYSTORE_PASSWORD`. Never commit the private keystore.

## Run it on a PC
Import `project.godot` in Godot 4.8 and press F5. On a PC ads are shown as "TEST AD".

`FLOW.md` explains the game flow and the scripts (Roman Urdu). `CREDITS.md` lists the sound authors.

© 2026 SyedTechdevelopers
