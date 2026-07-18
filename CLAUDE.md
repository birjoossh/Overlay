# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

Overlay is an iOS custom keyboard that offers domain-specific autocorrect via installable "domain packs" (currently Hinglish and medical vocabulary). Three targets: the container app (`App/`), the keyboard extension (`KeyboardExtension/`), and the shared `OverlayCore` Swift package (`Packages/OverlayCore/`) where nearly all logic lives.

## Commands

The Xcode project is **generated** — edit `project.yml` and regenerate; never hand-edit `Overlay.xcodeproj`:

```sh
xcodegen generate
```

Unit tests (all core logic; runs as a plain macOS SPM package, no simulator needed):

```sh
cd Packages/OverlayCore && swift test
# single test:
swift test --filter SuggestionEngineTests
swift test --filter SuggestionEngineTests/testSomeCase
```

Build the app / run the E2E UI test (requires a simulator; the UI test also requires the keyboard to be pre-enabled in the simulator — see the precondition comment in `UITests/OverlayE2ETests.swift`):

```sh
xcodebuild -project Overlay.xcodeproj -scheme Overlay -destination 'platform=iOS Simulator,name=iPhone 16' build
xcodebuild -project Overlay.xcodeproj -scheme Overlay -destination 'platform=iOS Simulator,name=iPhone 16' test
```

Regenerate bundled pack word lists (authoring-time only; raw datasets in `Scripts/datasets/` are not shipped):

```sh
python3 Scripts/build_hinglish_pack.py [--limit 5000]
python3 Scripts/build_medical_pack.py [--limit 5000] [--exclude-top 3000]
# generic CSV→words.json converter:
python3 Scripts/build_pack.py Scripts/PackSources/<pack>.csv App/Resources/Packs/<pack>/words.json
```

## Architecture

**App ↔ extension communication is entirely file-based** through the App Group container (`group.com.bg.overlay.app.shared`), under a `DomainPacks/` root. All paths come from `AppGroupConstants`. Key conventions:

- **A pack's active state is its presence on disk**: `PackInstaller` copies `manifest.json` + `words.json` into `Installed/<packID>/` and maintains `activePacks.json` (ordered ID list). There is no separate enabled/disabled flag. Pack-activation order is meaningful — it's the final tiebreaker in suggestion ranking.
- **Handshake**: the keyboard extension writes `keyboardHandshake.json` on every load (`HandshakeFile`); the main app reads it to infer the keyboard is enabled with Full Access, since iOS has no public API for that and only a Full-Access extension can write to the shared container.
- Everything in `OverlayCore` takes an injectable `domainPacksRoot: URL` / `FileManager`, so tests point at temp directories instead of the real container.

**Suggestion pipeline** (per keystroke, in the extension): `Tokenizer.currentToken` extracts the word before the cursor → `SuggestionEngine` queries each active pack's `LoadedPackIndex` → results are merged/tagged into `TaggedSuggestion`s (packs agreeing on a word merge into one suggestion crediting all sources; disagreeing packs produce separate tagged chips), sorted by edit distance, then frequency, then pack-activation order.

Each `LoadedPackIndex` wraps two lookups: `ExactVariantIndex` (known misspelling → canonical, distance 0) and `SymSpellIndex` (precomputed-deletions fuzzy index with prefix optimization, candidates verified with bounded Damerau-Levenshtein from `EditDistance`). `KeyboardSessionStore` caches these indices for the extension process's lifetime, diffing against `activePacks.json` on each `viewWillAppear`.

**Keyboard extension UI** is SwiftUI hosted in `KeyboardViewController` (UIKit `UIInputViewController`); all text mutation goes through `textDocumentProxy` in the controller, with UI state in the observable `KeyboardState`. Suggestions only work with Full Access (needed for the shared container). The main app is a small SwiftUI app (onboarding flow, pack catalog, settings status) whose view models call `PackInstaller`/`BundledPackCatalog` directly.

**Bundled packs** live at `App/Resources/Packs/<id>/{manifest.json,words.json}` (copied as a folder reference per `project.yml`); `BundledPackCatalog` discovers them at runtime. Installing = copying from bundle to the App Group container.

## Data / licensing constraints

See `DATA_LICENSES.md`. `hinglish-core/words.json` is CC BY-SA 4.0 (derived from Dakshina); do not add GPL wordlists (deliberately avoided for App Store compatibility). The `overlaydemo`/`overlaydemomed` entries sharing the `xoverlaytest` variant are deliberate test seeds for the multi-pack-conflict UI — strip before public release.

## Always Follow
As we build the application the user will provide feedbacks and suggestions in `review.md` file. Each suggestion batch would follow a standard consistent structure. 
```
review-<running num>
1. suggestion 1
2. comment 2

### New feature
1. <feature1>
2. <feature2>
```

## versioning and code commit
1. Every new feature or bug fix should have its own PR
2. Any review comments should be worked and self reviewed before the user review the PR again
3. Use `gh` utility for creating repo, feature branch or PR
