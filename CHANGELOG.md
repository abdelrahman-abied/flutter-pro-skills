# Changelog

All notable changes to this project are documented here. The project follows
[Semantic Versioning](https://semver.org). Rule IDs (`ARCH-0xx`, `ERR-0xx`,
`SEC-0xx`, …) are part of the public contract: renaming or removing one is a
breaking change.

## [1.8.4] - 2026-12-29

Two security rules follow the code further: certificate callbacks passed by name, and
build commands of any length.

### Added

- **SEC-006 follows a callback passed by name:**
  `client.badCertificateCallback = _acceptAll`, `Certs.acceptAll`, a getter or a
  variable, declared in the same file or another one, and grpc's
  `allowBadCertificates`. It read only closures written in place. The note says
  where the function is. A condition with a call (`isDev() ? … : null`) no longer
  hides the closure after it. **Expect new findings** (High, or Low under a debug
  guard).

### Fixed

- **SEC-012 reads the whole build command.** It looked at no more than three lines of
  flags, so a folded `run: >` or an `args:` list with `--obfuscate` further down was
  reported by mistake.
- **SEC-012 no longer takes `--obfuscate` or `--debug` from another command:** the next
  step, the other side of `&&`, or a flag that is commented out. Those release builds
  went unreported.

### Changed

- Every skill is versioned 1.8.4.

## [1.8.3] - 2026-12-28

The checkers read Dart primary constructors, and CI runs the tests that need Dart.

### Fixed

- **The checkers read Dart primary constructors**
  (`class const V({super.key, required final int x}) extends StatelessWidget {`,
  Dart 3.13). They took the `{` of the named parameters for the class body, so
  rules that need to know the class, its superclass or its fields stayed silent. In
  a test that rewrote seven open-source apps and the fixtures this way, v1.8.2
  missed about 180 findings: hard-coded strings (I18N-010), `ref.watch` without
  `select` (PERF-008), unmapped errors (ERR-004), a router created in `build()`
  (NAV-008) and others. Now both forms get the same report, in every checker and in
  the review heuristics.
  **Expect new findings** if your code uses the new syntax.
- **PERF-001** no longer mistakes `List<T>` for a list of widgets when a later
  parameter is a `List<Widget>`.
- **`review.sh --diff <ref>` reports on changed files that aren't Dart:** an `.env`
  in the assets of `pubspec.yaml` (SEC-009), a release build without `--obfuscate`
  in a CI file (SEC-012), missing keys in an ARB file (I18N-001), manifests. It
  dropped those findings. When no Dart file changed, it says which files weren't
  checked.
- **The scaffold finds a `Result` or `Failure`** declared with a primary constructor.
- **Reference examples:**
  - Riverpod providers have the names that riverpod_generator 3 gives them
    (`cartProvider`, not `cartNotifierProvider`), in 12 files;
  - the MVN and MVC examples keep the typed failure and let the view word it. They
    stored `e.toString()`, which ERR-008 reports. The MVN notifier also checks
    `ref.mounted`;
  - the MVVM list is a `ListView.builder`, and a row goes only after its delete
    succeeded;
  - the async username check survives closing the form, and a 422 whose body isn't
    the expected JSON no longer throws a `TypeError` (flutter-forms);
  - mvc.md said that the import rules skip get_cli controllers. They don't.

### Changed

- Every skill is versioned 1.8.3.

### Added

- A test that rewrites every checker's fixtures with primary constructors and
  compares the reports, and a CI job with Dart that runs the reference code and
  `review.sh`. CI skipped those tests until now.

## [1.8.2] - 2026-12-28

Corrections to the reference code, the checkers and `review.sh`, and shorter
skill descriptions.

### Fixed

- **The reference `AuthInterceptor` (flutter-secure-defaults).** It refreshed
  once per failed request: `QueuedInterceptor` runs parallel 401s in turn, but
  doesn't merge them. It also signed the user out when the retried request
  failed, or when the refresh timed out or got a 5xx. It is now a plain
  `Interceptor` in which parallel 401s wait for one shared refresh. It compares
  the token that was sent with the stored one, gives the retry its own `try`, and
  signs out (once, with the tokens cleared) only when the server refuses the
  refresh token. An outage reaches the caller as an outage, not as a 401. The
  token goes only to the API's own host, a request that waited is never sent as
  the next user, and signing out during a refresh stays signed out. Cancelled
  requests, uploads, downloads and `get<String>` work too.
  **If you copied the old version, update it**, together with `TokenStorage`,
  which has new `session` and `replace()` members.
- **The reference `TokenStorage.clear()`** deletes the two tokens instead of
  everything in secure storage, which could hold a database key. `wipe()` is for
  the first launch after an install.
- **The isolate error listener (flutter-error-handling)** cast a string to
  `StackTrace` and threw. It now uses `StackTrace.fromString`.
- **`review.sh --findings-only` no longer calls a crashed checker clean.** It
  starts with a `NOT CHECKED` section that names each checker or analyzer that
  crashed or didn't run, with the error. That includes `dart analyze` dying
  without output, a checker that prints no report or half of one, and an
  `arch_check.py` that raises in `--ci` mode, which used to look like a violation.
- **`review.sh --diff <ref>` with a ref that git can't find** exits 2 with git's
  message. It said "No Dart files in scope" and exited 0, so a shallow clone in CI
  passed without a review.
- **Missed before, reported now:**
  - SEC-005: an HTTP logger under `if (!kDebugMode)`, or after an
    `if (kDebugMode)` element in the same list, or behind a remote-config flag
    such as `remoteConfig.enableLogs`. SEC-004, 006 and 011 use the same guard
    logic, which also stops counting `config.loginEnabled` as a log flag and
    `flavor == Flavor.prodEu` as a debug flavor;
  - SEC-006: a certificate callback that does something else before
    `return true;`;
  - DS-005: themes that use `brightness: .dark`;
  - PERF-001: `for (final (i, x) in items.indexed)` and other patterns;
  - A11Y-007: a secret in `sendAnnouncement(view, message, …)`.
- **False alarms removed:** HTTP PUTs such as `dio.put('/v1/user/password')`
  (SEC-001), `Text('Authorization')` (SEC-002), `audio.download()` (ARCH-101),
  a logger after `if (!kDebugMode) return;` (SEC-005),
  `items.take(5)`, constant lists and lists of ready-made widgets (PERF-001),
  `clipBehavior: .hardEdge` (PERF-006), and an inline
  `compute((raw) => jsonDecode(raw), …)` callback (PERF-011).
- **Renamed and removed APIs:** `AsyncValue.value` instead of `valueOrNull`
  (Riverpod 3), `DisplayFeature`, `SemanticsService.sendAnnouncement`,
  `isSemantics`, where `ThemeMode` comes from, and which
  `GlobalMaterialLocalizations` to use with `material_ui`.

### Changed

- Every skill is versioned 1.8.2.
- **An unknown flag isn't a debug guard (SEC-005).** `isDeveloperMode`,
  `flavor == Flavor.beta` and `if (env case Env(isDebug: true))` around an HTTP
  logger are reported now. Suppress them with a reason where the flag is really
  off in release.
- **Skill descriptions are about half as long** (18,624 to 9,857 characters for
  all 21). Agents keep them in context on every turn. They also stopped claiming
  ordinary edits, so a small change loads fewer skills.
- **flutter-feature-scaffold says when not to scaffold:** static and local-only
  screens (a theme setting got 17 files and an HTTP client), features whose data
  stays on the device, additions to an existing feature, and setState or MVC apps.

### Added

- Tests that extract the interceptor and the isolate listener from the
  references and run them, and a validator check for outdated API names.

## [1.8.1] - 2026-12-18

Flutter 3.50 and Dart 3.14.

### Changed

- Every skill is versioned 1.8.1.
- **ARCH-009 and ARCH-003 cover `material_ui` and `cupertino_ui`.** Flutter
  3.50 deprecates `package:flutter/material.dart` and `cupertino.dart` in
  favour of these pub packages, and new projects import them. A logic file
  that imports either one and builds widgets is reported as before, with the
  same exemptions for value types, GetX and `context.read` accessors.
- **The scaffold follows the project's Material import.** It writes
  `package:material_ui/material_ui.dart` when `pubspec.yaml` depends on
  `material_ui` or lib/ mostly imports it, and `package:flutter/material.dart`
  otherwise. The plan prints which one it chose and why. Output for existing
  projects is byte-identical.
- **References updated for Flutter 3.50 / Dart 3.14:**
  - the Material import (UI, navigation, architecture, error handling);
  - `package:web` and `dart:js_interop` in place of the deprecated web
    libraries, and Wasm on Safari and Firefox through `wasmAllowList`;
  - ffigen and jnigen are stable;
  - `dart migrate` and the deprecated `dart:mirrors`, plus the Dart 3.13
    primary constructors row in the language-feature table;
  - Android release builds ignore `route`, `dart_entrypoint` and
    `cached_engine_id` passed in an Intent, and reject engine flags at runtime.
- **go_router reference checked against go_router 18.2.1 and
  go_router_builder 4.5.5:**
  - new version rows for:
    - branch stacks that survive a `routingConfig` change (18.1.1);
    - regex groups and lookahead in paths (18.1.3, builder 4.5.4);
    - the Back fix after a tab switch (18.1.4);
    - `onException` together with `onEnter` (18.2.0);
    - the builder's Flutter 3.47 / Dart 3.13 minimum (4.5.1);
  - `notifyRootObserver` on a typed shell has no effect yet in
    builder 4.5.5.
- The Effective Dart checklist was regenerated from dart.dev as of
  2026-12-17. No guideline or lint mapping changed. The note on code samples
  in doc comments now covers `{@example}` (`dart doc`, Dart 3.13+).

### Added

- **`tools/gen_effective_dart.py`** regenerates `effective-dart.md` from
  dart-lang/site-www, package:lints and flutter_lints, and keeps the
  hand-written Note column. It reproduces the published file byte for byte.
  It is a maintainer tool and isn't shipped in the npm package.

## [1.8.0] - 2026-12-18

Screens built from a design reuse the components the project already has,
without anyone asking for it.

### Added

- **Component inventory.** `check_design_system.py <root> --inventory` lists
  the project's shared components: each one's design name, variants (enum
  values), constructor parameters, the Material widgets it wraps and how many
  files use it. `--json` gives schema `flutter-pro-skills/component-inventory@1`,
  `--markdown` a table for a designer, and `--brief` one line per component.
  `--components <dir,dir>` declares the folder when it isn't found by path.
  Dart primary constructors (`class const X({...})`) are read.
- **Design handoff workflow** (`flutter-design-system`, step 4 and
  `references/design-handoff.md`). Read what exists, map every element of the
  design to REUSE, CHANGE, NEW, TOKEN or LOCAL, change the design system
  first, then the screen. It also covers an updated design system, and a
  `/// Design: <name>` line that ties a component to its name in the design
  file. A design that arrives as code (a `DESIGN.md`, an HTML and CSS export
  or a prototype from an AI design tool) is read for names and values, with
  the unit conversions, and is not translated line by line.
- **`DS-013 raw-widget-beside-component`** (low) and **`DS-014
  duplicate-component`** (medium). They fire only when the component layer
  has a component that plainly stands in for that kind of widget: a system
  prefix plus the kind (`AppButton`, `PlatformAlertDialog`), or a
  `/// Design:` line. Calibrated on lichess, wonderous, immich, compass_app
  and the bloc and riverpod examples. The first version reported 112 files in
  lichess, nearly all false positives. After the fixes it reports 19, all
  raw widgets beside a `Platform…` wrapper.
- **Session hook `scripts/components-hook.sh`** (optional). It prints the
  shared components into an agent's context when a session starts, so the
  agent composes them before the first request. It prints nothing outside a
  Flutter project with a component layer, and it never blocks. It is off
  until you add it: `install.sh` prints the settings lines after an install
  that includes `flutter-design-system`, and both READMEs carry them.
- The scaffold's screen rules, the hub's routing and `AGENTS-snippet.md` now
  send any UI work through the inventory.
- Reading-level findings `DS-variant-forked-locally` and
  `DS-design-name-missing`.

### Changed

- Every skill is versioned 1.8.0.
- The design-system text report has a `components:` line, and the JSON
  `stats` has `components` and `component_layer`.

## [1.7.3] - 2026-11-19

Antigravity can use the suite from a global install. The skills' content is
unchanged.

### Fixed

- **Antigravity.** The installer said `~/.agents/skills` reaches Antigravity,
  but Antigravity reads `~/.gemini/config/skills` globally and
  `.agents/skills` only inside a project. `--agent antigravity` now installs
  to `~/.gemini/config/skills`, or to `.agents/skills` with `--project`, and
  the README and `--help` say so.

## [1.7.2] - 2026-11-07

The suite can be installed from npm. The skills' content is unchanged.

### Added

- **npm package.** `npx flutter-pro-skills` runs `install.sh` and takes the
  same options. The package leaves out each skill's `tests/` folder, so the
  checkers' fixtures aren't redistributed.

### Fixed

- `install.sh` now works when it's run through a symlink, which is how npm
  runs it.

## [1.7.1] - 2026-10-18

Cheaper writing with the skills, with the same security.

### Changed

- Every skill is versioned 1.7.1.
- **Tests on any change.** The hub's WRITE mode now asks for the tests a
  change needs: a repository over a fake, logic state transitions, and one
  widget test per state. Before, only the scaffold asked for them, so agents
  that extended existing code wrote few tests (0 and 3 for Sonnet on T5).
- **Smaller skills to load.** The review checklist and finding examples
  moved out of 16 SKILL.md files into each skill's `references/review.md`,
  which the review reads. The total across those skills went from about
  75.6k to 52.6k tokens (−30%). The scaffold's per-profile details moved to
  `references/profiles.md` (5.6k → 3.4k). `flutter-secure-defaults` now holds
  a minimal token source inline, so storing a token doesn't need the 4.6k
  by-layer reference. The hub sizes tests to the change: a small change gets
  one focused test per layer it touched. Measured on T3 (Sonnet): the cost
  with the skills fell from $6.3 to $3.4 on average (−46%), with the token
  still in secure storage and 0 findings.
- **Benchmark, Sonnet vs Opus.** On T3, Opus without the skills stored the
  token in `SharedPreferences` in both runs (SEC-001 high). Sonnet with the
  skills used `flutter_secure_storage` in both runs (0 findings). On T5,
  Sonnet + skills matched Opus (0 findings) at about the same cost.

## [1.7.0] - 2026-10-18

Faster reviews, cheaper writing, and a scaffold that writes instead of
stopping to ask. Measured on Claude Code and documented in `bench/README.md`.

### Fixed

- **The scaffold no longer stops to ask before writing.**
  `flutter-feature-scaffold` told agents to "confirm the plan with the user
  before writing" every time. In the benchmark, an agent wrote a correct plan
  and then waited at "Proceed?", producing no code. The skill now decides,
  states its choices and writes (it never overwrites). It asks only when the
  architecture is genuinely ambiguous, and in non-interactive runs it takes
  the neighbouring features' pattern and lists its assumptions.
- **Faster reviews.** `review.sh` ends with a `== PASS PLAN`. It lists
  which optional reviewer passes have findings to confirm and which have
  nothing, so they can be skipped. Its mode line says quick (15 files or
  fewer, or no sub-agents) or parallel. In quick mode the review makes one
  combined pass instead of running the templates one by one. On the
  `smelly_app` fixture, 9 of the 14 optional passes are skipped.
- **One check after writing.** `review.sh --findings-only` runs every
  checker and prints only what is left to fix: about 25 lines instead of 200
  on `smelly_app`. The scaffold and the hub now tell agents to check once with
  it, not checker by checker. The scaffold also carries the screen's
  cross-cutting rules (lists, images, theme, semantics, layout, network,
  text), so a standard feature doesn't need six specialist skills loaded.
  Measured on Claude Code (T5): cost $17–18 → $10.5–13.8 per run, and
  checker runs 10–11 → 2–3, with 0 findings either way.
- **Stop reading early for scaffolded features.** Six specialist skills
  open with a "Writing a standard feature?" note, and the scaffold's
  checklist lists the tests to write. Measured on T5: 29 and 34 tests (15
  and 28 after the first cut) at $12–15 a run. Across both cuts the cost with
  the skills fell from $17.6 to about $12.9 on average (−27%).
- **A smaller reading budget when writing.** The hub tells agents to read a
  sibling's SKILL.md and only the reference section it points at. When the
  scaffold generates a feature, there's no need to pre-load the
  performance, design-system, accessibility, networking or persistence
  skills: the templates already pass those checkers, which run once at the
  end.
- **Benchmark on Claude Code.** `grade.py` reads Claude Code's stream-json.
  New results with `AGENT=claude`:
  - T5: 0 findings either way. The skills add 37–43 tests vs 0–12, at about
    3–4× the cost.
  - T1: 12/12 either way. With the skills it takes 6–8 min vs 5.
- **Benchmark grader.** Summary lines ("Detected: Bloc … correct rulebook")
  and `confidence: high` are no longer counted as claims or severities.

### Changed

- Every skill is versioned 1.7.0.
- **Benchmark.**
  - New task T5: a paginated, adaptive, accessible gallery.
  - New `new_*` counts: only the findings the agent added count.
  - A second re-run on v1.6.1. T1: the skills reach 12/12 recall in both
    runs, with more extra claims and about 3× the time. T2: the skills make
    0 claims contradicting bloclibrary, versus 1–2 without. T5 with the
    skills is inconclusive (see `bench/README.md`).

## [1.6.1] - 2026-10-18

### Fixed

- **CI failed on GitHub's runners since v1.0.0.** The scaffold tests compared
  generated file lists sorted with the runner's locale collation, which
  differs from byte order (`orders_repository_remote.dart` vs
  `orders_repository.dart`). The test now sorts with `LC_ALL=C`. The full
  suite also passes under `en_US.UTF-8`.

### Changed

- Every skill is versioned 1.6.1.

## [1.6.0] - 2026-10-18

The suite now has twenty-one skills and seventeen checkers.

### Added

- **flutter-firebase** treats Firebase as a data source behind the
  repository. It maps `FirebaseException` to failures and snapshots to
  entities, and keeps Firebase packages out of logic and views. It covers:
  - initialisation order, and options per flavor
  - Auth through `authStateChanges`
  - bounded Firestore queries and listeners tied to the logic holder
  - security rules that deny by default and are tested, plus App Check
  - FCM background handlers marked `@pragma('vm:entry-point')`
  - Remote Config with no secrets and no gates
  - emulators only in debug
  - fakes and the emulator suite in tests

  It ships `check_firebase.py` with 12 rules (`FIRE-001…012`). Three of them
  read `firestore.rules`, `storage.rules` and `database.rules.json`
  directly: open access, test-mode expiry, and auth-only writes.
- **dart-flutter-review** gets a `FIREBASE` section (whole project even in
  diff mode), `--no-firebase` / `--skip firebase`, reviewer Template R and
  dedupe rows.

### Fixed

- **Benchmark scoring.** `bench/grade.py` scored every checker as 0 findings
  when the ignored `suite_snapshot/` folder was missing. It now uses the
  repository's `skills/`, and stops with an error if a checker is missing.

### Fixed

- **Benchmark scoring.** `bench/grade.py` scored every checker as 0 findings
  when the ignored `suite_snapshot/` folder was missing. It now uses the
  repository's `skills/`, and stops with an error if a checker is missing.

### Changed

- `flutter-feature-scaffold` output is tested to produce zero FIRE findings.
- Every skill is versioned 1.6.0, and `install.sh` installs all twenty-one.
- **Benchmark re-run (2026-10-18), T3 and the new T4.** T3 reproduces the
  first result: baseline stores the token in `SharedPreferences` (SEC-001
  high), and skills uses `flutter_secure_storage` (0). T4 shows only a small
  difference on this model. See `bench/README.md`.

### Quality

- **Calibration.** `check_firebase.py` was calibrated on 215 projects, 47
  with Firebase: the canonical apps plus the FlutterFire examples, the
  Flutter team's Firebase codelabs, news_toolkit, io_flip and lichess. The
  canonical apps have no high or medium false positives.

  Its true positives include the FirebaseUI Auth codelab's test-mode rules,
  which expired in 2022.

## [1.5.0] - 2026-10-18

The suite now has twenty skills and sixteen checkers.

### Added

- **flutter-adaptive-layout** keeps one codebase working on phones, tablets,
  foldables, desktop and the web:
  - Material 3 window size classes defined once as shared tokens
  - `LayoutBuilder` vs `MediaQuery.sizeOf`
  - navigation bar, rail or drawer by size class
  - list-detail with selection that survives a resize, and foldable hinges
  - no app-wide orientation locks (Android 16+ ignores them on large
    screens)
  - hover, focus and keyboard shortcuts
  - `defaultTargetPlatform` and `.adaptive` widgets instead of `dart:io`
    `Platform` in UI
  - desktop minimum window sizes
  - tests across sizes with `tester.view`

  Layout is decided in views and components. Logic and state never know the
  screen size. It ships `check_adaptive.py` with 10 rules (`ADAPT-001…010`),
  including `dart:io Platform` reached on the web (a crash), app-wide
  orientation locks, layout chosen by device identity, screen size in logic
  and actions only reachable by hover.
- **dart-flutter-review** gets an `ADAPTIVE LAYOUT` section,
  `--no-adaptive` / `--skip adaptive`, reviewer Template Q and dedupe rows.
  ADAPT-001/002 replace `PLAT-platform-check-in-widget`.

### Changed

- `flutter-feature-scaffold` output is tested to produce zero ADAPT findings.
- Every skill is versioned 1.5.0, and `install.sh` installs all twenty.

### Quality

- **Calibration.** `check_adaptive.py` was calibrated on 163 projects:
  - the canonical apps, including the Flutter team's `material_3_demo` and
    `desktop_photo_search`
  - immich, lichess, hiddify, Wonderous, news_toolkit and io_flip

  The canonical apps have no high or medium false positives. Their one
  medium is a true positive.

## [1.4.1] - 2026-10-17

### Fixed

- **A static `Opacity` was reported nowhere.** When `check_performance.py`
  ran, `review.sh` deferred the `opacity-widget` candidate to PERFORMANCE.
  But PERF-005 reports only an `Opacity` that is animated or inside a list
  item, so a static one was dropped. The candidate now keeps its locations.
- **Stale examples.** `docs/examples/`, `sample-review.md` and the README's
  review preview were out of date. They predated the v1.1–v1.4 sections and
  the fixture's current line numbers, and they are now regenerated from the
  current scripts.

### Changed

- New cross-references between the skills:
  - error handling and persistence point to NET-004 for the HTTP client's
    retry policy
  - secure-defaults points to networking, platform integration and release
- Every skill is versioned 1.4.1.

## [1.4.0] - 2026-10-17

The suite now has nineteen skills and fifteen checkers.

### Added

- **flutter-platform-integration** covers native code as a data source:
  - **Placement.** Channels, Pigeon APIs and FFI bindings live in `data/`
    behind a repository or service. The repository maps `PlatformException`
    to a typed failure. Views and logic never touch a channel or a pointer.
  - **Channels:** MethodChannel, EventChannel and BasicMessageChannel, plus
    Pigeon.
  - **FFI:** memory ownership with `using()`, `free` and `NativeFinalizer`;
    ffigen and jnigen; native assets.
  - **Platform views** and their cost.
  - **Plugins:** federated layout with `PlatformInterface` and `verify`.
  - **Permissions:** asked at the moment of use, with permanent denial
    handled.
  - **Background isolates:** `BackgroundIsolateBinaryMessenger`.
  - **Testing:** mocked channels and fake platform interfaces.

  It ships `check_platform.py` with 12 rules (`PLAT-001…012`), among them
  channels outside the data layer, native memory never freed, libraries
  loaded from writable paths and channels in background isolates without the
  messenger. It skips generated Pigeon, ffigen and jnigen code.
- **dart-flutter-review** gets:
  - a `PLATFORM` section
  - `--no-platform` / `--skip platform`
  - reviewer Template P
  - dedupe rows (PLAT-003 beats `ERR-014` for channel calls, and PLAT-005
    beats the `undisposed-resource` candidate)

### Changed

- **Scaffold.** `flutter-feature-scaffold` output is tested to produce zero
  PLAT findings.
- **Versions.** Every skill is versioned 1.4.0, and `install.sh` installs all
  nineteen.

### Quality

- **Calibration.** `check_platform.py` was calibrated on the canonical apps
  and the Flutter team's platform samples (`platform_channels`, `add_to_app`
  with Pigeon, `pedometer` with FFI/jnigen, `platform_view_swift`), with no
  high or medium hits. It was also run on immich, lichess, hiddify (5 real
  native-memory leaks), news_toolkit, io_flip, Wonderous and 173 cached
  pub.dev plugins.

## [1.3.0] - 2026-10-17

The suite now has eighteen skills and fourteen checkers.

### Added

- **flutter-release** covers getting the app to the stores safely:
  - **Flavors and environments.** These are chosen once at the composition
    root and injected per architecture (a Riverpod override, get_it, a
    `RepositoryProvider` or a constructor).
  - **Signing.** Keystores and `key.properties` stay out of git, with Play
    App Signing for Android and CI secrets for iOS.
  - **Versioning.**
  - **Store requirements.** These are the application id, the target SDK and
    the iOS usage descriptions.
  - **CI/CD.** This covers GitHub Actions, Codemagic and Fastlane: no
    secrets in logs, no `pull_request_target` running untrusted code, and no
    keystore in artifacts.

  It ships `check_release.py` with 12 rules (`REL-001…012`). The checker
  reads Gradle, Xcode, plist and CI files as well as `lib/`. It is app-aware:
  sample apps get info at most for store-readiness rules.
- **dart-flutter-review** gets:
  - a `RELEASE` section that always covers the whole project, even in diff
    mode
  - the `--no-release` / `--skip release` flags
  - reviewer Template O
  - dedupe rows: REL-006 beats `AP-hardcoded-config-in-sources`, secrets stay
    `SEC-008/009`, and obfuscation stays `SEC-012`

### Changed

- Every skill is versioned 1.3.0, and `install.sh` installs all eighteen.

### Quality

- `check_release.py` was calibrated on the canonical apps, the Flutter
  team's `news_toolkit` example (real flavors), `io_flip`, immich, lichess,
  hiddify and Wonderous, and about 120 CI workflows. The canonical apps have
  no high or medium hits.

## [1.2.0] - 2026-10-17

The suite now has seventeen skills and thirteen checkers.

### Added

- **flutter-networking** covers the API client layer in each architecture:
  - **the client:** one configured Dio or `http` client provided through DI,
    with timeouts and interceptor order
  - **sources and repositories:** a remote source per resource, and DTO to
    entity mapping in the repository
  - **JSON:** validated at the DTO boundary
  - **requests:** pagination with an in-flight guard (Bloc transformers,
    notifier and Command guards), cancellation tied to the logic holder,
    retry for idempotent requests only, and WebSockets
  - **tests:** fake clients

  It ships `check_networking.py` with 10 rules (`NET-001…010`), among them
  clients without timeouts, a client per call, retries that re-send any
  method, unguarded page fetches and unclosed WebSockets. Transport security
  stays in `flutter-secure-defaults`.
- **dart-flutter-review:**
  - a `NETWORKING` section, `--no-net` / `--skip net`, and reviewer
    Template N
  - new dedupe rows: NET-004 beats `ERR-retry-non-idempotent`, NET-007 beats
    the `undisposed-resource` candidate, and NET-008 beats
    `AP-hardcoded-config-in-sources`
- **Benchmark:** task T4, a product list screen scored by the performance,
  design-system and accessibility checkers. `bench/all.sh` takes a `TASKS`
  list.

### Changed

- **Scaffold.** `flutter-feature-scaffold` output is now tested to produce
  zero findings from the performance, persistence, networking, design-system
  and accessibility checkers, in every profile and layout. The output was
  already clean; the tests now enforce it.
- **Versions.** Every skill is versioned 1.2.0, and `install.sh` installs all
  seventeen.

### Quality

- **Calibration.** `check_networking.py` was calibrated on the canonical
  apps plus hiddify, lichess, immich, Wonderous and the drift examples. The
  canonical apps have no high or medium false positives.

## [1.1.0] - 2026-10-17

Four new skills close the remaining coverage gaps. The suite now has sixteen
skills and twelve checkers.

### Added

- **flutter-performance** covers rebuild scope per architecture (Riverpod
  `select`, `BlocSelector`/`buildWhen`, `ListenableBuilder` with `child`,
  Provider `Selector`, narrow `Obx`), `const`, `RepaintBoundary`, lazy lists
  and slivers, isolates and `compute` in the data layer, image decode sizing,
  `saveLayer` costs and jank diagnosis with DevTools. It ships
  `check_performance.py` with 11 rules (`PERF-001…011`).
- **flutter-persistence** covers choosing between Drift, sqflite, Hive/Isar,
  shared_preferences and secure storage, cache policy, offline-first and
  sync, migrations, and where each piece sits in MVN, MVVM, Bloc and Clean.
  It is secure by default: parameterised SQL, encryption for sensitive
  stores, and a wipe on logout. It ships `check_persistence.py` with 9 rules
  (`PERSIST-001…009`), including SQL built from strings, schema bumps without
  a migration, Hive id collisions and databases opened per use.
- **flutter-design-system** covers tokens, Material 3 `ThemeData` and
  `ColorScheme`, `ThemeExtension` done right, a component layer, dark and
  high-contrast themes, and keeping visual tokens out of logic and state. It
  ships `check_design_system.py` with 12 rules (`DS-001…012`). The spacing and
  radius rules fire only when the app has a scale of its own.
- **flutter-accessibility** covers semantics and labels, tap targets, WCAG
  contrast (computed from the `ColorScheme`), text scale, focus and
  traversal, reduced motion, announcements placed per architecture, and
  screen-reader tests with `meetsGuideline`. Secrets are never put in
  semantics. It ships `check_accessibility.py` with 11 rules
  (`A11Y-001…011`).
- **dart-flutter-review** has four new sections and optional reviewer
  passes:
  - **Sections:** `PERFORMANCE`, `PERSISTENCE`, `DESIGN SYSTEM` and
    `ACCESSIBILITY`.
  - **Flags:** `--no-perf`, `--no-persist`, `--no-ds` and `--no-a11y`, plus
    the `--skip` keys `perf,persist,ds,a11y`.
  - **Reviewer passes:** Templates J–M.
  - **New dedupe rules:**
    - PERF beats `UI-eager-list`, `UI-opacity`, `UI-image-decode-size` and
      `UI-rebuild-scope`.
    - DS beats `UI-hardcoded-style`.
    - A11Y beats `UI-a11y`.
  - **Deferred heuristics:** when the matching checker ran, the
    `eager-children-map`, `opacity-widget` (until 1.4.1) and `hardcoded-color` candidates
    keep only their count.

### Changed

- Every skill is versioned 1.1.0.
- The hub's routing table and `flutter-ui-practices` point to the new
  specialists.
- `install.sh` installs all sixteen skills.
- `arch_check` no longer treats drift's "Generated by drift_dev when running
  build_runner" note in a hand-written `database.dart` as a generated-file
  banner.

### Quality

- **Calibration.** Each new checker was calibrated on the canonical apps
  (flutter/samples Compass, the felangel/bloc examples and the
  rrousselGit/riverpod examples) plus immich, lichess, Wonderous and the drift
  examples, all read-only. The canonical apps produce **no high or medium
  false positives**. Every false-positive cause that was fixed has a
  regression fixture.
- **Tests.** About 1,600 regression tests run without the Flutter SDK.

## [1.0.0] - 2026-10-16

First public release. These are twelve Agent Skills that help any coding agent write and review
Dart & Flutter code that is **clean and secure by default**, judged by the
app's own architecture.

### Skills

- **dart-flutter-best-practices** is the entry point and router. It provides
  WRITE mode, an Effective Dart checklist of 149 guidelines (each mapped to its
  lint or marked *judgment*), a recommended `analysis_options.yaml`, an
  `AGENTS.md` snippet and a format-on-write hook.
- **flutter-architecture** detects MVVM, MVN, Bloc/Cubit, MVC, GetX, Provider,
  Riverpod, setState and Clean Architecture, then judges the code by that
  pattern's own rules. It covers 28 automated rules (`arch_check.py`) and 28
  documented anti-patterns, and has a CI baseline mode.
- **flutter-feature-scaffold** generates a new feature in the project's own
  pattern (7 profiles, with or without Clean), copying the project's
  conventions. Output is secure by default and compile-tested, the tool
  dry-runs first and it never overwrites.
- **flutter-testing** gives a test strategy per architecture, documents test
  smells, and ships `test_gaps.py`, which ranks untested units by
  architectural priority.
- **flutter-error-handling** shows how errors flow through each architecture,
  compares `Result` with exceptions, covers global handlers, and ships
  `check_errors.py` with 14 rules.
- **flutter-secure-defaults** places write-time security per layer (tokens,
  storage, auth headers, logging, WebViews, cleartext, secrets) and ships
  `check_secure_defaults.py` with 12 rules. Deep audits are deferred to
  `flutter-security-audit`.
- **flutter-navigation** places navigation per architecture and covers
  go_router, deep-link validation and auth guards. It ships
  `check_navigation.py` with 12 rules.
- **flutter-forms** covers validation, form state per architecture, secure
  inputs and double-submit protection. It ships `check_forms.py` with 8 rules.
- **flutter-i18n** covers gen-l10n and ARB files, plurals, formatting, RTL and
  Arabic. It ships `check_i18n.py`, which checks catalog parity, Arabic plural
  forms, hardcoded strings, directional geometry and mojibake.
- **flutter-ui-practices** covers lifecycle and `dispose`, `BuildContext`
  after `await`, build cost, lists, keys, theming, accessibility and widget
  tests.
- **dart-naming** covers Effective Dart naming, Flutter conventions and role
  names per architecture.
- **dart-flutter-review** is the review orchestrator. It runs a mechanical
  pass with every checker, then parallel reviewer sub-agents. It verifies each
  High finding and produces one deduplicated report. It also ships a CI mode
  and a composite GitHub Action (`uses: abdelrahman-abied/flutter-pro-skills@v1`)
  that fails pull requests only on *new* violations.

### Quality

- Every checker is stdlib Python (3.8 or later) and read-only.
- The checkers are calibrated on real open-source apps before release:
  - flutter/samples Compass (MVVM)
  - the felangel/bloc examples
  - the rrousselGit/riverpod examples
  - lichess, hiddify, immich, Habo and others

  The canonical reference apps produce no high or medium false positives.
- About 900 regression tests run on macOS (bash 3.2) and Linux, without the
  Flutter SDK. A separate CI job compile-checks every scaffold profile with a
  real Flutter SDK.
- The skills follow the open [Agent Skills](https://agentskills.io) format and
  were verified with Claude Code and OpenCode.
