# Little Purr 0.7 device and beta check

Prepared 2026-12-02. These are unexecuted physical-device and human checks.
Automated tests, browser previews and the host CPU benchmark cannot establish
the iPhone's perceived touch quality, energy use, warmth or usability.

## Priority and completed implementation gates

| Order | Change | Gate before continuing |
| --- | --- | --- |
| 1 | Attentive, relaxed and sleepy moods; shared breathing clock; varied nuzzling | 34 tests and clean analysis passed |
| 2 | Comfort/breathing modulates the existing recorded purr and tactile purr | 37 tests and clean analysis passed |
| 3 | Cached geometry and anatomy, bounded local strokes, sleeping springs, 30 fps idle and Reduce Motion rest | 40 tests and clean analysis passed |
| 4 | Midnight/Mist companions, individual anatomy/temperament, two backgrounds and migrated preferences | 45 tests and clean analysis passed |
| 5 | Release browser checks and this physical/beta protocol | Browser results are recorded in README; physical/human results remain pending |

## Build and install

Use the existing unsigned iOS workflow first, then the existing signed Codemagic
workflow to install version 0.7.0 through TestFlight. The project remains iPhone
only, iOS 15+, with the same App ID. The signed workflow supplies BUILD_NUMBER;
choose an unused number in Codemagic. No build or upload has been triggered by
creating this checklist. Windows cannot execute Xcode or validate signing.

## Physical touch calibration

Use the oldest supported phone available and one newer phone. Record device,
iOS version, app/build version, Silent Mode and strength for each session.

1. Begin with the default 50% strength. Compare first contact, still contact,
   slow/fast strokes and with/against-coat strokes. Head should feel softer than
   back/tail; changing regions should feel smooth. Repeat at 25%, 75% and zero.
2. Stop sliding while keeping contact. Friction should disappear in about
   160 ms, leaving a soft purr between explicit nuzzle gestures. Hold for at
   least 35 seconds to cross the native loop boundary.
3. Hold or gently stroke the upper body. Watch the two nuzzle presses and feel
   their peaks together. Repeat with Mist: slightly more active, lighter coat
   grip and earlier invitations. Fast strokes and tail contact suppress nuzzling.
4. Listen with sound enabled. A calm session should gradually become fuller;
   breathing should visually match the slow sound/tactile envelope. The original
   recording's individual purr cycles are not sample-synchronized with haptics.
5. Release, move onto transparent space, cancel a gesture, open settings, switch
   cats, mute vibration and lock/background the phone. Haptics must stop. Normal
   release lets sound fade; mute/background/settings stop it promptly. Returning
   from the background or closing settings must not resume an old touch.
6. Repeat with Silent Mode, sound off, vibration off and Reduce Motion. Each
   option works independently. Reduce Motion freezes autonomous motion and
   nuzzling while direct strokes and the optional purr remain usable.

Record comfort, realism and fatigue separately on a 1–5 scale after two minutes
and after ten minutes. Change default amplitudes only after comparing these
observations. Keep each change small and repeat the same sequence on both phones.

## Sustained performance and energy

On a Mac with a connected iPhone, run `flutter run --profile` and inspect Flutter
DevTools. Use a release/TestFlight build for the normal-use comfort session.

Run 15 minutes: five minutes idle, five minutes mixed stroking/held contact, five
minutes switching cats/settings and returning to idle. Note frame timing,
memory, battery level, thermal state/warmth and whether Low Power Mode is on.
Keep brightness and background apps consistent when comparing builds. Check:

- Direct touch aims for 60 fps; the intentional idle cap is 30 fps.
- No obvious hitches during normal strokes after texture loading.
- Memory should settle after switching cats 20 times, without steady growth.
- Backgrounded and settled Reduce Motion scenes should stop animation work.
- No sustained uncomfortable warmth or increasing touch/audio latency.

Host CPU benchmark, measured in a Flutter test process on this Windows computer:

| Workload, 600 measured frames after warmup | Before median / p95 | After median / p95 |
| --- | --- | --- |
| Idle mesh | 432 / 825 microseconds | 116 / 306 microseconds |
| Stroking mesh and inverse hit test | 718 / 1276 microseconds | 423 / 825 microseconds |

Reproduce with `flutter test tool/mesh_benchmark_test.dart --reporter expanded`.
These results compare CPU work on one host, not iPhone frame rates or battery life.

## Small usability session

Recruit 3–5 people who have not seen the app; use anonymous participant IDs.
No recruitment messages, recordings, uploads or analytics are created by the app.
Ask before any optional recording and keep only the notes needed for this test.

First say only: “Spend a moment with this cat.” Observe whether they begin
stroking in 15 seconds. Then ask them to:

1. Compare gentle strokes and holding still. Describe what changed.
2. Explore a few areas and notice the cat's response without naming nuzzling.
3. Find sound/vibration controls, then choose another cat and favorite spot.
4. Close/reopen the app and check their choices are remembered.
5. Spend two quiet minutes with their preferred setup.

Ask: “What felt most like a cat?”, “What felt artificial or tiring?”, “What was
hard to discover?”, and “Would you choose this for a quiet break?” Record actions
and observations before suggesting fixes. Include one large-text user and, when
available, a VoiceOver user; record any inaccessible actions as open issues.

| Participant | Phone/build | Started petting <15s | Found controls | Noticed nuzzle | Comfort 1–5 | Issue/quote |
| --- | --- | --- | --- | --- | --- | --- |
| P01 | Pending | | | | | |
| P02 | Pending | | | | | |
| P03 | Pending | | | | | |

Prioritize failures that stop petting, cause discomfort or lose preferences.
Repeat those checks after fixing them before adding more companions or scenery.

## Result record

Physical iPhone calibration: **pending**. Mac/Xcode 0.7 compile/signing: **pending**.
Sustained device energy/thermal run: **pending**. Human sessions: **pending**.

Record the device/build, observed result and any follow-up issue here after each
session. Do not mark these checks passed based solely on browser or unit tests.
