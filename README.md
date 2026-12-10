<div align="center">

<img src="docs/banner.jpg" alt="Travel Buddy – plan trips, split costs, stay on budget, pack smarter" width="100%">

# Travel Buddy

**The free, open-source travel companion for you and your friends.**<br>
Plan every day of the trip, split costs fairly, stay on budget and never forget your charger again.

[![CI](https://github.com/vaibhavhariramani/Travel-Buddy-App/actions/workflows/ci.yml/badge.svg)](https://github.com/vaibhavhariramani/Travel-Buddy-App/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/vaibhavhariramani/Travel-Buddy-App?sort=semver&color=0B6E99)](https://github.com/vaibhavhariramani/Travel-Buddy-App/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/vaibhavhariramani/Travel-Buddy-App/total?color=2A9D8F)](https://github.com/vaibhavhariramani/Travel-Buddy-App/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-F4A261.svg)](LICENSE)
<br>
[![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20Windows%20%7C%20macOS%20%7C%20Linux-8E7DBE)](#-get-the-app)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-E76F51.svg)](CONTRIBUTING.md)
[![Stars](https://img.shields.io/github/stars/vaibhavhariramani/Travel-Buddy-App?style=social)](https://github.com/vaibhavhariramani/Travel-Buddy-App/stargazers)

<a href="https://vaibhavhariramani.github.io/Travel-Buddy-App/"><img src="https://img.shields.io/badge/▶%20Try%20it%20in%20your%20browser-0B6E99?style=for-the-badge" alt="Try the web demo"></a>
<a href="https://github.com/vaibhavhariramani/Travel-Buddy-App/releases/latest"><img src="https://img.shields.io/badge/Download%20for%20Android-2A9D8F?style=for-the-badge&logo=android&logoColor=white" alt="Download APK"></a>
<a href="#-self-host-with-docker"><img src="https://img.shields.io/badge/Run%20with%20Docker-264653?style=for-the-badge&logo=docker&logoColor=white" alt="Run with Docker"></a>

</div>

---

## ✨ Features

| | Feature | What it does |
| :-: | --- | --- |
| 🗺️ | **Day-by-day itinerary** | A timeline for every day of the trip: flights, check-ins, sights and food stops with times, places and notes. Tick things off as you go. |
| 🧾 | **Shared expenses** | Log who paid and who shared. Split equally between everyone or just a few people, in the trip's own currency. Search and filter by category. |
| 🤝 | **Settle up in the fewest payments** | Live balances for every traveller and a smart "who pays whom" list that clears all debts with the minimum number of transfers. One tap copies it to your group chat. |
| 📊 | **Budget tracker** | Remaining budget, daily allowance for the days left, spend per day and per person, and a breakdown chart by category. |
| 🎒 | **Packing lists** | Checklists grouped by category with progress, plus one-tap templates for essentials, beach, mountains, city breaks and business trips. |
| 💱 | **Currency converter** | Daily European Central Bank rates for 30 currencies, cached for offline use. |
| 🧮 | **Bill & tip splitter** | Split a restaurant bill with tip in seconds. |
| 🌗 | **Light & dark mode** | Material 3 design that follows your system or your choice, on phones, tablets and desktops. |
| 🔒 | **Private by design** | No account, no server, no tracking, no ads. Trips live on your device; back them up and restore them as plain text. |

## 📸 Screenshots

<div align="center">

| Trips | Itinerary | Expenses | Settle up |
| :-: | :-: | :-: | :-: |
| <img src="docs/screenshots/trips.jpg" width="200" alt="Trips"> | <img src="docs/screenshots/itinerary.jpg" width="200" alt="Itinerary"> | <img src="docs/screenshots/expenses.jpg" width="200" alt="Expenses"> | <img src="docs/screenshots/balances.jpg" width="200" alt="Balances"> |
| **Budget** | **Packing** | **Add expense** | **Tools** |
| <img src="docs/screenshots/budget.jpg" width="200" alt="Budget"> | <img src="docs/screenshots/packing.jpg" width="200" alt="Packing"> | <img src="docs/screenshots/add-expense.jpg" width="200" alt="Add expense"> | <img src="docs/screenshots/tools.jpg" width="200" alt="Tools"> |

<details>
<summary><b>🌙 Dark mode</b></summary>
<br>

| Trips | Itinerary | Settle up | Budget |
| :-: | :-: | :-: | :-: |
| <img src="docs/screenshots/trips-dark.jpg" width="200" alt="Trips, dark"> | <img src="docs/screenshots/itinerary-dark.jpg" width="200" alt="Itinerary, dark"> | <img src="docs/screenshots/balances-dark.jpg" width="200" alt="Balances, dark"> | <img src="docs/screenshots/budget-dark.jpg" width="200" alt="Budget, dark"> |

</details>

<details>
<summary><b>🖥️ Desktop & tablet</b></summary>
<br>
<img src="docs/screenshots/desktop-trips.jpg" width="80%" alt="Desktop: trips">
<br><br>
<img src="docs/screenshots/desktop-budget.jpg" width="80%" alt="Desktop: budget">
</details>

</div>

## 📲 Get the app

| Platform | How |
| --- | --- |
| 🌐 **Web** | Open the [live demo](https://vaibhavhariramani.github.io/Travel-Buddy-App/). It works offline once loaded and can be installed as an app. |
| 🤖 **Android** | Download the APK from the [latest release](https://github.com/vaibhavhariramani/Travel-Buddy-App/releases/latest) (`arm64-v8a` fits most phones). |
| 🪟 **Windows** / 🐧 **Linux** | Grab the zip / tarball from the [latest release](https://github.com/vaibhavhariramani/Travel-Buddy-App/releases/latest), unpack and run. |
| 🍎 **iOS / macOS** | Build from source (see below). |

> New here? Tap **Explore a sample trip** on the first screen to see every feature with realistic data.

### 🐳 Self-host with Docker

The web app is published to GitHub Packages on every release:

```bash
docker run -d -p 8080:80 ghcr.io/vaibhavhariramani/travel-buddy:latest
# open http://localhost:8080
```

## 🛠️ Build from source

You need [Flutter 3.50+](https://docs.flutter.dev/get-started/install) (Dart 3.14+). No API keys, Firebase project or backend are required.

```bash
git clone https://github.com/vaibhavhariramani/Travel-Buddy-App.git
cd Travel-Buddy-App
flutter pub get
flutter run                 # pick a device: phone, emulator, chrome, windows, macos, linux
```

Useful commands:

```bash
flutter test                # unit + widget tests
flutter analyze             # static analysis
dart format lib test        # formatting
flutter build apk --release # Android APK (debug-signed unless android/key.properties exists)
flutter build web --release # static site in build/web
```

<details>
<summary><b>Release signing for Android</b></summary>

Create `android/key.properties` (it is git-ignored, never commit it):

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=/absolute/path/to/upload-keystore.jks
```

In CI, add the repository secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`; the release workflow picks them up automatically.
</details>

## 🧭 How it works

```mermaid
flowchart LR
  UI["Screens<br/>(Trips · Plan · Expenses · Balances · Budget · Packing · Tools)"]
  Store["TripStore<br/>ChangeNotifier"]
  Calc["SplitCalculator<br/>balances · settle-up · categories"]
  Repo["TripRepository<br/>JSON on device"]
  FX["CurrencyService<br/>ECB rates + offline cache"]
  UI -- watches --> Store
  UI --> Calc
  Store --> Repo
  UI --> FX
```

```
lib/
├── main.dart                  # app entry, providers, theming
├── models/                    # Trip, Expense, ItineraryItem, PackingItem, Settlement math
├── data/                      # local storage, sample trip, packing templates
├── state/trip_store.dart      # single source of truth, persists every change
├── services/                  # currency rates (Frankfurter / ECB)
├── screens/                   # trips list, trip detail tabs, tools, settings
└── widgets/                   # trip card, avatars, stat tiles, empty states
```

**Settle-up algorithm:** every expense credits the payer and debits each sharer equally. Travellers are then split into creditors and debtors, and the largest debtor repeatedly pays the largest creditor. This clears all balances in at most *n − 1* payments. See [`lib/models/settlement.dart`](lib/models/settlement.dart) and its [tests](test/settlement_test.dart).

## 🗺️ Roadmap

- [ ] Uneven splits (by shares, percentages or exact amounts)
- [ ] Multi-currency expenses inside one trip
- [ ] Receipt photos and document wallet (tickets, passports)
- [ ] Optional cloud sync and live trip sharing with friends
- [ ] Map view of the itinerary
- [ ] Reminders before flights and check-ins
- [ ] Translations

Have an idea? [Open a feature request](https://github.com/vaibhavhariramani/Travel-Buddy-App/issues/new/choose).

## 🤝 Contributing

Contributions of every size are welcome, from typo fixes to new features. Read the [contributing guide](CONTRIBUTING.md) to get set up, and please follow the [code of conduct](CODE_OF_CONDUCT.md). Good first issues are labelled [`good first issue`](https://github.com/vaibhavhariramani/Travel-Buddy-App/labels/good%20first%20issue).

## 🔐 Privacy & security

Travel Buddy stores everything locally on your device. The only network request is the optional exchange-rate lookup to [frankfurter.dev](https://frankfurter.dev), which sends just the currency code. Found a vulnerability? See [SECURITY.md](SECURITY.md).

## 📄 License

Released under the [MIT License](LICENSE). © 2026 Vaibhav Hariramani.

<div align="center">
<br>
<b>If Travel Buddy helps you on the road, please ⭐ the repo. It helps others find it!</b>
</div>
