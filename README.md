<div align="center">

<img src="docs/banner.svg" alt="Flashcards: learn faster with swipeable, animated flashcards" width="100%"/>

<br/>

[![CI](https://github.com/HammasT1/flashcards_app/actions/workflows/ci.yml/badge.svg)](https://github.com/HammasT1/flashcards_app/actions/workflows/ci.yml)
[![Build APK](https://github.com/HammasT1/flashcards_app/actions/workflows/release.yml/badge.svg)](https://github.com/HammasT1/flashcards_app/actions/workflows/release.yml)
[![Release](https://img.shields.io/github/v/release/HammasT1/flashcards_app?style=flat&color=D500F9&label=release)](https://github.com/HammasT1/flashcards_app/releases/latest)
<br/>
![Flutter](https://img.shields.io/badge/Flutter-3.47-3D5AFE?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.9+-00A86B?logo=dart&logoColor=white)
![Material 3](https://img.shields.io/badge/Material-3-FF3D54?logo=materialdesign&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Android-FF8F00?logo=android&logoColor=white)

<br/>

<a href="https://github.com/HammasT1/flashcards_app/releases/latest">
  <img src="https://img.shields.io/badge/Download%20APK-latest%20release-3D5AFE?style=for-the-badge&logo=android&logoColor=white" alt="Download the latest APK"/>
</a>

</div>

<img src="docs/divider.svg" width="100%" alt=""/>

## ✨ Overview

**Flashcards** is a study app built with Flutter. Cards sit in a stack you can swipe through, tap to flip in 3D, and mark right or wrong. Quizzes, a timed challenge, a stats dashboard and achievements build on that core loop. Everything moves: an aurora background drifts behind frosted-glass panels, cards are thrown off the deck when you get them right, and confetti marks every unlocked badge.

<table>
  <tr>
    <td width="300" align="center">
      <img src="docs/demo.gif" width="280" alt="Demo: flipping a card, swiping to the next one and marking it correct"/>
    </td>
    <td>

### Study the way you like

| | |
|---|---|
| 🃏 **Swipe & flip** | Drag cards left or right, tap for a 3D flip to the answer |
| ✅ **Mark answers** | Correct throws the card away with a green glow, incorrect shakes it |
| 🔥 **Live streaks** | Streak, best streak and score update as you go |
| 🔎 **Search** | Filter the deck by question, answer or category |
| ⭐ **Organise** | Favourites, difficulty labels, star ratings and shuffle |
| 🌗 **Dark mode** | Every screen has a light and a dark look |

</td>
  </tr>
</table>

<img src="docs/divider.svg" width="100%" alt=""/>

## 🚀 Features

<table>
  <tr>
    <td width="50%" valign="top">

#### 📝 Quiz mode
Multiple choice with up to four options. Pick a category and how many questions, see right and wrong answers highlighted instantly, then review a results ring and retry just the cards you missed.

</td>
    <td width="50%" valign="top">

#### ⏱️ Timed challenge
Beat the clock with 5, 10 or 15 seconds per card. Faster answers score more, answer streaks build combos, and your best score is kept for the session. Pauses automatically if you leave the app.

</td>
  </tr>
  <tr>
    <td valign="top">

#### 📊 Study stats
Total reviews, accuracy, daily streak and mastered cards, plus a 12-week activity heatmap, reviews per day for the last 14 days, accuracy by category and the cards that need more practice.

</td>
    <td valign="top">

#### 🏆 Achievements
16 badges for reviews, streaks, mastery, deck building, perfect quizzes and challenge combos. Locked badges show your progress, and new unlocks arrive with confetti.

</td>
  </tr>
  <tr>
    <td valign="top">

#### 🗂️ Manage cards
Create, edit and delete cards with a question, answer, category and your choice of accent colour.

</td>
    <td valign="top">

#### 🎨 Motion everywhere
Drifting aurora backgrounds, frosted glass, springy buttons, counters that count up, staggered entrances and smooth page transitions, built with `flutter_animate` and custom painters.

</td>
  </tr>
</table>

<img src="docs/divider.svg" width="100%" alt=""/>

## 📸 Screenshots

<div align="center">

**Light**

<img src="docs/screenshots/home-light.png" width="18%" alt="Home screen, light mode"/>&nbsp;
<img src="docs/screenshots/quiz-light.png" width="18%" alt="Quiz question answered correctly"/>&nbsp;
<img src="docs/screenshots/challenge-light.png" width="18%" alt="Timed challenge in progress"/>&nbsp;
<img src="docs/screenshots/stats-light.png" width="18%" alt="Study stats"/>&nbsp;
<img src="docs/screenshots/achievements-light.png" width="18%" alt="Achievements"/>

**Dark**

<img src="docs/screenshots/home-dark.png" width="18%" alt="Home screen, dark mode"/>&nbsp;
<img src="docs/screenshots/quiz-dark.png" width="18%" alt="Quiz setup, dark mode"/>&nbsp;
<img src="docs/screenshots/manage-dark.png" width="18%" alt="Manage cards, dark mode"/>&nbsp;
<img src="docs/screenshots/stats-dark.png" width="18%" alt="Study stats, dark mode"/>&nbsp;
<img src="docs/screenshots/achievements-dark.png" width="18%" alt="Achievements, dark mode"/>

</div>

<img src="docs/divider.svg" width="100%" alt=""/>

## 🎨 Design palette

The colours used across the app, from the home screen gradients to the answer buttons.

| | Colour | Hex | Used for |
|---|---|---|---|
| ![](https://img.shields.io/badge/-%20%20%20%20-3D5AFE?style=flat-square) | Electric indigo | `#3D5AFE` | Title gradient, primary actions, progress |
| ![](https://img.shields.io/badge/-%20%20%20%20-D500F9?style=flat-square) | Vivid magenta | `#D500F9` | Title gradient, add button |
| ![](https://img.shields.io/badge/-%20%20%20%20-00E0B0?style=flat-square) | Mint | `#00E0B0` | Correct answers, score |
| ![](https://img.shields.io/badge/-%20%20%20%20-FF3D54?style=flat-square) | Coral red | `#FF3D54` | Incorrect answers, streak |
| ![](https://img.shields.io/badge/-%20%20%20%20-FFD54F?style=flat-square) | Amber | `#FFD54F` | Best streak, achievements |
| ![](https://img.shields.io/badge/-%20%20%20%20-070A18?style=flat-square) | Midnight | `#070A18` | Dark mode background |

Text uses the [Outfit](https://fonts.google.com/specimen/Outfit) typeface via `google_fonts`.

<img src="docs/divider.svg" width="100%" alt=""/>

## 🛠️ Getting started

**Requirements:** Flutter 3.47 (stable) with Dart 3.9+, Android SDK and JDK 21.

```bash
git clone https://github.com/HammasT1/flashcards_app.git
cd flashcards_app
flutter pub get
flutter run
```

**Run the checks** (the same ones CI runs):

```bash
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-fatal-infos
flutter test
```

**Build an APK locally:**

```bash
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk
```

<img src="docs/divider.svg" width="100%" alt=""/>

## 📦 Releases

APKs are built by GitHub Actions. Push a version tag and the [Build APK](.github/workflows/release.yml) workflow runs the tests, builds a release APK and attaches it to a new [GitHub Release](https://github.com/HammasT1/flashcards_app/releases):

```bash
git tag -a v1.1.0 -m "Flashcards v1.1.0"
git push origin v1.1.0
```

You can also start the workflow from the **Actions** tab ("Run workflow"); the APK is then available under the run's artifacts.

<details>
<summary><b>Signing releases with your own key</b></summary>

<br/>

Without a key, the workflow signs APKs with a temporary debug key, so a new version can't be installed over an older one. To sign with your own key, create a keystore once:

```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
base64 -w0 ~/upload-keystore.jks
```

Then add these repository secrets under **Settings → Secrets and variables → Actions**:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Output of the `base64` command |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | Key password |

For local signed builds, create `android/key.properties` with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`. It is git-ignored, and so are keystore files.

</details>

<img src="docs/divider.svg" width="100%" alt=""/>

## 🧱 Project structure

```
lib/
├── main.dart                 # App, theme and home screen
├── flashcard.dart            # Card model and review history
├── flashcard_view.dart       # Card faces (question / answer)
├── card_editor_sheet.dart    # Create and edit cards
├── manage_cards_page.dart    # Card list
├── quiz_logic.dart           # Question and option generation
├── quiz_page.dart            # Quiz mode
├── answer_option_tile.dart   # Animated answer option
├── challenge_page.dart       # Timed challenge
├── stats_logic.dart          # Streaks, accuracy, heatmap data
├── stats_page.dart           # Stats dashboard
├── achievements.dart         # Badge definitions and tracker
├── achievements_page.dart    # Badge grid
├── page_theme.dart           # Shared theme and aurora page shell
└── ui/
    ├── card_deck.dart        # Swipeable, flippable card stack
    └── effects.dart          # Aurora, glass panels, transitions
test/                         # Widget and logic tests
.github/workflows/            # CI and APK release workflows
```

<img src="docs/divider.svg" width="100%" alt=""/>

## 🗺️ Roadmap

- [ ] Save cards, stats and achievements between sessions
- [ ] Spaced repetition scheduling
- [ ] Import and export decks

<img src="docs/divider.svg" width="100%" alt=""/>

<div align="center">

### 👤 Author

**Muhammad Hammas Rasheed** · Flutter Developer

[![GitHub](https://img.shields.io/badge/GitHub-HammasT1-1B1D2A?style=for-the-badge&logo=github&logoColor=white)](https://github.com/HammasT1)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Connect-0077B5?style=for-the-badge&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/muhammad-hammas-rasheed-457801373/)
[![Website](https://img.shields.io/badge/Website-hammas.unaux.com-D500F9?style=for-the-badge&logo=googlechrome&logoColor=white)](https://hammas.unaux.com/)

<sub>If you find this project useful, consider giving it a ⭐</sub>

</div>
