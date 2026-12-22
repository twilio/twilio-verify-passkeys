# Changelog

# 0.5.0

## 🚀 Feature
### 🤖 Android
- Support preferImmediatelyAvailableCredentials on Android [1253]
  - ⚠️ Behaviour change: the option defaults to `true`, so when no passkey is available on the device, authentication now fails with `NoCredentialException` instead of offering the cross-device (QR code) sign-in. Set `preferImmediatelyAvailableCredentials` to `false` to keep the previous behaviour.
## 📚 Documentation
### 🤖 Android
- Document preferImmediatelyAvailableCredentials and regenerate the API reference [1199]
### 🍎 iOS
- Document preferImmediatelyAvailableCredentials and regenerate the API reference [1199]

# 0.4.0

## 🚀 Feature
### 🤖 Android
- Option to prefer immediately available credentials
- Upgrade dependencies
### 🍎 iOS
- Option to prefer immediately available credentials
- Upgrade dependencies
## 🦛 Bug Fix
### 🤖 Android
- Decode base64url challenges on iOS
- Decode base64url challenges on iOS
- **#68** Decode base64 challenges on iOS (#68)
### 🍎 iOS
- Decode base64url challenges on iOS
- Decode base64url challenges on iOS
- **#68** Decode base64 challenges on iOS (#68)
## 📚 Documentation
### 🤖 Android
- Improve the Android passkeys setup and usage guide [1212]
- Update README to reflect the latest SDK changes and enhance the Quickstart and Troubleshooting sections with more details.
### 🍎 iOS
- Improve the Android passkeys setup and usage guide [1212]
- Update README to reflect the latest SDK changes and enhance the Quickstart and Troubleshooting sections with more details.
## 🛠️ Routine Task
### 🤖 Android
- **Android** Target Android API 36
- CI migration
- **#65** Update README (#65)
- **#55** Update sample app (#55)
- CI update
- Refactor CD pipeline
- **#44** Add workflow for running e2e tests (#44)
### 🍎 iOS
- **Android** Target Android API 36
- CI migration
- **#65** Update README (#65)
- **#55** Update sample app (#55)
- CI update
- Refactor CD pipeline
- **#44** Add workflow for running e2e tests (#44)

# 0.3.0

## 🚀 Feature
### 🤖 Android
- **#42** Add error codes to twilioexception (#42)
### 🍎 iOS
- **#42** Add error codes to twilioexception (#42)
## 🛠️ Routine Task
### 🤖 Android
- **#41** Update create_github_release script (#41)
### 🍎 iOS
- **#41** Update create_github_release script (#41)

# 0.2.0

## 🚀 Feature
### 🤖 Android
- **#39** Update to kotlin 2.0.11 (#39)
- **#26** Publish xcframework. (#26)
### 🍎 iOS
- **#39** Update to kotlin 2.0.11 (#39)
- **#26** Publish xcframework. (#26)

# 0.1.1

## 🦛 Bug Fix
### 🤖 Android
- Open appcontext class
### 🍎 iOS
- Open appcontext class

# 0.1.0

## 🚀 Feature
### 🤖 Android
- Passkeys authentication
## 🦛 Bug Fix
### 🤖 Android
- Syntax error in release pipeline
### 🍎 iOS
- Syntax error in release pipeline
## 🛠️ Routine Task
### 🤖 Android
- Rename clientdatajson to clientdatajson in sample apps
### 🍎 iOS
- Rename clientdatajson to clientdatajson in sample apps
