# CLAUDE.md

Rules for changing code in this repository. Architecture and setup: `README.md`. The rules were distilled from a mature production app (the template this repo started from), so they are the target standard, not a description of every file here.

## Project

A **personal, fully offline activity tracker** for one user on their own Linux desktop. It records what happens on the computer (focused app and window title, active/idle/locked time, keyboard and mouse activity counts) so that a locally hosted LLM, built later as a separate app, can use it to help the user (dashboards, time spent, suggestions, health, journaling). Phone and smartwatch data may be added later.

Parts:
- **`daemon/`**: Dart CLI collector, run as a systemd user service, with a tray icon (StatusNotifierItem) to show it is collecting and to pause it. The only writer of the database.
- **`gnome-extension/`**: GNOME Shell extension that exposes the focused window over D-Bus (Wayland hides it from ordinary apps).
- **`packages/activity_database`**: SQLite schema, migrations and typed tables, shared by the daemon and the app.
- **Flutter app** (repo root): reads the database and shows the data. Clean Architecture (`domain` / `external` / `ui`) plus the Dart workspace in `packages/`. It still contains the template's **URL shortener** example (`shorten*`, `ui/home`, `ui/history`); replace it with the activity UI.

Out of scope here: the background LLM app (separate project; it will read the same database).

Domain vocabulary is **English**: *focus span* (a stretch of time one window was focused), *presence span* (a stretch in one presence state: `active`, `idle`, `locked`, `paused`), *input minute* (key presses, mouse clicks, scroll steps and pointer distance in one minute), *heartbeat* (one collector poll), *tracking paused* (user switched collection off from the tray). Name new identifiers in the language of their neighbours.

## Existing code is the standard, read with context

The hand-written base (`ui/app`, `ui/shell`, `ui/home`, `ui/history`, `ui/splash`, `domain`, `external`, and `packages/`) is the reference.
- The template's example code has known gaps: the analyzer and test failures listed under Commands. Fix them when asked.
- The URL shortener example (`shorten*`, `ui/home`, `ui/history`, `dio`, `BASE_URL`) is leftover template code and talks to a remote server, against this project's offline rule. Don't extend it; it is due for removal.
- When a pattern conflicts with these rules or doesn't fit the need, point it out instead of quietly repeating or diverging from it.
- **Making later refactoring easy is the goal.** When it's unclear how something will scale, build it to come apart easily: small pieces, constructor-injected dependencies, nothing tangled with other features.
- Don't start unrequested refactors. Suggest them and let the user decide.

## Commands

```bash
flutter pub get
dart analyze                      # also runs architecture_lints; template: 1 known error (MyApp in test/widget_test.dart) and 1 known lint (home_page_golden_test)
flutter test                      # template: 3 known failures, the example goldens (shorten_url_list_tile x2, home_page)
flutter test --update-goldens
flutter run --dart-define-from-file=.env
cd packages/app_l10n && flutter gen-l10n
cd packages/app_assets && dart run scripts/generate_sources.dart

dart analyze daemon packages/activity_database
cd daemon && dart test
cd packages/activity_database && dart test
daemon/install/install.sh                          # build daemon, install extension + systemd user service, restart it
journalctl --user -u human-activity-tracker -f     # daemon logs
```

Verify with `dart analyze` (`flutter analyze` leaves out `architecture_lints`) and the tests; say when a change isn't exercised by tests.

## Layer rules (non-negotiable)

- `ui` imports only `domain` and workspace packages, never `external/`. Sole exception: `ui/app/app_dependencies.dart` (composition root).
- `domain` never imports `external/` or `ui/`.
- `external` implements domain contracts and is the only layer touching SDKs and I/O (Dio, file system, platform channels, clipboard…). Static/singleton SDK calls go behind a class.
- Constructor parameters are interface types, never `*Impl`.

## Platform

Target: **Linux desktop, Ubuntu with GNOME on Wayland** (GNOME 45+). `android/` and `ios/` are template leftovers kept for a possible phone companion later.
- `dart:io` and platform-specific code are allowed **only inside `external/` datasources**; platform checks and `dart:io` types never leak into `domain` or `ui`.
- Wayland blocks global input hooks and window introspection. Use what the session allows: evdev (`/dev/input`, user in the `input` group) for input counts, the GNOME extension for the focused window, `org.gnome.Mutter.IdleMonitor` and `org.gnome.ScreenSaver` for presence. No X11-only tools (`xdotool`, `xprop`, XScreenSaver).

## Daemon (`daemon/`)

A plain Dart CLI (no Flutter). The general rules (readability, constructors run no logic, constructor injection, interface-typed parameters, defaults through the constructor, no doc comments) apply; the Flutter UI patterns (stores, routes, `get_it`) don't.
- Layout by collector: `focus/`, `presence/`, `input/`, `tray/`, `tracking/`, `logging/`. Each D-Bus or OS source is a datasource behind an `abstract interface class` (`FocusedWindowDatasource` → `GnomeShellFocusedWindowDatasource`); recorders take the interface and are tested with fakes and an in-memory database.
- `bin/activity_daemon.dart` is the composition root, the only place that builds concrete classes.
- **Never crash on a missing source.** A failing source is logged once through `RepeatedFailureLog` and retried each heartbeat; the other collectors keep running.
- evdev reads block, so each input device is read in its own isolate (`input_device_reading_isolate.dart`). Key codes never leave that isolate; only `InputCounts` do.
- Tray and daemon strings are English literals (no Flutter, so no `app_l10n`).
- Only the daemon writes the database; it holds the single-instance bus name `io.github.humanactivitytracker.Daemon`.

## Workspace packages (`packages/`)

Each package is built to be **exported to another project as is**.

| Package | Holds | Depends on |
| --- | --- | --- |
| `app_l10n` | Strings (`.arb`) and `context.l10n` | — |
| `app_assets` | Images, fonts and other assets | — |
| `app_design_system` | Design-system widgets | `app_assets` |
| `activity_database` | SQLite schema, migrations, typed tables (pure Dart) | — |

`error_handler_with_result` (`Result<T>`, the `Failure` hierarchy) and `custom_go_router` (typed routes over `go_router`) come from `../feature_support_lib/packages/`, by path, shared with other projects. Don't change them from here: that repository has its own `CLAUDE.md`.

- A package never imports the app (`package:human_activity_tracker/...`, renamed per project) or another package's `lib/src`. Edges only along the table; keep the graph shallow and acyclic and justify new edges.
- Each package is complete: own `pubspec.yaml` (`resolution: workspace`), `README.md`, `CHANGELOG.md`, barrel file `lib/<package>.dart`, and code generation run from inside it. Only `activity_database` has a `CHANGELOG.md` so far; add one when touching the others.
- Reusable-outside-the-app things (strings, assets, generic widgets, infrastructure) belong in packages; app business logic stays in `lib/`.
- Use the packages: UI text goes in **both** `packages/app_l10n/lib/src/l10n/intl_en.arb` and `intl_pt.arb` via `context.l10n.<key>` (no hard-coded strings); assets go in `app_assets`, not the app `pubspec.yaml`; prefer design-system components and theme values over inline ones.
- **Strings (l10n):**
  - Name each key after its English text, written out literally in snake_case (`url_cannot_be_empty`, `sent_url_is_invalid`). "Could not load saved items" → `could_not_load_saved_items`, not `library_load_error`. Prefixed keys (`home_*`, `*_label`, `delete_item_title`) are legacy style; never copy them.
  - Use `x`, `y`, `z`, `w` for variables, in that order, both in the key and in the placeholder: "Page {x}" → `page_x`; "{x} of {y} items" → `x_of_y_items`.
  - For long texts, keep the key literal but shorten it: keep the words that identify the text and drop filler. Add a suffix such as `_title` or `_message` only when the same text needs two keys.
  - **Automate it:** the agent may move any hard-coded UI string in its own diff into both `.arb` files and run `flutter gen-l10n` without asking.
- Don't extract new packages unasked. Suggest it when it clearly fits.

## Required patterns

### Repository chain
```
domain/repositories/x_repository.dart       abstract interface class XRepository { Future<Result<T>> ... }
external/datasources/x_datasource.dart      class XDatasource { Future<T> ... }   // throws
external/repositories/x_repository_impl.dart  try { return Result.success(await datasource.m()); } catch (e, s) { return Result.failureFromCatch(e, s); }
```
- Entities and params live in `domain/dto/entities` and `domain/dto/params`; JSON parsing lives in `external/dto/models` (`XModel` → `XEntity`).
- **Datasources are the backend:** all I/O (HTTP, files, local storage, SDKs) happens there and nowhere else.
- **Repositories own business logic and composition** and may combine many datasources into one object.
- When a controller combines several repositories to build one thing, weigh (case by case) a single repository returning the finished object.
- New failures extend `Failure` and set `isFatal`: domain ones in `domain/`, HTTP ones in `external/architecture/` (`data_failures.dart`).

### UI feature
Layout per feature: `ui/<feature>/<feature>_route.dart`, `controllers/`, `pages/`, `components/` (reference: `ui/history`, `ui/home`).
- `XStore extends ChangeNotifier implements ValueListenable<XStoreState>`, with a **sealed** `XStoreState` and a factory constructor per state (`ShortenHistoryStore`).
- **A state is a screen, not a variant** (the Cubit pattern, without the package). Each state is one distinct thing the page shows, paired with its own component (`shorten_history_<state>_component.dart`): `initial`, `loading`, `empty`, `success`, `failure`. A route opened without a valid id is a `failure` (`InvalidRouteParamsFailure`), and what a page shows in several ways once loaded is a nested sealed class under `success`. Data lives only in the state where it exists (`success(List<X> items)`), so nothing is `late` or nullable waiting for a load: "items is null" can't happen. Never split one screen into several states that build the same component with small changes (`successSaving`, `editing`, `loadingMore`): that difference is data inside the state (`isSaving`, a mode enum) or a nested store. Two states that build the same component are one state.
- **A store with states always starts in `initial`** (`XStoreState _state = XStoreState.initial();`), the page before the controller has acted: an empty form, or a blank frame on a page that loads on open. Only the controller moves it on (`init()` → `loading` → `success` / `empty` / `failure`).
- **Plain fields sit next to the states** (MobX-style observable fields with `notifyListeners`, without the package) for what exists whatever the state is: the selected tab, a filter, form controllers. A value that only exists once loaded goes in its state instead. A page with a single screen has fields only, no sealed state: don't invent `initial` / `success` just to have a pair; add the sealed state when a second screen appears.
- **Constructors run no logic**, in any class (stores, controllers, routes, repositories, datasources, widgets): they only assign fields and create the objects the class owns in field initializers (a store's `TextEditingController`). No loading, I/O, subscriptions, listeners, `init()` calls, computation or branching; that starts in an explicit method (`controller.init()`, called by the page after the first frame).
- **The store holds all state** that affects what the user sees or submits: data, form values, tabs, filters, toggles, expanded items, and any controller (`TextEditingController`, `ScrollController`, `AnimationController`, `FocusNode`, form keys…) needed to restore the widget as the user left it (`HomeStore` holds the URL field's controller and form key). The store creates and disposes those controllers; pages and components keep no variables of their own.
- **A small widget may keep a controller that only animates what the store already says.** A button's expand `AnimationController` can live in the button, as long as `isExpanded` is in the store.
- **Per-item state goes in nested stores.** A `ProductPageStore` (or its success state) holds a list of `ProductItemStore`s, each with its own `isExpanded`, and its controller too when that matters.
- When unsure, ask.
- **Controllers are `const`, stateless plain classes** (`HomeController`): only `final` injected dependencies (repositories positional, stores as `required` named, child controllers). No mutable fields, `late`, caches, flags, timers or subscriptions. They set `store.state` and nothing else UI-related.
- On failure: `store.state = XStoreState.failure(result.failure); result.failure.throwError();`. Never swallow errors; the global handler reports them.
- `XPage` is a `StatefulWidget` that calls `controller.init()` in a post-frame callback, then switches exhaustively over the state (`ValueListenableBuilder` / `ListenableBuilder`): one component per state, one state per component.
- Widgets for one feature go in its `components/`; design-system ones in `packages/app_design_system`.
- Naming: `XComponent` is a page section owned by that page (`HomeHeaderComponent`); `XWidget` is a small reusable piece. Role suffixes `_dialog`, `_tile`, `_modal`, `_builder` stay.

### Routing
Every screen must open from a URL alone, like a web app.
- Inputs are primitives in path/query params. Never feed a screen objects via `extra`, constructors or globals. Detail screens take an **id** and load in their controller.
- `getRouteFromParams` rebuilds the full route from params only. Params are nullable and parsed leniently (`int.tryParse(params['id'] ?? '')`).
- **Expect missing or invalid params.** `hasValidParams` is never called by the router, so every screen that takes params must cope: the controller sets a failure state with `InvalidRouteParamsFailure`, and the page gives it its own text.
- Each feature has `XRouteConfig extends AppRouteConfig` (static `basePath`, `hasValidParams`, `getRouteFromParams`) and `XRoute extends AppRoute` (`toPath`, `toScreen`), registered in `ui/app/app_routes.dart`. The route builds the stores and controllers (`ShellRoute`, `HistoryRoute`).
- Navigate with typed routes (`context.goToRoute(XRoute(...))`, `context.pushRoute(...)`), never raw paths.

### Dependency injection
- Register datasources and repositories in `AppDependencies._registerAll` as `registerFactory<Interface>(() => Impl(i.get(), ...))`. Never controllers or stores (except app-wide `AppStore`); routes build those.
- Debug/mock variants are chosen at registration by an `EnvironmentSettings` flag, never `if (mock)` inside production classes.
- **Scoped containers:** a route group can own a `GetIt.asNewInstance()` container (`ui/shell/shell_dependencies.dart`) for things shared only within it. New contexts with shared state get `<context>_dependencies.dart` next to their routes file.
- **Locator-resolved dependencies are positional, interface-typed params** in every layer: `ShortenUrlRepositoryImpl(i.get())`, `HomeController(AppDependencies.get(), AppDependencies.get(), store: store, ...)`. Everything the caller builds or chooses (stores, child controllers, `appController`, route params) is `required` named.
- **Only routes use a service locator.** Exceptions: the containers' own registration and bootstrap in `main.dart`. Deeper dependencies are passed through constructors from the route.
- **Defaults come through the constructor, not from statics.** A value a class uses that could ever vary (a timeout, a page size, a delay) is a constructor parameter with a default (`this.pageSize = 20`), not a `static const` read inside the class, so callers and tests can change it.

### Configuration
- Compile-time only, via `EnvironmentSettings` (`lib/src/domain/environment_settings.dart`, `String/bool.fromEnvironment`) fed by `--dart-define-from-file=.env`. New keys go in `.env` and `example.env`.
- The app's current keys (`BASE_URL`, `IS_PRODUCTION`, `FAVICON_PROXY`) belong to the URL shortener example and go away with it.
- The database location is not configuration: both sides resolve it with `ActivityDatabaseSettings` (`$XDG_DATA_HOME/human_activity_tracker/activity.db`).

### Tests
- Mirror `lib/` under `test/src/`. Name tests `given ... when ... then ...`.
- Widget tests inject fake repositories and stores (`mocktail`); no real backend.
- Visual checks may render scratch goldens outside the repo; don't commit new goldens unasked.

## Readability

The most important rules in this file: code is read far more often than it is written.

- **Names say what the thing is or does.** Variables, functions, classes, files, l10n keys: a reader should know the purpose from the name alone, without opening it. Never ambiguous, never abbreviated to save space; a long, exact name beats a short, vague one (`isLocationInAcceptedRange`, not `ok` or `geoFlag`). If a name needs a comment to explain it, rename it.
- **Simple logic over clever logic.** Don't compress conditions into one dense expression that needs careful reading. Give each condition a named variable, then combine the names:
  ```dart
  // ✗
  if (!(f && !(t < s || t > e)) != g) ...

  // ✓
  final isFormFilled = ...;
  final isWithinAllowedHours = ...;
  final isLocationInAcceptedRange = ...;
  final canCheckout = isFormFilled && isWithinAllowedHours && isLocationInAcceptedRange;

  if (canCheckout) {
    checkout();
    return;
  }
  ```
- **Keep files short; delegate.** When a file grows, split it: page sections into `components/`, behaviour into controllers, I/O into datasources, per-item state into nested stores. Small single-purpose classes; split rather than grow. The folder tree should explain the feature before any file is opened.

## Code style

- Follow `analysis_options.yaml` (relative imports, single quotes, trailing commas, `prefer_final_locals`, `unawaited_futures`, no `print`).
- **No comments**, except `// BUG:`, `// TODO:` and `// REFACTOR:`, and `///` before a declaration for something truly non-obvious (a quirk, a measured threshold, a workaround).
- `dart analyze` also runs `architecture_lints` (`../feature_support_lib`, its README lists every rule): new code follows them.
- Enum types end with `Enum` and live in a file named after them: `ColorModeEnum` in `color_mode_enum.dart` (values stay plain: `ColorModeEnum.dark`). Generated code is exempt.
- Prefer `const` constructors and immutable state.

## Coupling and duplication

A guide, not a rule: don't duplicate or extract by reflex. Validated code (a page, a datasource, a feature folder) should be liftable and copyable with little untangling.
- **Duplicate rather than tie together.** When two segments need the same few lines, copying is often better than a shared helper both now depend on.
- **Extract only with a real purpose:** a meaningful named operation, hidden complexity, or a true single point of change.
- **No webs of calls:** no features reaching into each other's controllers, stores or components. Dependencies flow one way, through constructors. Copy, or point out that it belongs in a shared place.
- **Share what must have one source of truth** (domain contracts, `Result`/`Failure`, routing, design system, API formats) in a domain contract or a package, never via a helper borrowed from another feature.

## Domain-specific rules

- **Everything stays offline.** No network calls from the daemon, the extension or the app's activity features; no telemetry, crash reporting or remote fonts/assets for them. Sync with a phone or watch, when it comes, is LAN only and asked for first.
- **No typed text, ever, unless the user opts in.** Input is stored as counts only; key codes are discarded inside the reading isolate. Capturing text is a planned, opt-in, per-app feature with an encrypted database; never add it, or anything that logs key codes, as a side effect.
- **The app opens the database read-only** (`openForReading`). Only the daemon writes; schema changes go through a new migration in `activity_database`, never by editing a shipped one.
- Spans are written by heartbeat: a span grows while the same state/window is seen within `maximumHeartbeatGap`; a longer gap (sleep, daemon stopped) starts a new span, and gaps mean "not recorded". Keep this model when adding collectors so time math stays a sum of spans.
- Pausing from the tray stops focus and input recording and records a `paused` presence span.

## Don't touch without asking

- `.env` and any secrets or signing files (`key.properties`, `*.jks`).
- Version in `pubspec.yaml`.
- The user's activity data: `~/.local/share/human_activity_tracker/` (never delete, rewrite or migrate it by hand; read it read-only when inspecting).
- The user's installed services and session setup: the systemd user unit, the installed GNOME extension, group membership.

## Git

- **Commit only when the current request asks for it.**
