# iOS release: steps on the Mac

The code is already prepared for iPhone (app ID `com.watermelon.lifeflow`,
iPhone only, portrait, no Android/Google Play text, no promo codes, Terms and
Privacy links on the paywall, new icon, privacy file, Podfile).

Commands go in the Mac's **Terminal** app. Lines starting with `#` are notes.

## 1. One-time setup (about 30 min, Xcode already installed)

```bash
# Xcode command-line setup and licence
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
sudo xcodebuild -license accept
sudo xcodebuild -runFirstLaunch
xcodebuild -downloadPlatform iOS        # the iPhone simulator, several GB

# Homebrew (follow the "Next steps" lines it prints at the end)
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# CocoaPods and GitHub login
brew install cocoapods gh
gh auth login                            # choose GitHub.com → HTTPS → browser

# Flutter, the same version as on Windows (3.44.0)
git clone https://github.com/flutter/flutter.git -b 3.44.0 ~/flutter
echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
flutter doctor                           # Xcode and CocoaPods should be ✓
```

## 2. Get the code and run it on the simulator (no Apple account needed)

```bash
gh repo clone jrr-ddp/lifeflow -- -b feature/phase2
cd lifeflow
flutter pub get
cd ios && pod install --repo-update && cd ..
open -a Simulator                        # pick iPhone 17 Pro Max (File → Open Simulator)
flutter run
```

Test: welcome setup, PIN, Face ID (Simulator menu → Features → Face ID →
Enrolled), add expense/income, accounts and transfer, bills (mark paid),
tasks with a reminder (Test Notifications in Settings), services, backup
export and restore, voice input, Settings, Help, About, and the paywall
(plans show only after the RevenueCat iOS key is in).

Later code changes: `git pull`, then `flutter run` again.

## 3. Screenshots for the App Store

On the **iPhone 17 Pro Max** (6.9") simulator, with sample data, press
**Cmd + S**. Pictures go to the Desktop at 1320 × 2868. Take 3 to 10.
Only this one size is required.

## 4. Signing (needs the Apple Developer account)

```bash
open ios/Runner.xcworkspace              # the .xcworkspace, not .xcodeproj
```

1. Xcode → Settings → Accounts → **+** → Apple ID → sign in with **your**
   developer Apple ID.
2. Left side: **Runner** (blue icon) → target **Runner** → **Signing &
   Capabilities**.
3. Tick **Automatically manage signing**, Team = your team. Bundle
   Identifier must read `com.watermelon.lifeflow`.
4. **+ Capability** → **In-App Purchase**.
5. Close Xcode.

## 5. Build and upload

The app must already exist in App Store Connect with the app ID
`com.watermelon.lifeflow`, or the upload is refused.

```bash
flutter build ipa --release
open build/ios/archive/Runner.xcarchive
```

The second line opens Xcode's Organizer: **Distribute App** → **App Store
Connect** → **Upload** → keep the defaults → **Upload**.
(Or install Apple's **Transporter** app from the Mac App Store and drag in
the `.ipa` file from the `build/ios/ipa/` folder.)

Apple processes the build in 15–30 minutes (email arrives). The rest
(TestFlight, the encryption question, submitting for review) is done in the
browser and works from Windows.

Each new upload needs a higher build number: raise `version:` in
`pubspec.yaml` (for example `1.2.0+20`).

## 6. Before you give the Mac back

1. Xcode → Settings → Accounts → **Manage Certificates** → right-click
   **Apple Distribution** → **Export Certificate** → save the `.p12` with a
   password to your USB/Drive (needed for future builds elsewhere).
2. Xcode → Settings → Accounts → select your Apple ID → **−** (remove).
3. Keychain Access → login → My Certificates → delete the **Apple
   Development** and **Apple Distribution** entries with your name.
4. `gh auth logout` and delete the `lifeflow` folder.

## If something fails

| Message | Fix |
|---|---|
| `pod install` can't find versions | `cd ios && pod repo update && pod install && cd ..` |
| Errors mentioning Firebase while building | Send the error to Claude. Fallback: update the Firebase packages |
| "No profiles for com.watermelon.lifeflow" | Step 4: add the Apple ID in Xcode and pick the Team |
| Upload: "No suitable application records" | Create the app in App Store Connect first |
| Upload: "ITMS-90683 missing purpose string" | Send the exact key name to Claude (add it to `ios/Runner/Info.plist`) |

## Still to fill in (Windows, in the browser)

- `lib/core/config/premium_config.dart` → `revenueCatIosKey` (`appl_...`)
- `lib/core/config/app_links_config.dart` → `appStoreId` (App Store Connect →
  App Information → Apple ID). Until then iPhone hides Rate/Share.
- Firebase iOS app for `com.watermelon.lifeflow` → `GoogleService-Info.plist`
  → `lib/firebase_options.dart` (`ios` section still points at the old
  `com.example.lifeflow` Firebase app)
- App Store Connect products: `lifeflow_premium_monthly`,
  `lifeflow_premium_yearly` (auto-renewable, one group),
  `lifeflow_premium_lifetime` (non-consumable). Attach them in RevenueCat to
  the `premium` entitlement and the current offering.

Not done yet (later): iPhone keeps only the 64 nearest scheduled
notifications; LifeFlow can schedule more, and reschedules on every launch.
