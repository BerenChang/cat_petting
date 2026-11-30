# Little Purr / Cat Petting

An iPhone app developed on Windows with Flutter and compiled on cloud Macs,
following the golf_pose_probe app workflow.

## Included in this starter

- Generated iOS, Windows, and web platform projects; Flutter 3.47.7 / Dart 3.13.5.
- Generated photorealistic tabby cat with transparent fur edges.
- A 48 x 72 textured mesh, local stroke deformation, damped spring recovery,
  breathing, tail sway, and subtle contact shading. Image-alpha hit testing keeps
  empty space from responding to strokes. Artwork is fitted without stretching.
- Basic Flutter light-impact haptics on supported phones, with an off switch.
- Lifecycle handling clears touch and pauses animation in the background.
- iPhone only, portrait, iOS 15+, bundle ID `com.beren.catPetting`.
- GitHub Actions unsigned iOS compile check and Codemagic unsigned/signed workflows.

This version replaces the illustrated starter with an original realistic cat texture.
The website's source and assets are not bundled. Individual-hair simulation, a dedicated
directional fur fragment shader, animated hand, purr audio, synchronized Core Haptics,
and photo-based coat personalization remain future work. The three illustrated coat
buttons have been removed in favor of one detailed tabby, rather than recoloring a photo.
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
- `flutter test`: all four tests pass, including repeated rendering with the real asset.
- `flutter build web --no-web-resources-cdn`: passes.
- Browser integration page: all 10 checks pass in Microsoft Edge (Chromium),
  including 60 visible frames, changed pixels under strokes, live mesh deformation,
  transparent-background hit testing, pointer release/cancellation, and no render errors.
- Normal release preview visually inspected and exercised with a mouse stroke.

To rerun the browser integration page independently of the normal app:

```powershell
flutter build web --no-web-resources-cdn -t tool/browser_smoke.dart --output build/browser-check
python -m http.server 8782 --bind 127.0.0.1 --directory build/browser-check
```

Open `http://127.0.0.1:8782` and expect `PASS: 10 browser checks` above the cat.
This separate test build does not change the app's entry point or iOS build.

A Windows pass does not prove the iOS Xcode build works. Cloud iOS compilation, distribution signing, App Store
Connect processing, installation, and physical haptic testing must be verified separately.
No remote repository, Apple app record, signing credentials, or cloud build is created
by generating this source tree.

## Next development milestones

1. Get the unsigned cloud build green, then install this starter through TestFlight.
2. Tune the textured mesh on iPhone; extend directional fur shading and tail articulation.
3. Add purr audio and a native Core Haptics bridge sharing the purr envelope; test on
   iPhone 16 and iPhone 12 mini before tuning visual polish.
4. Add alternate artwork, settings persistence, and later photo-assisted coats.

References:
- https://docs.flutter.dev/platform-integration/ios/setup
- https://docs.codemagic.io/yaml-quick-start/building-a-flutter-app/
- https://docs.codemagic.io/yaml-publishing/app-store-connect/
