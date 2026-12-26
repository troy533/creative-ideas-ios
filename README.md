# Creative Ideas (iOS)

An iOS app that lets you capture a photo or write what you saw, then get creative ideas on how to build or use it.

## Features
- Take a photo or pick from the library.
- Or type what you saw.
- Get AI-generated creative ideas (build steps + possible uses).
- Save your API key in the app (stored only on this device).

## Build an IPA with GitHub Actions

This repo includes `.github/workflows/build-ipa.yml`. It builds on a macOS runner using XcodeGen.

### Required GitHub Secrets
Add these in **Settings → Secrets and variables → Actions**:

- `APPLE_CERTIFICATE` — base64 of your .p12 signing certificate
- `APPLE_CERTIFICATE_PASSWORD` — password for the .p12
- `PROVISIONING_PROFILE` — base64 of your .mobileprovision file
- `KEYCHAIN_PASSWORD` — any password for the temporary keychain
- `TEAM_ID` — your Apple Developer Team ID
- `GEMINI_API_KEY` — (optional) baked-in key; otherwise enter in app

### How to create the secrets
1. Export your signing certificate from Keychain as .p12.
2. Base64 it: `base64 -i cert.p12 | pbcopy`
3. Base64 your provisioning profile: `base64 -i profile.mobileprovision | pbcopy`
4. Paste each into GitHub Secrets.

### Run the workflow
Go to **Actions → Build IPA → Run workflow**. The IPA is uploaded as an artifact.

## Local development
```bash
brew install xcodegen
xcodegen generate
open CreativeIdeas.xcodeproj
```

