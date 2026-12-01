# Piece of the Past

**Piece together a day from your past.**

Piece of the Past is an iOS jigsaw puzzle game built from your own photo library. Each day it picks a photo you took on today's date in an earlier year, cuts it into a 4 × 4 jigsaw, and shuffles it. You swap pieces back into place to see the memory again: where you were, and how many years ago it was.

Built entirely in **Swift and SwiftUI**, with no third-party dependencies.

<p align="center">
  <img src="docs/screenshots/menu.png" width="250" alt="Main menu with streak and daily puzzle">
  <img src="docs/screenshots/game.png" width="250" alt="A puzzle in progress">
  <img src="docs/screenshots/solved.png" width="250" alt="Solved reveal showing the memory">
</p>

---

## Features

### 🧩 A daily memory puzzle
- One puzzle a day, chosen from the photos you took **on this date in past years**. If there's no exact match, it widens the search to nearby days, then the same week, then the same month.
- The choice is **deterministic**: a seeded SplitMix64 generator means a given day always draws the same photo, even if you relaunch the app.
- A **resumable board**: leave mid-puzzle and come back to the exact layout, move count and clock. Time in the background doesn't count.
- **Peeks** at the finished picture are limited to 3 per daily so the puzzle stays a challenge.

### 🔥 Streaks and history
- A weekly streak strip on the home screen, with a **streak freeze** that forgives one missed day in any 7-day window.
- A **past-puzzles calendar** that marks each day as solved, played late or missed. You can replay old days without touching the streak you earned on the day.
- **Daily reminders** at 9 AM local time. They're scheduled one day at a time, so days you've already solved are skipped. The app only asks for notification permission after your first finished puzzle.

### 📍 The reveal
- When you solve it, you see the photo with "*N years ago today*", the date, and the place name (reverse-geocoded from the photo's location).
- Share the photo, or share a **rendered result card** (built with `ImageRenderer`). The card leaves out the location on purpose.

### 🎁 Send a puzzle to a friend
- Turn any photo into a puzzle file for someone else to solve. They only see the picture once they've finished it.
- The photo travels inside a **custom document type** (`.memorypuzzle`, a `Transferable` type declared as an exported UTI), not as a plain JPEG. That way Messages and AirDrop have no thumbnail to give the answer away.
- The image is re-encoded before sending, which removes its EXIF, GPS and capture metadata. Gift puzzles allow no peeks, since seeing the photo is the prize.

### 🔓 Free Play (one-time in-app purchase)
- Puzzle **any photo** from the library, as often as you like, with unlimited peeks and shuffles.
- Built on **StoreKit 2**: verified transaction entitlements (which also catch refunds), Restore Purchase, and a local `.storekit` configuration for testing.

### 🪵 Tactile feel
- Pieces have real jigsaw tabs and sit on a wooden-table background.
- Haptics and sound fire from a single place so they always land together. Each cue has several recorded variants and never plays the same one twice in a row. Each play also shifts pitch and volume slightly, so quick moves don't sound mechanical.

### 🔒 Privacy first
- Photos are processed on the device and never uploaded.
- A short explainer screen appears before the system Photos prompt. Limited library access is fully supported, and you can restrict the daily to **specific albums**.

<p align="center">
  <img src="docs/screenshots/calendar.png" width="250" alt="Past puzzles calendar">
  <img src="docs/screenshots/privacy.png" width="250" alt="Photo privacy explainer">
  <img src="docs/screenshots/paywall.png" width="250" alt="Free Play unlock">
</p>

---

## Tech Stack

| Area | Technology |
| --- | --- |
| Language | Swift |
| UI | SwiftUI (`NavigationStack`, `PhotosPicker`, `ShareLink`, `ImageRenderer`) |
| State | Observation framework (`@Observable`) with an MVVM structure |
| Photos | PhotoKit (`PHAsset`, album collections, limited-library access) |
| Location | CoreLocation + MapKit reverse geocoding |
| Purchases | StoreKit 2 |
| Notifications | UserNotifications (calendar-based triggers) |
| Sharing | `Transferable`, custom exported UTI, document-type handling via `onOpenURL` |
| Feedback | AVFoundation audio + UIKit haptics |
| Minimum OS | iOS 17 |

## Architecture

```
GuessTheMemory/
├── App/          # App entry point and debug-only screenshot mode
├── Design/       # Palette, button styles, wooden table background, app copy
├── Models/       # PuzzleGame, PuzzlePiece, GameMode, SharedPuzzle, DailyRecords…
├── Services/     # DailyPuzzle, DailyStore, PuzzleSlicer, PurchaseStore,
│                 # DailyReminder, PieceFeedback, SeededGenerator…
├── ViewModels/   # One @Observable view model per screen
├── Views/        # Screens and reusable components (JigsawPiece, PuzzleBoardView…)
└── Resources/    # Recorded piece lift / place sound variants
```

Some design decisions:

- **`GameMode`** (`daily`, `freePlay`, `gift`) decides the rules in one place: peek limits, whether Shuffle is shown, and whether progress is saved. Views don't branch on the mode themselves.
- **`PuzzleSlicer`** aspect-fills the photo, fixes its orientation, and cuts every piece with the same tab margin. All piece images end up the same size, so the board can lay them out on a plain grid.
- **The streak calculation is a pure static function**, so it can be checked without a store or a clock.
- **`ScreenshotMode`** (debug builds only) opens the app straight onto any screen with sample history. That makes App Store screenshots repeatable, and it's how the screenshots in this README were taken.

## Getting Started

1. Clone the repo and open `GuessTheMemory.xcodeproj` in Xcode.
2. Select the **GuessTheMemory** scheme and an iOS 17+ simulator or device.
3. Build and run. To test the Free Play purchase locally, set the scheme's StoreKit configuration to `Piece of the Past: Jigsaw.storekit`.

### Regenerating screenshots

In debug builds you can launch directly into any screen:

```
-screenshot menu|game|solved|calendar|privacy|paywall
-screenshotPhoto /path/to/photo.jpg   # optional: use a real photo instead of the built-in art
-screenshotPrice '$0.99'              # optional: paywall price
```

---

Built by Nick Gordon.
