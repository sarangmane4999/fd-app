# FD MANAGER — Fixed Deposit Portfolio Manager

[![HTML5](https://img.shields.io/badge/HTML5-PWA-E34F26?style=for-the-badge&logo=html5&logoColor=white)](https://developer.mozilla.org/en-US/docs/Web/HTML)
[![CSS3](https://img.shields.io/badge/CSS3-Mobile_First-1572B6?style=for-the-badge&logo=css3&logoColor=white)](https://developer.mozilla.org/en-US/docs/Web/CSS)
[![JavaScript](https://img.shields.io/badge/JavaScript-ES6-F7DF1E?style=for-the-badge&logo=javascript&logoColor=black)](https://developer.mozilla.org/en-US/docs/Web/JavaScript)
[![Chart.js](https://img.shields.io/badge/Chart.js-4.4.0-FF6384?style=for-the-badge&logo=chartdotjs&logoColor=white)](https://www.chartjs.org/)
[![Android](https://img.shields.io/badge/Android-WebView_Java_17-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://developer.android.com/)
[![GitHub Actions](https://img.shields.io/badge/GitHub_Actions-iOS_Capacitor_CI-2088FF?style=for-the-badge&logo=githubactions&logoColor=white)](https://github.com/features/actions)
[![License: MIT](https://img.shields.io/badge/License-MIT-green?style=for-the-badge)](LICENSE)

> An offline-first Fixed Deposit (FD) portfolio tracker built as a cross-platform Progressive Web App (PWA) with a native Android WebView wrapper and automated Capacitor iOS build pipeline.

---

## Project Description

**FD MANAGER** helps individuals and families track Fixed Deposits across multiple banks and account holders in one clean interface. Any user can add their own banks (with optional default interest rates) and FD holders, calculate quarterly compounded interest and projected maturity values, flag upcoming and matured deposits, visualize bank-wise and holder-wise allocations, and transfer backups across devices completely offline via QR codes — with zero backend server required.

---

## Technology Stack

| Layer | Technologies |
|---|---|
| **Frontend & PWA** | HTML5, CSS3, Vanilla JavaScript, `manifest.json` (iOS & Android PWA icons), `localStorage` |
| **Charts & Pickers** | Chart.js `4.4.0`, Flatpickr date picker |
| **Offline Backup & Sync** | `qrcode-generator` (QR export), `jsQR` (camera/image QR scanner) |
| **Android Native Shell** | Java 17 WebView (`MainActivity.java`), Gradle Kotlin DSL (`compileSdk 35`, `minSdk 26`) |
| **iOS Packaging CI** | GitHub Actions (`macos-latest`), Capacitor (`@capacitor/core`, `@capacitor/ios`), `xcodebuild` |

---

## Key Features

- **Portfolio Overview Dashboard**: Displays total FDs, total principal, quarterly compounded interest estimates, and total maturity value at a glance.
- **Clean Start with Custom Banks & Holders**: Opens cleanly with zero preloaded personal records so every user can add, rename, color-code, and manage their own banks (with optional default rates) and FD holders.
- **Editable Interest Rates**: Auto-fills a bank's configured default rate while remaining editable per deposit.
- **Maturity Tracker**: Automatically categorizes deposits into *Matured*, *Maturing Soon (≤ 30 days)*, *This Month*, and *Upcoming* with color-consistent filtering.
- **Multi-Holder & Bank Analytics**: Filter deposits by holder or bank and inspect visual principal distribution with Chart.js.
- **QR Code Sync & Backup**: Export your entire FD portfolio as QR data and scan/import it via camera or gallery image (`jsQR`) with a dynamic confirmation modal that auto-registers imported banks and holders.
- **Cross-Platform Mobile Packaging**: Includes both a custom native Android WebView wrapper (`android/`) with file/camera permissions and a macOS GitHub Actions workflow (`.github/workflows/build-ios.yml`) that packages an unsigned iOS `.ipa` from `web_ios_deploy/`.

---

## Screenshots & Demo

### Portfolio Overview Dashboard
![FD MANAGER Dashboard](screenshots/dashboard.png)

---

## Keyboard Shortcuts

FD MANAGER is designed for touch and mouse navigation across mobile and desktop browsers; no custom keyboard shortcuts are required.

---

## Development Process

1. **Offline-First Web Core**: Built the entire calculation engine, `localStorage` persistence, and responsive card UI inside a self-contained web bundle (`index.html`).
2. **Device-to-Device Backup**: Added QR code export and camera scanning (`qrcode.min.js` + `jsqr.min.js`) so users can sync data between phones without cloud accounts or servers.
3. **Native Android Shell**: Created a pure Java WebView wrapper in `android/` with custom status-bar/navigation-bar inset handling, camera permission prompts, and file chooser support.
4. **Automated iOS Build Pipeline**: Synced the web bundle to `web_ios_deploy/` and added `.github/workflows/build-ios.yml` to build iOS artifacts via Capacitor on GitHub-hosted macOS runners.

---

## What I Learned

- Implementing accurate quarterly compounded FD interest calculations and date-window maturity alerts in client-side JavaScript.
- Configuring Android WebView window insets, runtime camera permissions, and file chooser callbacks in Java (`MainActivity.java`).
- Automating Capacitor iOS builds on CI (`xcodebuild`) without local macOS hardware.

---

## Future Improvements

- Add optional AES passphrase encryption for QR code and JSON exports.
- Add maturity reminder notifications via local mobile notifications / Web Push.
- Support custom compounding frequencies (monthly, quarterly, annually, and simple interest).

---

## Installation & Setup

### Run the Web / PWA Version Locally

```bash
git clone https://github.com/sarangmane4999/fd-app.git
cd fd-app
python -m http.server 8000
```

Open **http://localhost:8000** in your browser (or open [`index.html`](index.html) directly).

### Android Wrapper Build

Open the [`android/`](android/) folder in Android Studio (Java 17, Android SDK 35) or build with Gradle (`./gradlew assembleDebug` inside `android/`).

### iOS IPA CI Workflow

Push to `main` or trigger the **Build iOS IPA** workflow manually from the repository's **Actions** tab (`.github/workflows/build-ios.yml`).

---

## Live Demo

Runs locally in any browser or via static hosting (GitHub Pages compatible); APK/IPA artifacts can be built from `android/` and GitHub Actions.

---

## License

Licensed under the [MIT License](LICENSE).
