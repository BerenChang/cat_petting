# Little Purr / Cat Petting

An iPhone app developed on Windows with Flutter and compiled on cloud Macs,
following the golf_pose_probe app workflow.

## Version 0.7

Gentle contact now settles the cat from attentive to relaxed to sleepy. Breathing,
purr loudness and tactile purr share one slow rhythm; ear/tail activity becomes
quieter as the cat relaxes. Nuzzle invitations have varied timing and pauses.
Settings offers Midnight (gentle black cat) and Mist (curious silver tabby), plus
Warm Home and Sage Linen backgrounds. All choices persist, with migration from
the original four preferences. Settings pauses the underlying scene, and changing
cats cancels contact and invalidates stale image loads.

The implementation was completed in stages, passing each test/analysis gate
before the next: moods (34 tests), responsive purring (37), performance (40),
personalization (45). The full device calibration, energy and anonymous beta
session protocol is in [docs/DEVICE_BETA_CHECK.md](docs/DEVICE_BETA_CHECK.md).
Those physical/human checks remain pending.

## Included

- Generated iOS, Windows, and web platform projects; Flutter 3.47.7 / Dart 3.13.5.
- Two photorealistic overhead cats with transparent fur edges and individual anatomy/temperament.
- Warm home and sage linen backgrounds, generated separately from the cats.
- Independent randomly timed ear flicks and occasional tail swishes with quiet
  pauses. Ear bases and tail root stay attached; idle motion respects Reduce Motion.
  Touches map through the deformed mesh so moving fur remains pettable.
- A 48 x 72 textured mesh, local stroke deformation, damped spring recovery,
  breathing, tail sway, and subtle contact shading. Image-alpha hit testing keeps
  empty space from responding to strokes. Artwork is fitted without stretching.
- Layered Core Haptics feedback on supported iPhones: soft contact, speed-driven
  fur grain, resting purr, regional textures and animation-synced nuzzling,
  with an off switch. No repeating impact taps. It stops on release, cancellation,
  leaving the cat, disabling feedback, or app inactivity/backgrounding.
- Three real purr mixes from public-domain cat recordings, layered with recorded
  breath texture and bundled offline, looping during contact with
  soft fades and an independent sound switch. iPhone Silent Mode is respected;
  audio mixes with other apps and stops when the app becomes inactive.
- Wider tail swishes and location-specific ear/tail reactions, with stronger
  against-coat drag and raised fur that a with-coat stroke smooths down.
- Compact icon-only sound/vibration/settings controls above a full-height cat scene.
  Settings remember sound, vibration, volume, strength, cat and background on the device.
  No decorative copy, card, footer controls, or drawn drop shadow. Transparent
  image margins are excluded from layout while the original texture is preserved.
- Lifecycle handling clears touch and pauses animation in the background.
- iPhone only, portrait, iOS 15+, bundle ID `com.beren.catPetting`.
- GitHub Actions unsigned iOS compile check and Codemagic unsigned/signed workflows.

This version extends the realistic cat scene with two original overhead coat textures.
The website's source and assets are not bundled. Individual-hair simulation, a dedicated
directional fur fragment shader, animated hand, waveform-level audio/haptic synchronization,
and photo-based coat personalization remain future work. Companion/background
choices live in settings, keeping the main petting scene uncluttered.
Artwork provenance and generation prompt: `assets/cats/README.md`.

## 1. Preview and develop on Windows

Flutter is already installed at `C:\src\flutter` on this computer.
In PowerShell:

```powershell
cd 'C:\Users\ROG\Documents\ChatGPT\cat petting app'
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Drag over the cat to test interaction. Press `r` in the terminal to hot reload.
For the native desktop preview use `flutter run -d windows`; this needs the
Visual Studio Desktop development with C++ workload. Browser preview does not.
Haptics require a physical supported phone; browser/desktop preview cannot validate them.
Windows cannot run Xcode or the local iOS simulator, or compile an iOS IPA locally.

## 2. Put the project on GitHub

Create an empty repository called `cat_petting` in your GitHub account (no generated README).
This folder already has a Git repository. From this folder:

```powershell
git add .
git status --short
git commit -m "Create cat petting Flutter starter and iOS build workflows"
git branch -M main
git remote add origin https://github.com/YOUR_ACCOUNT/cat_petting.git
git push -u origin main
```

Replace YOUR_ACCOUNT. If origin already exists, inspect `git remote -v` before changing it.
If Git reports dubious ownership, and this is your own project folder, run:

```powershell
git config --global --add safe.directory 'C:/Users/ROG/Documents/ChatGPT/cat petting app'
```

Never commit signing private keys or certificates. The ignore file excludes common signing formats.

## 3. Check iOS compilation first

A push to main triggers GitHub Actions -> iOS compile check (unsigned).
Wait for analyze, tests, and iOS compilation to pass. The workflow saves an unsigned
Runner.app plus its compile log. An unsigned app cannot be installed on an iPhone.
Alternatively connect this repository to Codemagic, choose codemagic.yaml, and run
`ios-unsigned`. Neither unsigned check needs Apple signing credentials.

## 4. Install on iPhone through Codemagic and TestFlight

Use the same Apple Developer team and Codemagic account as the golf app.
This route needs an active paid Apple Developer Program membership.

1. In Apple Developer -> Certificates, Identifiers & Profiles, register an explicit
   App ID `com.beren.catPetting`. Confirm that the ID is available to your team.
2. In App Store Connect -> My Apps, create a new iOS app using that ID.
   Suggested display name: Little Purr (subject to availability); SKU: cat-petting-001.
3. Add the new GitHub repository as a separate app in Codemagic. Select configuration
   from `codemagic.yaml` and branch main.
4. In Codemagic team integrations, reuse the existing `golf-probe-key` App Store Connect
   integration if it has access to this app and team. Otherwise add a suitable integration
   and change `integrations.app_store_connect` in codemagic.yaml to its exact name.
   Do not paste the .p8 key into this repository or chat.
5. In Codemagic code signing identities, fetch/create an App Store distribution profile
   for `com.beren.catPetting`. An existing Apple Distribution certificate can be reused
   for the same team. The golf app's provisioning profile cannot be reused for a different
   bundle ID. The API key does not replace the signing certificate/profile.
6. Run `ios-testflight`. It creates a signed IPA and uploads it to App Store Connect.
   `submit_to_testflight: false` means it does not request external beta review;
   it still uploads the build. It does not submit the app for public App Store review.
7. After Apple processes the build, complete any export-compliance questions accurately,
   add yourself to an internal TestFlight group, and assign the build to the group.
8. On iPhone, open Apple's TestFlight app, sign in with your tester account, and install.

BUILD_NUMBER supplies the iOS build number. Increase Codemagic's next build number if
Apple says the number was used. After source changes, push and rerun the signed workflow.
If a build fails, share the failed step's complete log, with secrets removed.

The workflow keeps the golf app fixes: unsigned config generation before applying
profiles, and iPhone-only targeting to avoid the previous iPad orientation rejection.

## Validation status

The realistic renderer's image lifetime bug is fixed. The scene now retains its
ImageShader; CanvasKit gets a separate image handle so shader disposal cannot
invalidate the source texture. Verified after the fix:

- `flutter analyze`: no issues.
- `flutter test`: all 45 tests pass. Checks include repeated rendering with the real assets
  and continuous-haptic command ordering, held contact, toggle, cancellation,
  backgrounding, and disposal checks using a mocked iOS channel.
- Motion tests cover independent timing, bounded gestures, quiet pauses,
  attached anatomy, reduced-motion stability, and inverse mesh touch mapping.
- Audio tests cover delayed loading followed by release, fade cancellation, held
  contact without duplicate players, sound toggles, and immediate background silence.
- Settings tests cover persisted snapshots, rapid slider writes, a slow initial
  read racing a toggle, small-screen panel layout, level propagation and optional
  haptics. Native command tests verify strength changes do not restart contact.
- Real browser audio test passed: WAV decoding, playback beyond a full loop,
  fade to zero, pause, restart, and immediate stop.
- `flutter build web --no-web-resources-cdn`: passes.
- Browser integration page: all 13 checks pass in the in-app browser,
  including 60 visible frames, changed pixels under strokes, live mesh deformation,
  transparent-background hit testing, pointer release/cancellation, held-contact
  nuzzling, both companions' anatomy/touch mapping, and no render errors.
- Version 0.7 release preview visually inspected, stroked with a mouse, switched
  to Mist/Sage Linen and reloaded to verify both persisted choices. No browser
  console warnings/errors during the check.
- Real browser audio check passes decoding, playback beyond a full loop,
  expression updates, fade-out, restart and immediate stop.
- Volume changed in the actual browser settings panel and restored after a reload.

To rerun the browser integration page independently of the normal app:

```powershell
flutter build web --no-web-resources-cdn -t tool/browser_smoke.dart --output build/browser-check
python -m http.server 8782 --bind 127.0.0.1 --directory build/browser-check
```

Open `http://127.0.0.1:8782` and expect `PASS: 13 browser checks` above the cat.
This separate test build does not change the app's entry point or iOS build.

A Windows pass does not prove the iOS Xcode build works. Cloud iOS compilation, distribution signing, App Store
Connect processing, installation, and physical haptic testing must be verified separately.
No remote repository, Apple app record, signing credentials, or cloud build is created
by generating this source tree.

## Version 0.6.0 device check

This update replaces the front-facing artwork with a strict overhead black cat and
replaces periodic impact feedback with native Core Haptics. On an iPhone with
haptic hardware, one continuous event loops in the native player throughout
contact, with live intensity and sharpness modulation. It does not restart on every
pointer move. Core Haptics caps one continuous event at 30 seconds; the advanced
player handles looping for longer touches.

After pushing the source, let the unsigned iOS compile check pass, then run
Codemagic `ios-testflight` and install version 0.6.0 through TestFlight. No new App ID,
certificate, provisioning profile, or capability is needed for this update.

On iPhone: hold the cat for at least 35 seconds to check the native loop, stroke
slowly, lift your finger, move onto empty space, disable feedback, and background
the app. The purr should persist during contact and all feedback should stop on each exit.
Returning to the app should leave vibration stopped until fresh contact.
Physical vibration and the Swift/Xcode build cannot be verified on Windows.

Watch the resting cat for 20-30 seconds to see independent ear twitches and tail
swishes with varied pauses. Stroke the body and moving tail to verify contact
alignment. Enable iPhone Reduce Motion to freeze idle deformation while retaining
direct petting interaction. The drawn drop shadow remains removed.

The generated home background and its final prompt are recorded in
`assets/backgrounds/README.md`.

Purring plays from one of three bundled 15.55-second real recording mixes, with a smooth 700 ms
fade-in and 1800 ms fade-out. Touching again during fade-out smoothly brings the
same loop back up from its current volume. A normal finger release does not mute
the audio immediately; switching sound off, backgrounding, and disposal still do.
The speaker and vibration icons at the top toggle independently. Check sound and vibration
together on iPhone, then mute each independently. Silent Mode silences the purr;
it does not disable haptic feedback. Locking/backgrounding stops both effects.

Open the top settings icon to adjust volume and vibration strength. Both switches
remain independent, and all four preferences survive app restart. Turning either
effect off stops it immediately; changing a level never starts an inactive effect.
Native strength updates the continuous player's intensity without restarting it.
Pet head-to-tail then tail-to-head: the second direction lifts/darkens the coat
and drags more strongly; a following head-to-tail stroke smooths it again.
Head strokes twitch the nearer ear, back strokes produce a gentle tail response,
and strokes near the tail produce a larger swish, with a cooldown between reactions.
Audio sources and reproducible preparation are recorded in `assets/audio/README.md`.

## Layered touch feedback

The touch mix is `strength × clamp(purr + contact + fur friction + nuzzle, 0, .82)`.
All layers modulate one native player; moving a finger never restarts it.

| Interaction | Feedback |
| --- | --- |
| First contact | A soft 180 ms rounded envelope over the quiet purr. |
| Sliding | Actual screen distance divided by elapsed pointer time and fitted cat height drives grain intensity, texture rate and sharpness. Against-coat strokes add resistance. |
| Holding still | Friction fades away within 160 ms without requiring a new pointer event; only the low-sharpness purr remains between nuzzle gestures. Tiny input jitter stays quiet. |
| Different regions | Head is velvety, neck soft, back denser, flanks lighter, tail more textured. Regional parameters blend rather than jump. Resting purr stays the same across regions. |
| Cat nuzzling | After a few seconds of calm upper-body contact, head/shoulders lean toward the touched side in two gentle presses. Invitation timing, gesture duration and pauses vary with the companion and comfort. Each pressure peak uses the same envelope as the animation. |

Fast strokes, tail-only contact and Reduce Motion suppress nuzzling. With Reduce
Motion, direct petting and its tactile feedback remain available. Release, leaving
the opaque cat, cancellation, a hidden scene, disabling vibration and backgrounding
stop feedback; returning from the background requires fresh contact. Re-entry
clears old velocity so moving across empty space cannot create a friction burst.
Volume and vibration strength still work independently and persist on device.

`lib/petting_feedback.dart` owns the mix and shared nuzzle envelope; the existing
textured mesh reads that envelope before drawing. The iOS bridge applies live
intensity/sharpness to the retained player, following Apple's
[continuous haptic parameter guidance](https://developer.apple.com/documentation/corehaptics/updating-continuous-and-transient-haptic-parameters-in-real-time).
Texture updates run at most 30 times per second and coalesce behind a slow native
channel, preserving prompt start/stop ordering instead of queuing old strokes.
Audio, breathing and tactile purr share a slow breathing envelope; comfort gently
increases the audio gain without restarting the recording. This is a tactile
approximation, not synchronization to individual cycles of the recorded audio
waveform. Browser/desktop previews cannot reproduce iPhone haptics.

Static fur/anatomy weights are cached, strokes update only nearby vertices, and
settled springs stop integrating. The scene targets 60 fps during touch and 30 fps
at idle; settled Reduce Motion scenes stop ticking. A host CPU benchmark and its
limits are recorded in the device checklist. Run it with
`flutter test tool/mesh_benchmark_test.dart --reporter expanded`.

Device acceptance: compare slow/fast and with/against-coat strokes, repeat them on
head/neck/back/flanks/tail, then hold still and feel friction disappear. Hold the
upper body to see and feel two matching nuzzle presses. Check Reduce Motion,
strength zero, vibration off, release/cancel, moving into transparent space and
background/foreground. Keep contact for 35 seconds to cross the native loop.
Swift/Xcode compilation and actual tactile tuning still require a Mac build and
a supported physical iPhone; Windows tests cannot verify those.

To verify the actual browser audio backend separately:

```powershell
flutter build web --no-web-resources-cdn -t tool/audio_smoke.dart --output build/audio-check
python -m http.server 8783 --bind 127.0.0.1 --directory build/audio-check
```

Open `http://127.0.0.1:8783`, click Run audio check, and expect a PASS message after
one full loop, fade-out, restart, and immediate stop. The normal app entry point
and the iOS release build remain `lib/main.dart`.

## Next development milestones

1. Compile/install version 0.7 through the existing Mac/TestFlight workflows.
2. Complete physical comfort, 35-second haptic loop and 15-minute energy checks.
3. Run the 3–5-person beta session and fix observed comfort/discovery issues.
4. Tune defaults from those results before adding more coats or scenery.

References:
- https://docs.flutter.dev/platform-integration/ios/setup
- https://docs.codemagic.io/yaml-quick-start/building-a-flutter-app/
- https://docs.codemagic.io/yaml-publishing/app-store-connect/
