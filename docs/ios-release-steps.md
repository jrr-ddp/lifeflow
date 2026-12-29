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
open -a Simulator                        # pick the largest Pro Max (File → Open Simulator)
flutter run
```

Test: welcome setup, PIN, Face ID (Simulator menu → Features → Face ID →
Enrolled), add expense/income, accounts and transfer, bills (mark paid),
tasks with a reminder (Test Notifications in Settings), services, backup
export and restore, voice input, Settings, Help, About, and the paywall
(plans show only after the RevenueCat iOS key is in).

Later code changes: `git pull`, then `flutter run` again.

## 3. Screenshots for the App Store

On the largest **iPhone Pro Max** (6.9") simulator, with sample data, press
**Cmd + S**. Pictures go to the Desktop (1320 × 2868 or 1290 × 2796).
Take 3 to 10. Only this one size is required.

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
| Paywall says "Unable to load pricing" in TestFlight | Paid Apps agreement not active, a product still "Missing Metadata", or the App Store products not attached in RevenueCat (step B). New products can take an hour to appear |

## Store setup (browser, works on Windows too)

Do these in order. IDs must match exactly.

### A. App Store Connect (appstoreconnect.apple.com)

1. **Business** (once called Agreements, Tax, and Banking) → **Paid Apps** →
   accept and add bank and tax details. Until it shows **Active**, the
   products can't load, not even in TestFlight.
2. **Apps → + → New App**: platform iOS, name **LifeFlow** (if the name is
   taken, add a subtitle-style word, e.g. "LifeFlow: Money & Tasks"),
   language English, bundle ID **com.watermelon.lifeflow**, SKU
   `lifeflow-ios`. If the bundle ID isn't in the list, open Xcode once with
   signing set (section 4), or add it at developer.apple.com → Identifiers.
3. **App Information** → copy the **Apple ID** number (10 digits) → send to
   Claude.
4. **Subscriptions** → create group **LifeFlow Premium** → add
   - `lifeflow_premium_monthly`, duration 1 month
   - `lifeflow_premium_yearly`, duration 1 year

   For each: price (same as Google Play), English display name and
   description, and a review screenshot (any paywall screenshot from the
   simulator). Status must reach **Ready to Submit**.
5. **In-App Purchases → +** → **Non-Consumable** → `lifeflow_premium_lifetime`,
   price, name, description, review screenshot.
6. **Users and Access → Integrations → In-App Purchase** → generate a key →
   download the `.p8` file (allowed only once) and note the **Key ID** and
   **Issuer ID**. RevenueCat needs all three.

### B. RevenueCat (app.revenuecat.com, the LifeFlow project)

1. **Apps → + New → App Store**: bundle ID `com.watermelon.lifeflow`, upload
   the In-App Purchase key (`.p8`, Key ID, Issuer ID).
2. **Products** → add the three App Store product IDs above. Mark the
   lifetime product **non-consumable** (check the Google Play lifetime
   product says non-consumable too: RevenueCat 10 consumes one-time products
   marked consumable, and they can't be restored).
3. **Entitlements → premium** → attach the three App Store products.
4. **Offerings → the current offering** → in each package attach the App
   Store product next to the Google Play one: Monthly →
   `lifeflow_premium_monthly`, Annual → `lifeflow_premium_yearly`,
   Lifetime → `lifeflow_premium_lifetime`.
5. **Apps → the App Store app → Public API key** (starts with `appl_`) →
   send to Claude.

### C. Firebase (console.firebase.google.com, project lifeflow-wmapp)

**Add app → iOS** → bundle ID `com.watermelon.lifeflow`, nickname
"LifeFlow iOS" → **Register** → download **GoogleService-Info.plist** → send
to Claude. Skip the rest of Firebase's wizard (no code steps needed).

### D. Then

Claude puts the `appl_` key, the App Store ID and the Firebase values into
the code (`premium_config.dart`, `app_links_config.dart`,
`firebase_options.dart`) and pushes. On the Mac: `git pull`, then section 5.

After the upload: App Store Connect → **TestFlight** → answer the encryption
question if the build shows "Missing Compliance" (ask Claude) → **Internal
Testing** → add yourself → install Apple's **TestFlight** app on the
iPhone. TestFlight purchases are free test purchases; a monthly
subscription renews every few minutes there.

Not done yet (later): iPhone keeps only the 64 nearest scheduled
notifications; LifeFlow can schedule more, and reschedules on every launch.
