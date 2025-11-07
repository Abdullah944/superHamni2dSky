# iOS Export Guide - SuperHamni 2d Sky

## Prerequisites

Before exporting your game as an .ipa file, you need:

1. **Xcode** - Must be installed on your Mac (download from Mac App Store)
2. **Apple Developer Account** - You can use a free Apple ID for personal testing
3. **iOS Device** - Physical iPhone/iPad for testing

## Export Steps

### 1. Configure Apple Developer Settings

Before exporting, you need to set up code signing:

1. Open **Project → Export → iOS** in Godot
2. Click on the "iOS" preset
3. Configure these important settings:

   - **App Store Team ID**: Your Apple Developer Team ID (currently set to "kwhades")
   - **Bundle Identifier**: Your app's unique ID (currently "com.abdullah.game")
   - **Export Method (Debug)**: Set to "Development" (value: 0) for testing
   - **Minimum iOS Version**: Currently set to 14.0

### 2. Code Signing Setup

You have two options:

#### Option A: Automatic Signing (Recommended for Testing)
1. In Xcode, after exporting the Xcode project:
   - Open the exported `.xcodeproj` file
   - Select your project in the navigator
   - Go to "Signing & Capabilities"
   - Check "Automatically manage signing"
   - Select your Team

#### Option B: Manual Signing
1. Get your certificates and provisioning profiles from Apple Developer Portal
2. Configure them in the export preset:
   - `code_sign_identity_debug`: Your development certificate
   - `provisioning_profile_specifier_debug`: Your provisioning profile name

### 3. Export the .ipa File

1. In Godot Editor:
   - Go to **Project → Export**
   - Select the **iOS** preset
   - Click **Export Project** (this will create an Xcode project first)
   - Then select **Export** to create the .ipa file

2. The .ipa file will be saved as `SuperHamni2dSky.ipa` in your project root

### 4. Install on Your iPhone

You have several options:

#### Method 1: Xcode (Recommended)
1. Open Xcode
2. Connect your iPhone via USB
3. Select your device in Xcode
4. Click "Run" or archive and export the .ipa
5. The app will install directly on your device

#### Method 2: Apple Configurator 2
1. Install Apple Configurator 2 from Mac App Store
2. Connect your iPhone
3. Drag and drop the .ipa file onto your device

#### Method 3: TestFlight (For Beta Testing)
1. Upload to App Store Connect
2. Add testers
3. Install via TestFlight app

## Current Export Settings

- **Export Path**: `SuperHamni2dSky.ipa`
- **Bundle Identifier**: `com.abdullah.game`
- **Team ID**: `kwhades`
- **Minimum iOS Version**: 14.0
- **Target Device Family**: iPhone only
- **Architecture**: ARM64

## Troubleshooting

### "No signing certificate found"
- Make sure you're logged into Xcode with your Apple ID
- Go to Xcode → Preferences → Accounts → Add your Apple ID
- Generate certificates in the Apple Developer Portal

### "Provisioning profile mismatch"
- Make sure your bundle identifier matches your provisioning profile
- Regenerate provisioning profiles if needed

### App crashes on device
- Check device logs in Xcode Console
- Make sure you're using a Debug build for testing
- Verify minimum iOS version matches your device

## Notes

- For personal testing, a free Apple ID works (no $99/year needed)
- Free accounts have limitations (7-day provisioning, 3 apps at a time)
- For production releases, you'll need a paid Apple Developer account ($99/year)

## Next Steps

1. Configure your Apple Developer credentials in Xcode
2. Export the .ipa file from Godot
3. Install on your iPhone for testing

Good luck with your game! 🎮📱

