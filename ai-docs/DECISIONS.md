# DECISIONS (append-only)

Format: context · decision · why · alternatives rejected. Never change the meaning of an old entry; supersede it with a new one.
A new package entry records the latest stable version and licence at the time it is added (exact versions live in `pubspec.lock` and the README packages table).

## D-001 — ai-docs and CLAUDE.md are the binding source of truth
- Context: several AI sessions work on the template.
- Decision: CLAUDE.md + ai-docs/ define all rules; nothing outside may be invented; the owner controls them.
- Why: prevents drift and contradictory patterns between sessions.
- Rejected: per-session conventions; rules scattered in code comments.

## D-002 — Codegen toolchain
- Context: pubspec has `riverpod_annotation` and a generated `local_storage.g.dart`, but no `riverpod_generator`, `freezed`, `json_serializable`; `build_runner` cannot regenerate today.
- Decision: add dev deps `riverpod_generator`, `freezed` (+ `freezed_annotation`), `json_serializable` (+ `json_annotation`), `custom_lint` + `riverpod_lint`. Versions: latest stable compatible with `flutter_riverpod ^3`, verified when added.
- Why: required by the Foundation checklist; lints enforce our Riverpod rules automatically.
- Rejected: hand-written providers (legacy, error-prone); `built_value` (heavier); `dart_mappable` (smaller ecosystem).

## D-003 — Generated files sit next to their source (superseded by D-051)
- Context: `build.yaml` redirects outputs to `generated/` sub-folders for four hard-coded directories, and breaks for any new folder.
- Decision: remove the `build_extensions` redirect; use the default `x.g.dart` / `x.freezed.dart` beside the source.
- Why: works for every folder, including `.fttemplates`-generated features; zero custom config.
- Rejected: keeping per-folder redirects (needs a build.yaml edit for each new feature).

## D-004 — Local database: Drift (superseded by D-034)
- Context: checklist requires one local DB; current code uses Hive (`hive_flutter 1.1.0`, effectively unmaintained).
- Decision: Drift (SQLite) for structured data and the HTTP/SWR cache; `shared_preferences` for settings; `flutter_secure_storage` for secrets. Hive is removed.
- Why: actively maintained, typed queries, migrations, streams that fit Riverpod, works on all platforms.
- Rejected: Isar (maintenance uncertain), Hive (unmaintained, no migrations/relations), sqflite raw (no typing).

## D-005 — One router, responsive instead of per-device routers
- Context: code has `mobile/`, `ipad/`, `web/` router classes plus a stray `services/app_router.dart` — two parallel routers, all with empty routes.
- Decision: a single GoRouter exposed through a Riverpod provider (`routerProvider`), typed routes, guards driven by `SessionController`; screens adapt with breakpoints.
- Why: routes must not diverge by device; deep links and notification taps need one source of truth.
- Rejected: separate routers per device class.

## D-006 — Flavors via `--dart-define-from-file` (superseded by D-024)
- Decision: `env/dev.json`, `env/staging.json`, `env/prod.json` (git-ignored) with committed `env/*.example.json`; `AppConfig.fromEnvironment()` validates required keys at startup and shows/throws a clear error. Native flavor wiring is out of scope (see D-043).
- Why: no extra package, works with `flutter run/build --dart-define-from-file=env/dev.json`.
- Rejected: `flutter_flavorizr` (heavy, rewrites native files), `.env` asset (ships secrets in the bundle).

## D-007 — Keep `easy_localization`
- Context: already integrated with code-generated keys (`LocaleKeys`) and ar/en.
- Decision: keep it; add runtime locale switch, plural keys, parity test. Re-evaluate against `gen_l10n` only if a blocker appears.
- Why: runtime switch without restart and plurals are supported; replacing it costs a migration with no user benefit.
- Rejected: `flutter gen_l10n` (needs custom runtime-switch plumbing).

## D-008 — Repositories throw `AppException`; no `ApiResult` wrapper
- Context: current `ApiService` returns `ApiResult<T>` with `Exception` payloads and English hard-coded messages.
- Decision: sealed `AppException` hierarchy thrown by repositories, held in `AsyncError` by notifiers; `ApiResult`, `ApiService`, `ErrorHandler`, `FailureMessages` are deleted.
- Why: matches `AsyncValue` idiom; one error type end-to-end; localized messages from keys.
- Rejected: `Either`/`Result` types (extra dependency, double handling next to `AsyncValue`).

## D-009 — Template dependency hygiene
- Context: pubspec contains app-specific or unused packages (`cloud_firestore`, `firebase_auth`, `google_sign_in`, `googleapis_auth`, `android_intent_plus`, `hive_flutter`), and `rename_app` sits in `dependencies`.
- Decision: remove anything that is unused or app-specific (rule 10) and moves `rename_app` to `dev_dependencies`. Firebase Core + Messaging stay (notifications are in the checklist). Social sign-in is an optional recipe, not core.
- Why: a template must not force Firestore/Google sign-in onto every app; fewer dependencies = faster builds, fewer upgrades.
- Rejected: keeping them "in case".

## D-010 — Repository singletons → providers
- Context: `LocalStorage.instance`, `NetworkService.instance`, `Routes.instance`, `LocalNotificationsService.instance`, etc. hold state globally.
- Decision: new and migrated code wraps services in Riverpod providers (ARCHITECTURE.md "Forbidden"). Existing singletons are migrated when their area is touched.
- Why: testability and overrides; no hidden global state.
- Rejected: big-bang refactor in one change.

## D-011 — Decision authority (owner standing instruction, 2026-10-16)
- Context: the owner does not want to approve every technical choice.
- Decision: technical choices (packages, patterns, structure, versions) are decided and recorded here. The owner is asked only about taste/product (brand, names), paid services and accounts.
- Why: speed; the decision log keeps everything reviewable and reversible.
- Rejected: asking before each decision.

## D-012 — Keep Firebase auth stack in the template (supersedes part of D-009)
- Decision: keep `cloud_firestore`, `firebase_auth`, `google_sign_in` (owner: apps need sign-in). Remove `googleapis_auth` and `android_intent_plus` (unused). `rename_app` becomes a dev dependency.
- Why: owner's apps use login; unused ones add build weight.

## D-013 — Latest stable packages
- Decision: upgrade every dependency to the latest stable version that resolves together (`flutter pub upgrade --major-versions`), fixing resulting breakage. Exact versions are recorded in README.md (packages table) from pubspec.lock.
- Why: owner request; a template should start current.

## D-014 — Work mode without workers
- Decision: superseded by D-044 (no worker/task workflow remains; changes go through small branches, see `CLAUDE.md`).
- Why: the project-management process was retired.

## D-015 — Target architecture: no domain layer (supersedes the layered tree first written in ARCHITECTURE.md)
- Context: owner specified the final architecture (see ARCHITECTURE.md). First draft had domain/entities/abstract repositories.
- Decision: feature-first; flow `page → provider → repository → data source`; repositories are concrete classes with a keepAlive provider; freezed+json models are used directly; no entities, use cases or repository interfaces. UI primitives live only in `lib/design_system/`; infrastructure in `lib/core/`; cross-feature models in `lib/shared/`.
- Why: interfaces/entities add ceremony without value for a template; tests override providers instead.
- Rejected: Clean Architecture with domain layer.

## D-016 — Typed routes with go_router_builder (supersedes routing details of D-005)
- Decision: add dev dependency `go_router_builder` (BSD-3, latest stable at the time); all route paths in `lib/core/router/routes.dart`; `appRouterProvider` in `app_router.dart`; guards in `app/router/guards/`. Single router, responsive pages.
- Why: compile-time-safe navigation; deep links and notification taps resolve through the same routes.
- Rejected: string paths scattered in widgets; `auto_route` (second routing ecosystem).

## D-017 — No riverpod_lint / custom_lint
- Context: tried once; `riverpod_lint`/`custom_lint` cannot resolve with the current riverpod 3 / freezed 4 / uuid 4 stack.
- Decision: not used. Our Riverpod rules are enforced by review (`.claude/skills/review-task/SKILL.md`). Revisit when versions align.
- Rejected: pinning old versions of uuid/freezed just for the linter.

## D-018 — Flavor entrypoints (adjusts D-006; superseded by D-024)
- Decision: `lib/main_dev.dart`, `main_staging.dart`, `main_prod.dart` each call `bootstrap(Flavor.x)`. `AppConfig` is still loaded from `--dart-define-from-file=env/<flavor>.json`; the flavor passed by the entrypoint must match the file's `FLAVOR` value, otherwise startup fails with a clear error.
- Why: IDE run configs and native flavors can target an entrypoint; mismatch protection avoids running prod config in a dev build.

## D-019 — design_system/ replaces core/widgets and core/themes (location superseded by D-026)
- Decision: tokens, theme, responsive helpers and all shared widgets move to `lib/design_system/` (later moved, see D-026). `core/` has no UI.
- Why: one obvious home for every UI primitive (hard rule 8).

## D-020 — Broad widget library + live showcase page
- Context: owner wants a rich set of custom widgets covering what apps typically need, good-looking by default, and one page to try them all quickly.
- Decision: the design_system catalog is expanded and split into disjoint folders; `lib/features/showcase/` hosts the gallery, registered only in dev/staging. A barrel `design_system/widgets/widgets.dart` exists for the showcase only (widgets import each other by file path).
- Why: features get one import and one look.
- Rejected: one giant monolithic widget file; third-party UI kits (inconsistent look, lock-in).

## D-021 — cached_network_image for AppImage
- Decision: add `cached_network_image` (MIT; latest stable at the time) behind `AppImage`; features never use it directly.
- Why: disk + memory cache, placeholders, error handling; writing our own disk cache is far more than 30 lines.
- Rejected: `Image.network` (no disk cache), own implementation.

## D-022 — Platforms: Android and iOS only
- Decision: the template is a mobile app: `android/` and `ios/` are tracked (ios generated with `flutter create --platforms=ios`, org `com.example`, renamed by `tool/rename_app`). Web, macOS, Windows, Linux are not part of the template.
- Why: every checklist item (FCM, permissions, biometrics, deep links, store releases) is mobile; fewer native folders to maintain.
- Rejected: all six platforms.

## D-023 — Strings in design_system widgets (avoids shared generated files) (superseded by D-037)
- Context: several widget families need a few localized labels (close, cancel, confirm, show password…) and would all edit `assets/translations/*.json` and the generated `lib/generated/*.g.dart`.
- Decision: every widget family keeps its key constants in its own `*_strings.dart` (e.g. `overlays_strings.dart`: `const closeKey = 'ds_overlays.close';`) and resolves them with `.tr()`; widgets also accept an optional override parameter for each label. Each family adds its keys to BOTH `ar.json` and `en.json` under ONE distinct top-level object (`ds_buttons`, `ds_inputs`, `ds_selection`, `ds_overlays`, `ds_feedback`, `ds_display`, `ds_layout`) appended at the end of the file. Generated files are regenerated once after merging.
- Why: no two branches edit the same generated file; a merge conflict can only occur in the JSON tail.
- Rejected: one central strings change blocking all widgets.

## D-024 — dotenv config and automatic debug/release flavor (supersedes D-006 and D-018)
- Context: owner finds `--dart-define-from-file` + three entrypoints too heavy; wants plain `flutter run` and a clear debug/release split.
- Decision: use `flutter_dotenv` (MIT; latest stable at the time). Files `env/dev.env`, `env/staging.env`, `env/prod.env` are real (git-ignored, bundled as assets) and `env/*.env.example` are committed; first setup step is copying the examples. The flavor is chosen in code in ONE place (`Flavor.current`): `kReleaseMode ? Flavor.prod : Flavor.dev`. Staging is the only explicit case: `lib/main_staging.dart` calls `bootstrap(Flavor.staging)`. `lib/main.dart` calls `bootstrap(Flavor.current)`. `bootstrap` loads `env/<flavor>.env` via dotenv and passes the map to `AppConfig.fromMap` (validation unchanged). The `FLAVOR` key disappears from env files; `AppConfig.ensureFlavor` is removed. Only `core/config` may touch `dotenv`/`fromEnvironment`.
- Why: simplest developer experience; debug builds can never accidentally use prod config and release builds can never use dev config.
- Trade-off recorded: dotenv values are bundled in the app, so they must never be real secrets (a client app cannot keep secrets anyway: API keys that must stay private belong on the server). Real secrets are still never committed (hard rule 5: real env files are git-ignored).
- Rejected: keeping dart-define (friction); committing real env files (rule 5).

## D-025 — Component size tokens and OTP direction exception
- Decision: component sizes (button heights 40/48/56, icon sizes, min target 48 dp, OTP box size) live in `design_system/tokens/app_sizes.dart` (`AppSizes`, a field of `AppTokens`); `searchDebounce` (300 ms) lives in `AppDurations`. Validators in `core/utils` return a `ValidationError` enum; the design_system maps it to localized text. `AppOtpField` is the ONLY place allowed a hard-coded `TextDirection.ltr` (digit order must stay left-to-right in RTL), with an explanatory comment.
- Why: no numeric sizes outside tokens; `core/` must not depend on UI or localization of widgets.

## D-026 — design_system lives inside core (supersedes the top-level folder of D-019/D-015)
- Decision (owner instruction): everything is under `lib/core/`; `design_system/` moved to `lib/core/design_system/` (tokens, theme, responsive, widgets). Import path `package:riverpod_core/core/design_system/...`. Rule: non-UI core folders never import `core/design_system/`.
- Why: owner wants one `core` root and no extra top-level folders.
- Rejected: top-level `lib/design_system/`.

## D-027 — video_player for AppVideoPlayer
- Decision (owner request: a video controller playing a video): add `video_player` (official flutter.dev plugin, BSD-3; latest stable at the time) behind `AppVideoPlayer` in `core/design_system/widgets/media/`. Features never use `video_player` directly. Custom controls (not Chewie): play/pause, seek bar, elapsed/total time, mute, speed, fullscreen toggle, buffering/error states, auto-hide.
- Why: official, maintained, covers Android/iOS; controls are ~300 lines of our own and match the design system.
- Rejected: `chewie` (extra dependency with its own look), `better_player` (unmaintained).

## D-028 — Reference (demo) features
- Decision: two generic demo features ship with the template and double as the source for the `.fttemplates/feature` scaffold (`tool/new_feature.dart`): `features/showcase` (the component gallery) and `features/videos` (a complete feature: model, mock remote source, repository, providers, list page + player page, all 8 data states, tests). Both are registered only in dev/staging flavors, contain no app-specific names, and can be deleted without touching anything else (nothing imports them).
- Why: a complete working example is the best documentation of ARCHITECTURE.md; the mock source lets every data state be demonstrated without a backend.
- Rejected: documentation-only examples (drift from code).

## D-029 — Sample videos and YouTube
- Context: owner asked for sample videos (YouTube or anywhere) to try the player.
- Decision: `video_player` plays direct media files (MP4) and HLS (`.m3u8`) only; YouTube page links cannot be played by it (they need a WebView/iframe plugin and have ToS limits) and are out of scope. The demo list uses public test media verified with HTTP 200 on 2026-10-16: `https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4`, `.../bee.mp4`; `https://test-videos.co.uk/vids/{bigbuckbunny,sintel,jellyfish}/mp4/h264/720/{Big_Buck_Bunny,Sintel,Jellyfish}_720_10s_5MB.mp4`; HLS `https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_4x3/bipbop_4x3_variant.m3u8` and `.../img_bipbop_adv_example_ts/master.m3u8`. The Google `gtv-videos-bucket` samples return 403 and are not used. The URLs live in ONE file (`features/videos/data/sources/sample_videos.dart`) so they can be replaced.
- Why: reliable demo content without a backend; honest about what the plugin supports.
- Rejected: embedding YouTube via WebView in the core player.

## D-030 — Digit policy
- Decision: numbers, dates and percentages use Latin digits and ASCII separators in both languages by default (`AppFormatters` normalises intl output). A persisted flag `useArabicIndicDigits` switches Arabic-locale output to Arabic-Indic digits and never affects English (with the preference and wiring in `PrefsStorage`).
- Why: consistent prices, IDs and phone numbers; apps that want Arabic-Indic digits opt in.
- Rejected: always Arabic-Indic.

## D-031 — core/design_system may import core/connectivity and core/errors
- Decision: `AsyncValueView`/`OfflineBanner` read `connectivityProvider`; error widgets read `AppException`. So `core/design_system` may import `core/connectivity`, `core/errors`, `core/utils` (supersedes the narrower rule in ARCHITECTURE.md). `copyWithPrevious` is internal in riverpod 3.4.x: STATE_AND_DATA.md examples use `AsyncLoading<T>().copyWithPrevious(state)` only through the helper in `core/utils` created when first needed, or the notifier keeps `state` and flags `isRefreshing` itself.
- Why: the widgets need them; keeps the data-state logic in one widget.

## D-032 — No silent provider retries
- Decision: the root container disables Riverpod's automatic retry of failing provider builds (`retry: (_, _) => null`). Network retries are done only by the Dio retry interceptor (idempotent requests, backoff); user-visible retry is an explicit action (ErrorState retry button / `ref.invalidate`).
- Why: double retry layers hide errors, delay error states and repeat non-idempotent work.

## D-033 — image_cropper and file_picker
- Decision: add `image_cropper` (BSD-3, active, native UCrop/TOCropViewController, themed from the design system) and `file_picker` (MIT) behind `MediaService`; features never import them. Latest stable versions are recorded in `pubspec.lock`. `image_picker`, `flutter_image_compress`, `permission_handler` are already dependencies. QR scanning (`mobile_scanner`) stays optional/backlog.
- Why: crop and file picking are checklist items and need native UIs; each is a small, standard plugin.
- Rejected: `crop_your_image` (pure Dart, heavy on the UI thread), own file picking.

## D-034 — hive_ce is the only local store (owner instruction; supersedes D-004)
- Decision: `hive_ce` + `hive_ce_flutter` (maintained community fork of Hive; permissive licence, BSD-3 / Apache-2.0 as shipped in its LICENSE file; latest stable at the time) replaces BOTH `shared_preferences` and Drift: settings (theme, locale-independent flags, onboarding), the stale-while-revalidate cache and any structured offline data live in Hive boxes. `flutter_secure_storage` stays for tokens/secrets only. `shared_preferences`, `drift`, `drift_flutter`, `drift_dev` are removed from pubspec. The locale is NOT stored by us: `easy_localization` already persists and switches it.
- Why: owner wants one simple store already familiar to the team; no SQL layer or codegen for a key-value/cache workload.
- Trade-offs recorded: no relational queries or migrations framework (acceptable for settings and cache; revisit with a new DECISION if an app needs SQL).
- Rejected: keeping Drift for the cache (second store), shared_preferences (second store).

## D-035 — Localization is easy_localization only (supersedes an earlier locale controller and the D-030 persistence)
- Context: an earlier change added `lib/l10n/` with a `LocaleController` and prefs persistence that duplicated easy_localization (which already persists with `saveLocale: true`, switches with `context.setLocale` and supports plurals). Owner objected.
- Decision: no `lib/l10n/` folder and no locale controller. Locale = `context.locale` / `context.setLocale` from easy_localization. Only pure formatting helpers remain, in `lib/core/utils/formatting/` (`AppFormatters` via `context.formatters`, `pluralText`, `relativeTime`); their translation keys live under the top-level `common` object. The digit flag stays a constructor parameter (Latin digits by default, D-030) with no persistence.
- Why: one localization mechanism; less code.

## D-036 — Everything under core; pages own their routeName (owner instructions; supersedes the app/ folder of D-015 and the former `AppPaths` class)
- Decision: there is no `lib/app/` folder. App wiring lives in `lib/core/`: `core/bootstrap/`, `core/app/`, `core/router/` (appRouterProvider, typed routes, guards, shell), `core/startup/` (splash). `lib/` root only has `main.dart`, `main_staging.dart`, `features/` and generated folders. Every page file contains ONE page and declares `static const routeName = '/page-name'`; no `AppPaths` class. Pages live in their feature (`features/<f>/presentation/pages/`), never grouped in a shared file.
- Why: owner wants one `core` root and the page, its route and its file together.

## D-037 — Translations: ONLY generated LocaleKeys (owner rule; supersedes the per-family string-constant files of D-023)
- Decision: user text is always `LocaleKeys.some_key.tr()` (or `.plural`) from `lib/generated/locale_keys.g.dart`. Never `'a.b'.tr()` with a string literal and never hand-written key-constant files (`*_strings.dart`). Agents add keys to BOTH JSON files, run the two easy_localization generation commands from `build.sh`, `dart format lib/generated`, and COMMIT the regenerated files with their change. When several branches touch `lib/generated/*.g.dart`, resolve the conflict by regenerating after the merge. A guard test (`test/translations/no_literal_keys_test.dart`) fails when `.tr()` is called on a string literal anywhere under `lib/`.
- Why: compile-time-checked keys, rename-safe, one mechanism.

## D-038 — Cache-first for every read feature, with retention (owner rule)
- Decision: every feature that reads data is cache-first through the ONE helper in `core/storage/cache/` (Hive box, D-034): (1) emit the cached value immediately (if any), flagged `stale` when older than the entry `ttl`; (2) revalidate in the background (conditional request with `etag`/`If-None-Match` when the API supports it); (3) if the server data is unchanged (304 or identical payload hash) keep serving the cache and do NOT re-emit or rewrite the value; if it changed, write the cache and emit the fresh value; (4) on failure keep serving the cache (`stale`/`offline` state), show an error only when there is no cache. Writes (create/update/delete) update or invalidate the affected cache keys. User-scoped keys include the user id; logout clears the box.
- Retention (performance): each entry stores `savedAt`, `lastAccessedAt`, `ttl` (freshness) and `maxAge` (eviction age, days). The cache is pruned (a) at startup, off the critical path, (b) when the app resumes after more than 24h, (c) when the box exceeds a configurable entry/size cap (least recently accessed first). Defaults live in one `CachePolicy` (per-data-type presets: `short` minutes, `medium` hours, `long` days, `static` weeks) so an app tunes them in one place; features pick a preset and never hand-roll expiry.
- Why: instant screens, offline resilience, fewer requests, and a bounded cache so big apps do not slow down or fill the disk.
- Applies to: the videos reference feature, auth profile data, and every feature scaffolded by `tool/new_feature.dart`.

## D-039 — Notifications: accepted deviations
- Decision: (1) `firebase_push_backend.dart` may keep the deprecated `getToken`/`onTokenRefresh`/`deleteToken` of firebase_messaging 17, because the replacement `register()` returns an installation id, not the FCM token servers need; revisit when Firebase offers a token-returning replacement. (2) Channel switches stay stored as the string list `user.notifications.disabledChannels`. (3) The notification permission flow uses its own presenter provider for now; unifying it with `PermissionService` (adding `AppPermission.notifications` + the shared rationale dialog) is a possible follow-up. (4) The auth feature must call and await `notificationLogoutProvider` before `clearUserData`.
- Why: documented limits of the platform API.

## D-040 — Remote config is our own endpoint, not firebase_remote_config
- Decision: force update / maintenance / feature flags come from ONE JSON endpoint (`AppConfig.remoteConfigPath`, default `/app/config`) read through Dio with the cache-first helper (D-038, `static` preset fallback so the app still starts offline). No `firebase_remote_config` package.
- Why: vendor neutral (the template must work without Firebase), no new dependency, same networking/cache/error stack as everything else.
- Rejected: firebase_remote_config (ties every app to Firebase and fetch throttling).

## D-041 — Packages for share, review, app info and biometrics; no root/jailbreak check
- Decision: add `share_plus` (BSD-3), `in_app_review` (MIT), `package_info_plus` (BSD-3), `local_auth` (BSD-3), each behind one core service; latest stable versions are recorded in `pubspec.lock`. Screenshot blocking is our own small MethodChannel (Android `FLAG_SECURE`; iOS cover view when the app resigns active), not a package. Root/jailbreak detection is NOT built: client-side checks are unreliable and give false confidence; apps needing it add a vetted attestation service through a new DECISION.
- Why: each is the standard maintained plugin for a native capability; 30 lines of channel code beat a heavy dependency (rule 11).

## D-042 — Crashlytics + Firebase Analytics, strictly optional; the template runs with ZERO project data (owner rules)
- Owner rule: this repo is a TEMPLATE. It must behave like a real app but contain no project data: no Firebase files, no keys, no endpoints. Every service is ready; an app only drops in its own config. A fresh clone must build and run with `flutter run` after copying `env/*.env.example`.
- Decision: crash reporting = Firebase Crashlytics (`firebase_crashlytics`, BSD-3), analytics = `firebase_analytics` (BSD-3), each behind the existing `CrashReporter` / `AnalyticsService` interfaces in `core/crash` and `core/analytics`. Firebase init is optional: `Firebase.initializeApp()` failure or missing config → the Noop implementations, one log line, app unaffected. Collection is OFF in debug/dev, ON in release, with a runtime consent switch. Native builds must not need `google-services.json`: the Google Services and Crashlytics Gradle plugins are applied only when the file exists; the iOS Crashlytics run-script phase skips when `GoogleService-Info.plist` is absent. `firebase_core` already present.
- Why: owner chose Crashlytics (Firebase is already in the project for auth/push). Sentry stays a documented alternative behind the same interface.

## D-043 — No native flavors by default; mobile only; QR scanner not included
- Decision: no Android `productFlavors` / iOS schemes in the template, because they make plain `flutter run` fail without `--flavor`. Environments stay `Flavor.current` (debug=dev, release=prod) + `main_staging.dart` (D-024). The root `README.md` ("Start a new app from this template") explains how an app adds native flavors if it needs different bundle ids per environment. Platforms are android + ios only (no web/desktop folders). QR scanning (`mobile_scanner`) is not included (optional, app-specific, heavy native dependency); apps add it through a DECISION.
- Why: zero-friction start is the point of the template.

## D-044 — Retire the project-management process; keep only binding docs (owner instruction)
- Context: the template is complete. The task list, per-task reports, completeness checklist, Lead/worker/worktree workflow and the new-app guide were project management, not rules.
- Decision: `ai-docs/` keeps only architecture, rules, conventions, design system, networking, state/data, testing, notifications, Firebase, deep links and this log. The new-app steps live in the root `README.md` ("Start a new app from this template"). Changes are made on a small branch off `main`, run the gate from `CLAUDE.md`, and update the doc that owns the rule when behaviour changes. Questions go to the owner. This supersedes D-014 and the Lead/worker parts of D-001 and D-011.
- Why: an AI or engineer should read only what it must follow; history lives in version control.
- Rejected: keeping the task list and reports as an archive (they drift and cite files that no longer exist).

## D-045 — Temporary UPGRADE_PLAN.md (owner instruction; temporary exception to D-044)
- Context: the owner started a multi-phase upgrade (cleanup, security, performance, architecture and modules, CLI, brand and UI) and asked for the plan to live in the repo.
- Decision: `UPGRADE_PLAN.md` in the repo root holds the owner's plan, word for word. It is a process document, so it is a temporary exception to D-044. It is deleted when all phases are done. It is not a rule: rules still come only from `CLAUDE.md` and `ai-docs/`, and every change the plan asks for goes through those docs (and a DECISION where needed). `ai-docs/MODULES_AUDIT.md` is a describe-the-code audit, also not a rule.
- Why: every session works from the same plan text without the owner pasting it again.
- Rejected: keeping the plan only in chat (lost between sessions).

## D-046 — Mock sign-in in the dev flavor only (owner instruction)
- Context: `authUseMockSource = true` was a plain constant, so every flavor, prod included, signed in through `MockAuthSource` until someone edited it (`ai-docs/MODULES_AUDIT.md` P-02 / S-01).
- Decision: `authRemoteSourceProvider` returns `MockAuthSource` only when `authUseMockSource` is true AND `AppConfig.flavor` is `Flavor.dev`. Staging and prod always use `HttpAuthRemoteSource` with `AuthEndpoints`, whatever the constant says. A guard test (`test/features/auth/auth_source_selection_test.dart`) checks the three flavors.
- Why: a staging or release build can never ship fake sign-in; dev still runs with no backend.
- Rejected: failing the release build while the constant is true (blocks a release that uses staging/prod endpoints for nothing); a new env key (one more place to get wrong, and env files are not checked by the compiler).

## D-047 — material_ui and cupertino_ui replace the SDK Material/Cupertino imports (owner approved)
- Context: Flutter 3.47 deprecates `package:flutter/material.dart` and `package:flutter/cupertino.dart` in favour of the `material_ui` and `cupertino_ui` packages (flutter/packages). The owner ran `dart fix --apply --code=migrate_design_widgets` (commit 7a991b1); it added both packages and rewrote the imports.
- Decision: dependencies `material_ui` (1.14.0, latest stable at the time, BSD-3) and `cupertino_ui` (1.1.8, latest stable at the time, BSD-3). Code, tests and the `.fttemplates` scaffold import `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`. Every `MaterialApp` (the app and the test harnesses) takes `appLocalizationDelegates(context)` from `core/localization/app_locales.dart`: easy_localization's delegate plus `GlobalMaterialLocalizations.delegates` from `material_ui`. easy_localization's `context.localizationDelegates` is forbidden: it lists the `flutter_localizations` delegates, which do not serve `material_ui` widgets (Arabic then had no Material/Cupertino strings and 136 tests failed). A guard test (`test/core/localization/app_localization_delegates_test.dart`) checks both. CI pins Flutter 3.50.0 (`material_ui` needs Flutter >= 3.47).
- Why: the SDK imports are deprecated and will be removed; the packages are the official replacement and version independently of the SDK.
- Rejected: staying on the deprecated imports (183 deprecation infos, removal later); `MaterialUiCompatibilityBridge` (only for third-party code that still uses the SDK Material types).

## D-048 — No backup, encrypted cache, redacted crash reports (Phase 1 security: S-02, S-03, S-04)
- Context: `ai-docs/MODULES_AUDIT.md` S-02 (Android backed up the Hive files and prefs), S-03 (the cache box was plain on disk) and S-04 (the crash reporter got the raw error text).
- Decision:
  1. Android: `android:allowBackup="false"`, `android:fullBackupContent="false"` and `res/xml/data_extraction_rules.xml`, which excludes every domain from cloud backup and device transfer (Android 12+ ignores `allowBackup` for device transfer). A guard test in `test/tool/native_setup_test.dart`.
  2. The Hive `cache` box is opened by `openCacheBox` (`core/storage/hive_boxes.dart`) with `HiveAesCipher` (AES-256, from `hive_ce`, no new package). The 32-byte key is in secure storage (`SecureKeys.cacheEncryptionKey`), created on first use. Logout deletes it with every other secret, so the next start uses a new key. A new key deletes the old file first; a file that fails to open is deleted and created again; a failing keystore still opens an encrypted box with a key for this run only. The cache is always refetchable (D-038), so starting empty is safe. The `settings` box stays plain and must never hold personal data.
  3. `FirebaseCrashReporter` sends `RedactedError` (the error's text through `AppLogger.redact`), a redacted reason, redacted breadcrumbs and redacted string custom keys. `AppLogger.redact` also masks emails and `+` phone numbers (local numbers without `+` are not detected).
- Why: data that leaves the device (backups, crash reports) or sits on it (cache) must not expose tokens or personal data.
- Rejected: selective backup rules (every new store would need a rule; a template should default to nothing); encrypting the settings box too (startup cost for data that is not personal); `flutter_secure_storage` for cached payloads (size limits, slow); scrubbing in Crashlytics settings (server-side, too late).

## D-049 — Android toolchain for Flutter 3.50.0: Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20
- Context: after the CI pin to Flutter 3.50.0 (D-047) every Android build failed: Flutter 3.50's `DependencyVersionChecker` refuses Gradle < 9.3.1, AGP < 9.1.1 and Kotlin Gradle Plugin < 2.4.10; the project had Gradle 8.14.3, AGP 8.11.1, Kotlin 2.4.0.
- Decision: Gradle wrapper 9.5.0, AGP 9.3.1, Kotlin Gradle Plugin 2.4.20: the versions in the Flutter 3.50.0 app template (`flutter_tools/lib/src/android/gradle_utils.dart`) and its "no warning" thresholds. Nothing else changes: `gradle.properties` already has the template's `android.newDsl=false` and `android.builtInKotlin=false`; JDK 17, `compileSdk` 37 and `minSdk` 24 stay. Verified: `flutter build apk --debug`, and for release, without signing keys, the Gradle tasks `compileFlutterBuildRelease`, `processReleaseManifest`, `mergeReleaseResources`, `compileReleaseKotlin`, `minifyReleaseWithR8`.
- Known warnings (not failures in 3.50): the app and seven plugins apply the Kotlin Gradle Plugin; Flutter asks for the Built-in Kotlin migration before a future release. The app migration is its own task.
- Why: the minimum to build again, on the versions Flutter itself tests.
- Rejected: the bare minimums (Gradle 9.3.1, AGP 9.1.1, Kotlin 2.4.10), which build with deprecation warnings and are the next ones Flutter will refuse; the Built-in Kotlin migration now (not required by 3.50, touches `app/build.gradle.kts` and Firebase plugin wiring).

## D-050 — iOS keychain: this device only, migrated without logging anyone out (S-15)
- Context: `ai-docs/MODULES_AUDIT.md` S-15. Secrets used the default keychain accessibility (`WhenUnlocked`, not `ThisDeviceOnly`), so tokens and the cache key could move to another device through an encrypted backup.
- Decision: `SecureStorage.platform()` uses `secureStorageIOSOptions`: `KeychainAccessibility.first_unlock_this_device`, `synchronizable: false`. Every stored key is listed in `SecureKeys.all`. `migrateSecureStorage` (`core/storage/secure_storage_migration.dart`) runs once in bootstrap before anything reads a secret: it reads each key and writes it back, then stores `PrefKeys.secureStorageMigration` in the settings box. Existing users stay signed in: `flutter_secure_storage_darwin` (0.4.3) reads an item under every accessibility level when the requested one does not match, and its write deletes the old item before adding the new one (verified in the plugin source). A keystore failure skips the migration and it runs again on the next start.
- Hive files stay in the documents directory and are still in iCloud/device backups. With D-048 the cache box is AES-encrypted and its key now never leaves the device, so a restored cache file cannot be read (a missing key deletes it); the settings box holds no personal data. Excluding the folder from backup would need native code and moving the files would risk existing users' settings, so neither is done.
- Why: secrets stay on the device they were created on; available after the first unlock so background work (push) can read them.
- Rejected: `unlocked_this_device` (secrets unreadable while the phone is locked, breaks background refresh); `passcode` (removes the item when the passcode is turned off); a lazy migration on the next write (the cache key is never written again).

## D-051 — Generated code lives in `generated/` folders (supersedes D-003)
- Context: with D-003 every folder mixed sources with `*.g.dart` / `*.freezed.dart` files. D-003 rejected `generated/` folders only because the old `build.yaml` listed four directories by hand. `build_config` capture groups (`{{dir}}`, `{{file}}`) express the redirect once for every folder.
- Decision: `lib/<dir>/foo.dart` generates `lib/<dir>/generated/foo.g.dart` and `lib/<dir>/generated/foo.freezed.dart`; the source declares `part 'generated/foo.g.dart';`. `build.yaml` sets `build_extensions` `'^lib/{{dir}}/{{file}}.dart'` on `source_gen|combining_builder` (which writes the `json_serializable`, `riverpod_generator` and `go_router_builder` output) and on `freezed`; there is no per-folder or per-feature path list. `riverpod_generator`'s name options are written out with their current defaults (`""` prefixes, `Provider` suffixes; `riverpod_analyzer_utils` `BuildYamlOptions`), so no provider name changed (all 110 generated provider variables compared before and after) and a package bump cannot rename them silently. `.fttemplates` emits the same `part` lines. `lib/generated/` (easy_localization output) stays where it is. `test/tool/generated_folders_test.dart` fails if a `*.g.dart` / `*.freezed.dart` file under `lib/`, `test/` or `integration_test/` is not directly inside a `generated/` folder, or if a `part` directive in `lib/` or `.fttemplates/` does not point into `generated/`.
- Limit: a file directly in `lib/` (no sub-folder) does not match `lib/{{dir}}/…`; today no such file has a `part`. Put annotated code in a sub-folder.
- Why: sources and generated code are separated in every folder, for every current and future feature, with one rule. Verified on builder versions build_runner 2.16.2, source_gen 4.3.1, freezed 4.0.2, json_serializable 6.14.1, riverpod_generator 4.0.9, go_router_builder 4.5.0.
- Rejected: D-003's files beside the source (owner rule: permanent `generated/` folders); per-folder redirects (break for every new folder, the reason D-003 existed).

## D-052 — Golden tests run on macOS, not Ubuntu CI
- Context: the Ubuntu CI test run reports pixel mismatches in golden tests while those same goldens pass locally on macOS. The Ubuntu gate used the same pinned Flutter version, and its 182 failed tests were all golden pixel comparisons.
- Decision: tag every golden test `golden`. Ubuntu CI runs `flutter test --coverage --exclude-tags golden`; developers run `flutter test --tags golden` on macOS as part of the gate. Keep golden files and comparison tolerances unchanged.
- Why: platform-specific rasterization makes cross-operating-system pixel comparisons unreliable; non-golden tests remain in the Ubuntu gate and goldens remain actively tested on macOS.
- Rejected: regenerating goldens or increasing tolerance, which would mask visual changes instead of addressing the platform mismatch.

## D-053 — The template ships complete; dependencies are removed by the generator, not by hand
- Context: P-05 and S-08 report `firebase_auth`, `google_sign_in` and `cloud_firestore` as dependencies nothing in `lib/` imports, and the iOS build failed on them: Swift Package Manager could not resolve `firebase_messaging` 17.0.0 (exact `firebase-ios-sdk` 13.0.0) together with `google_sign_in_ios` 6.3.8 (which pinned `GoogleSignIn-iOS` to `9.0.0..<10.0.0`).
- Owner decision (31 Dec 2026): the template must carry everything a normal app needs, ready to use, so nobody rebuilds auth or Firebase per project. What a given app does not need is removed by the generator in Phase 4 (`tool/create.dart --size small|medium|large`, and per-module add/remove), never by deleting dependencies from the shared template.
- Decision: keep `firebase_auth` and `google_sign_in` in `pubspec.yaml`. Fix the iOS build by moving `google_sign_in_ios` to 6.4.1, whose Swift package accepts `GoogleSignIn-iOS` `9.0.0..<11.0.0`, so Swift Package Manager can pick a 10.x that resolves alongside `firebase-ios-sdk` 13.0.0. `cloud_firestore` is not a dependency today; it comes in with the Firestore module in Phase 3 if the module needs it.
- Why: this keeps the template complete (owner rule) and still builds on iOS; P-05/S-08 stop being a defect of the template and become the Phase 4 generator's job.
- Verified: `flutter pub get` resolves `google_sign_in_ios` 6.4.1; `flutter analyze` clean; `flutter test --exclude-tags golden` passes for `test/core/auth`, `test/core/firebase` and `test/core/notifications` on this tree (the rest of the suite was green on the same sources, and CI runs the full gate). The iOS build itself needs the CI macOS runner to confirm.
- Rejected: removing the packages from the template (owner rejected: it defeats the point of the template); pinning `GoogleSignIn-iOS` below 10 through a Podfile override (works around the resolver instead of using the plugin version built for it).
