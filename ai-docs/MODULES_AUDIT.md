# MODULES AUDIT (2026-12-27, branch `docs/modules-audit`, based on `main` 94ca1db)

Input for the planned generator CLI (small / medium / large apps, optional modules).
This file describes the code as it is now. It is an audit, not a rule: nothing here changes
a DECISION. Every fix listed below needs its own branch, and some need a new DECISION.

Modules audited: networking, auth, cache, notifications, firebase, remote_config, video,
deep_links, app_lock.

Paths are relative to `lib/` unless they start with `test/`, `android/`, `ios/`, `tool/`,
`integration_test/` or `.fttemplates/`. Generated `*.g.dart` / `*.freezed.dart` files (in the `generated/` folder next to
a listed source since D-051) belong to that source and are not repeated.

---

## 0. Summary

- **No module can be removed today by deleting its folders.** The app wiring files
  `core/bootstrap/bootstrap.dart`, `core/app/app.dart`, `core/router/app_router.dart`,
  `core/router/routes.dart`, `core/router/guards/app_redirect.dart`, `core/router/app_shell.dart`
  and `core/startup/startup_controller.dart` import 7 of the 9 modules directly.
- There are three **import cycles** between modules: networking ↔ auth (`token_refresher.dart`
  → `session_controller.dart` → `dio_client.dart`), auth ↔ notifications
  (`session_controller.dart` → `notification_service_provider.dart` → `session_controller.dart`),
  and notifications → router → every feature (`notification_router_provider.dart` imports
  `core/router/routes.dart`).
- There is no single list of modules, and no switch. Nothing like a module flag exists in
  `AppConfig`, `pubspec.yaml` or the native projects.
- The gate is red on this checkout, but only because of the untracked
  `lib/features/product_orders/` and `test/features/product_orders 13-13-36-595/`
  (see §4, P-01 and §7).
- Security (§5): the top risks are mock sign-in in prod (S-01), Android backup of unencrypted
  Hive data (S-02, S-03) and unredacted crash reports (S-04). Performance (§6) is a static
  review only; nothing is measured yet.

---

## 1. Modules: files, packages, routes, native config, tests

### 1.1 networking
| | |
|---|---|
| Files | `core/network/dio_client.dart` (`dioProvider`, `refreshDioProvider`), `core/network/interceptors/{idempotency,auth,refresh_token,retry_backoff,logging,error_mapping}_interceptor.dart`, `core/network/session_events.dart`, `core/network/token_refresher.dart`, `core/network/pagination/{page,page_request,paginated_notifier,paginated_state}.dart`, `core/network/transfer/{upload_service,download_service,transfer_controller,transfer_progress}.dart`. Shared with the rest of core: `core/errors/error_mapper.dart` (imports `package:dio`) |
| Packages | `dio`, `uuid` (idempotency key only), `path_provider` (download; also used by media) |
| Routes | none |
| Config | `API_BASE_URL` (**required** by `AppConfig.fromMap`), `CONNECT_TIMEOUT_MS`, `RECEIVE_TIMEOUT_MS`, `LOG_LEVEL` (logging interceptor) |
| Native | `android.permission.INTERNET` (`AndroidManifest.xml`) |
| Tests | `test/core/network/**` (dio_client, token_refresher, pagination, transfer + `transfer_test_support.dart`), `test/core/errors/error_mapper_test.dart`, `test/helpers/fake_http_adapter.dart` |
| Consumers in lib | `core/auth/session_controller.dart` (`refreshDioProvider`), `features/auth/data/sources/auth_remote_source.dart`, `core/remote_config/remote_config_{provider,source}.dart`, `features/videos/data/{videos_repository,sources/videos_remote_source}.dart`, `core/notifications/registration/dio_push_token_registrar.dart`, `core/storage/cache/cached_repository_helper.dart` (through `error_mapper`), the `.fttemplates/feature` repository + remote source |
| Note | Pagination and transfer have **no consumer in `lib/`**; only their tests use them |

### 1.2 auth
| | |
|---|---|
| Files | core: `core/auth/{session_controller,session_epoch,auth_tokens,auth_endpoints}.dart`, `shared/models/auth_user.dart`. Feature: `features/auth/data/{auth_repository.dart,models/auth_requests.dart,models/auth_session.dart,sources/auth_remote_source.dart,sources/auth_mock_source.dart}`, `features/auth/providers/{login,register,forgot_password}_controller.dart`, `features/auth/presentation/pages/{login,register,forgot_password}_page.dart`, `features/auth/presentation/widgets/auth_layout.dart` |
| Packages | none of its own (`flutter_secure_storage` and `dio` come from storage and networking). `firebase_auth`, `google_sign_in` and `cloud_firestore` are in `pubspec.yaml` (D-012) but **no file in `lib/` imports them** |
| Routes | `LoginRoute`, `RegisterRoute`, `ForgotPasswordRoute` (`core/router/routes.dart`); sign-in redirect rules in `core/router/guards/app_redirect.dart` |
| Config | none (endpoints are constants in `core/auth/auth_endpoints.dart`, `authUseMockSource = true`) |
| Native | none |
| Translations | `auth.*` |
| Tests | `test/core/auth/session_controller_test.dart`, `test/features/auth/{auth_controllers,auth_pages,auth_source}_test.dart`, `auth_harness.dart`, `test/goldens/auth/**`, `test/core/router/{app_redirect,routes,app_router}_test.dart` (parts), `integration_test/app_flow_test.dart` (sign-in steps) |
| Consumers | router (`app_router`, `app_redirect`), `core/startup/startup_controller.dart` (`restore()`), `core/notifications/{notification_service_provider,routing/notification_router_provider}.dart`, `core/network/token_refresher.dart`, `features/more/presentation/pages/more_page.dart` (logout + `authRepositoryProvider`) |

### 1.3 cache
| | |
|---|---|
| Files | `core/storage/cache/{cache_policy,cache_store,cache_result,cached_repository_helper,cache_pruner,cache_prune_scheduler}.dart`. Shared with the rest of storage: `core/storage/hive_boxes.dart` (`cacheBoxProvider`), `core/storage/clear_user_data.dart`, `PrefKeys.lastCachePrune` in `core/storage/prefs_storage.dart` |
| Packages | `hive_ce` (shared with settings), `hive_ce_flutter` (opened in bootstrap). Through `error_mapper` it also depends on `dio` |
| Routes / native / config | none |
| Tests | `test/core/storage/cache_store_test.dart`, `test/core/storage/cache/{cache_pruner,cache_prune_scheduler,cached_repository_helper}_test.dart`, `test/core/storage/clear_user_data_test.dart`, `test/helpers/fake_prefs_storage.dart` (builds a `CacheStore`) |
| Consumers | `core/bootstrap/bootstrap.dart` (opens the cache box, starts `cachePruneSchedulerProvider`), `core/auth/session_controller.dart` (logout), `core/remote_config/*` (D-040), `features/videos/data/videos_repository.dart`, `.fttemplates/feature` repository (D-038 makes it mandatory for every read feature) |

### 1.4 notifications
| | |
|---|---|
| Files | `core/notifications/**` (59 files: facade, providers, `channels/`, `local/`, `models/`, `permission/`, `push/`, `registration/`, `routing/`, `settings/`, `notification_label_sync.dart`) and `core/device/{device_info,device_info_source,device_info_plus_source,device_info_provider}.dart` (its only consumer is notifications) |
| Packages | `firebase_messaging`, `firebase_core` (`push_background_handler.dart`), `flutter_local_notifications`, `flutter_native_timezone_latest`, `timezone`, `device_info_plus`, `url_launcher` (taps with `url`), `permission_handler` (through `core/permissions`) |
| Routes | none of its own; taps resolve through `routeForDeepLink` in `core/router/routes.dart` |
| Prefs keys | `user.notificationsEnabled`, `user.notifications.disabledChannels` |
| Translations | `notifications.*`, `ds_permissions.notifications*` |
| Native, Android | `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, `WAKE_LOCK`; FCM meta-data `default_notification_channel_id` / `default_notification_icon`; 3 `flutter_local_notifications` receivers; `res/drawable/ic_notification.xml`; `isCoreLibraryDesugaringEnabled` + `desugar_jdk_libs` in `android/app/build.gradle.kts`; `MainActivity.kt` channel `flutter_alarm_check` (see P-10) |
| Native, iOS | `Runner.entitlements` `aps-environment`; `Info.plist` `UIBackgroundModes = remote-notification`; `AppDelegate.swift` `UNUserNotificationCenter.current().delegate = self`; Podfile `PERMISSION_NOTIFICATIONS=1` |
| Tests | `test/core/notifications/**` (11 files), `test/core/device/device_info_provider_test.dart`, `test/helpers/fake_notification_backends.dart` |
| Consumers | `core/bootstrap/bootstrap.dart` (`initialize()`), `core/app/app.dart` (`NotificationLabelSync`), `core/router/app_router.dart` (tap router + deep-link queue), `core/auth/session_controller.dart` (`notificationLogoutProvider`) |

### 1.5 firebase (Crashlytics + Analytics, D-042)
| | |
|---|---|
| Files | `core/firebase/{firebase_bootstrap,observability_init,collection_consent}.dart`, `core/crash/{crash_backend,firebase_crash_reporter}.dart`, `core/analytics/{analytics_backend,firebase_analytics_service}.dart`. The interfaces are NOT part of the module and must stay: `core/crash/crash_reporter.dart`, `core/analytics/analytics_service.dart`, `core/analytics/analytics_route_observer.dart` |
| Packages | `firebase_core`, `firebase_crashlytics`, `firebase_analytics` (and `firebase_messaging` through notifications) |
| Routes | none (`analyticsRouteObserverProvider` is added to the router's `observers`) |
| Config | `ENABLE_CRASH_REPORTING`, `ENABLE_ANALYTICS`, `CRASH_DSN` (parsed, unused by Firebase) |
| Prefs keys | `settings.collectionConsent` |
| Native, Android | `android/settings.gradle.kts` (`com.google.gms.google-services`, `com.google.firebase.crashlytics`, `apply false`), `android/app/build.gradle.kts` (applied only when `google-services.json` exists) |
| Native, iOS | `ios/Runner.xcodeproj/project.pbxproj` build phase "Crashlytics symbol upload (optional)" |
| Tests | `test/core/firebase/firebase_bootstrap_test.dart`, `test/core/crash/crash_reporter_test.dart`, `test/core/analytics/analytics_service_test.dart`, `test/helpers/{fake_crash_reporter,fake_analytics}.dart` |
| Consumers | `core/bootstrap/bootstrap.dart` (`initObservability`), `core/crash/crash_reporter.dart` and `core/analytics/analytics_service.dart` **import the Firebase classes to pick the implementation**, `core/notifications/notification_providers.dart` (`firebaseAvailableProvider`) |

### 1.6 remote_config (force update, maintenance, flags, D-040)
| | |
|---|---|
| Files | `core/remote_config/{remote_config,remote_config_source,remote_config_repository,remote_config_provider,app_gate,app_version}.dart`; feature `features/app_gate/{providers/app_gate_providers.dart,presentation/pages/force_update_page.dart,presentation/pages/maintenance_page.dart,presentation/widgets/soft_update_banner.dart}` |
| Packages | none of its own (`dio`, `hive_ce` through networking + cache; `url_launcher` for the store link; `package_info_plus` through `core/app_info`) |
| Routes | `ForceUpdateRoute`, `MaintenanceRoute`; gate rule in `app_redirect.dart`; `SoftUpdateBanner` inside `core/router/app_shell.dart` |
| Config | `REMOTE_CONFIG_PATH`, `REMOTE_CONFIG_MOCK`, `APP_VERSION` |
| Prefs keys | `app.remoteConfig.dismissedUpdates` |
| Translations | `app_gate.*` |
| Native | none |
| Tests | `test/core/remote_config/**` (4 files), `test/features/app_gate/app_gate_pages_test.dart`, `test/goldens/app_gate/**`, parts of `test/core/router/*` and `test/core/startup/startup_controller_test.dart`, `integration_test/helpers/flow_setup.dart` (mock source override) |
| Consumers | `core/startup/startup_controller.dart` (waits up to 3 s), `core/router/app_router.dart` (`appGateStatusProvider` refresh), `app_redirect.dart`, `app_shell.dart` |

### 1.7 video (player primitive + reference feature)
| | |
|---|---|
| Files | design system: `core/design_system/widgets/media/app_video_{backend,controller,controls,labels,overlays,player,seek_bar,source}.dart` (re-exported by `core/design_system/widgets/widgets.dart`). Feature (D-028): `features/videos/**` (models, mock + remote sources, `sample_videos.dart`, repository, 5 providers, 2 pages, 7 widgets) |
| Packages | `video_player` (only `app_video_backend.dart`) |
| Routes | `VideosRoute`, `VideoDetailRoute` (dev/staging only, `_devOnlyRedirect`); `'videos'` row in `routeForDeepLink` |
| Translations | `ds_media.*`, `videos.*` |
| Native | none of its own (`INTERNET`). Possibly `NSMicrophoneUsageDescription` and `PERMISSION_MICROPHONE` (see P-14) |
| Tests | `test/core/design_system/widgets/media/**` (player, controller, backend factory, goldens, `fake_video_backend.dart`), `test/features/videos/**`, `test/goldens/videos/**`, `test/goldens/media/**`, `test/features/showcase/showcase_page_test.dart`, `integration_test/{app_flow_test,screens_test}.dart`, `integration_test/helpers/flow_setup.dart` |
| Consumers | `core/router/routes.dart`, `features/home/presentation/pages/home_page.dart` (`VideosRoute` tile), `features/showcase/presentation/{pages/showcase_page.dart,widgets/media_section.dart}`, `widgets.dart` barrel |

### 1.8 deep_links
| | |
|---|---|
| Files | `core/router/deep_link.dart` (`deepLinkHost`, `deepLinkScheme`, `parseAppLink`, `routeForAppLink`, `deepLinkRedirect`). The mapping `routeForDeepLink` sits in `core/router/routes.dart` and is **shared with notifications** |
| Packages | none (go_router + `flutter_deeplinking_enabled`) |
| Routes | none of its own; maps `items`/`myEvents` → `ItemDetailRoute` (`features/items`, a placeholder page), `videos` → `VideoDetailRoute` |
| Native, Android | `flutter_deeplinking_enabled` meta-data + two `intent-filter`s (https `example.com` with `autoVerify`, scheme `riverpod-core`) on `MainActivity` |
| Native, iOS | `Info.plist` `CFBundleURLTypes` (`riverpod-core`) + `FlutterDeepLinkingEnabled`; Associated Domains NOT shipped (DEEP_LINKS.md) |
| Tooling | `tool/rename_app.dart` / `tool/lib/rename_app_logic.dart` (`--host`, scheme rewrite) |
| Tests | `test/core/router/deep_link_test.dart`, `test/core/router/app_router_test.dart` (queue/replay), `test/tool/native_setup_test.dart` (the four places agree), `test/tool/rename_app_test.dart` + fixtures |
| Consumers | `core/router/app_router.dart` (`deepLinkRedirect` in the redirect, `_rememberDeepLink` → notification router queue) |

### 1.9 app_lock (biometric lock + secure screen)
| | |
|---|---|
| Files | `core/security/{app_lock_controller,app_lock_overlay,biometric_service,secure_screen}.dart`, `core/design_system/widgets/security/app_lock_screen.dart`, `features/more/presentation/pages/security_settings_page.dart` |
| Packages | `local_auth` |
| Routes | `SecuritySettingsRoute`; tile `more-security` in `features/more/presentation/pages/more_page.dart` |
| Prefs keys | `settings.appLock` |
| Translations | `security.*` |
| Native, Android | `USE_BIOMETRIC`; `MainActivity` extends `FlutterFragmentActivity` (needed by `local_auth`); `MainActivity.kt` channel `riverpod_core/secure_screen` (`FLAG_SECURE`) |
| Native, iOS | `NSFaceIDUsageDescription`; `AppDelegate.swift` secure-screen channel + cover view |
| Tests | `test/core/security/**` (4 tests + `security_fakes.dart`), `test/features/more/security_settings_page_test.dart`, `test/goldens/more/security_settings_goldens_test.dart`, `test/goldens/more/lock_screen_*.png` |
| Consumers | `core/app/app.dart` (`AppLockOverlay` wraps every page), `routes.dart`, `more_page.dart`, `widgets.dart` barrel |

---

## 2. Dependencies

### 2.1 Module → module (lib only)
| From | To | Where |
|---|---|---|
| auth | networking | `session_controller.dart` (`refreshDioProvider`, `session_events`, `token_refresher`), `auth_remote_source.dart` (`dioProvider`) |
| networking | auth | `core/network/token_refresher.dart` → `sessionControllerProvider` (**cycle** with the row above) |
| auth | cache | `session_controller.dart` → `cacheStoreProvider`, `clear_user_data.dart` |
| auth | notifications | `session_controller.dart` → `notificationLogoutProvider` |
| auth | firebase (interfaces only) | `session_controller.dart` → `analyticsServiceProvider`, `crashReporterProvider` |
| notifications | auth | `notification_service_provider.dart`, `routing/notification_router_provider.dart` → `sessionControllerProvider` (**cycle** with the row above) |
| notifications | firebase | `notification_providers.dart` → `core/firebase/firebase_bootstrap.dart` |
| notifications | router (→ all features) | `routing/notification_router_provider.dart` → `core/router/routes.dart` |
| notifications | networking (optional) | `registration/dio_push_token_registrar.dart` (disabled by default) |
| notifications | design_system | `notification_providers.dart` → `design_system/tokens/brand_config.dart` |
| remote_config | networking | `remote_config_provider.dart`, `remote_config_source.dart` |
| remote_config | cache | `remote_config_{provider,repository,source}.dart` |
| video (feature) | networking, cache | `features/videos/data/videos_repository.dart` |
| cache | networking (`dio` package) | `cached_repository_helper.dart` → `core/errors/error_mapper.dart` → `package:dio` |
| app_lock | (none besides prefs) | `app_lock_controller.dart` → `prefs_storage.dart` |
| deep_links | notifications | `app_router.dart` queues pending links in `notificationRouterProvider` |
| deep_links | video | `routeForDeepLink` returns `VideoDetailRoute` |

Rough layering for the CLI: **networking + auth** form one unit until the cycle is broken.
cache needs `dio` (see above). remote_config needs networking + cache. notifications needs
auth + firebase + router. The video feature needs networking + cache, but the player primitive
needs nothing.

### 2.2 Every place core/, the router or bootstrap references a module
| File | Modules referenced |
|---|---|
| `core/bootstrap/bootstrap.dart` | cache (opens the cache box, `cachePruneSchedulerProvider.start()`), firebase (`initObservability`), notifications (`notificationServiceProvider.initialize()`, `initNotifications` test seam), plus the permission dialog override |
| `core/app/app.dart` | notifications (`NotificationLabelSync`), app_lock (`AppLockOverlay`) |
| `core/router/app_router.dart` | auth (`sessionControllerProvider` listen + redirect input), remote_config (`appGateStatusProvider`), deep_links (`deepLinkRedirect`, `parseAppLink`), notifications (`notificationRouterProvider.attach/handle`, `NotificationTap`, `NotificationPayload`, `NotificationTapSource`), firebase (`analyticsRouteObserverProvider`, interface) |
| `core/router/routes.dart` | auth (3 pages), remote_config (2 pages), app_lock (`SecuritySettingsPage`), video (2 pages + `routeForDeepLink`), plus showcase/home/more/items/onboarding pages |
| `core/router/guards/app_redirect.dart` | auth (`SessionStatus`, 3 page names), remote_config (`AppGateStatus`, 2 page names) |
| `core/router/app_shell.dart` | remote_config (`SoftUpdateBanner` from `features/app_gate`) |
| `core/router/deep_link.dart` | itself, `routes.dart`, `HomePage` |
| `core/startup/startup_controller.dart` | auth (`restore()`), remote_config (`remoteConfigProvider` with timeout) |
| `core/storage/clear_user_data.dart` | cache |
| `core/storage/prefs_storage.dart` | keys of app_lock, firebase consent, cache prune, remote_config, notifications |
| `core/storage/hive_boxes.dart` | cache (`cacheBoxProvider`) |
| `core/config/app_config.dart` | networking (`API_BASE_URL` required, timeouts), firebase (2 flags + DSN), remote_config (path, mock, app version) |
| `core/crash/crash_reporter.dart`, `core/analytics/analytics_service.dart` | firebase implementations, imported by the interface files |
| `core/design_system/widgets/widgets.dart` (barrel) | video (8 files), app_lock (`app_lock_screen.dart`) |
| `core/network/token_refresher.dart` | auth |
| Features outside the modules | `features/home/home_page.dart` → video (`VideosRoute`) + showcase; `features/more/more_page.dart` → auth (`sessionControllerProvider`, `authRepositoryProvider`) + app_lock (`SecuritySettingsRoute`) |
| `tool/` / `.fttemplates/` | `.fttemplates/feature` imports networking + cache; `tool/rename_app` edits deep-link files; `tool/smoke.sh` runs everything |
| `integration_test/` | `helpers/flow_setup.dart` → remote_config, video; `app_flow_test.dart` walks onboarding → auth → videos → logout |

---

## 3. What must change so each module can be removed cleanly

General changes that every module needs first:

- **G1. Module registry.** Each optional module needs one entry point: its routes, redirect
  rule, startup hook, `App` wrapper and logout hook. Wiring files would loop over the enabled
  entries instead of importing each module. go_router_builder generates `$appRoutes` from the
  annotations in one file, so a CLI must either generate `routes.dart` (one file per module
  merged), or use a list of route lists. Generating is simpler. Needs a DECISION.
- **G2. Feature-specific deep-link mapping.** `routeForDeepLink` must be built from the
  registered modules/features, not hard-code `items`, `myEvents` and `videos` in `routes.dart`.
- **G3. Logout hooks.** `SessionController.logout` calls notifications and cache by name.
  Replace that with a list of `LogoutHook`s, or keep the calls and let the generator remove
  the lines. Needs a DECISION.
- **G4. Native edits by marker.** The generator needs comment markers (`<!-- module:notifications -->`
  … `<!-- /module -->`, `// module:app_lock` …) in `AndroidManifest.xml`, `Info.plist`,
  `MainActivity.kt`, `AppDelegate.swift`, `Podfile`, `build.gradle.kts`, `settings.gradle.kts`
  and `project.pbxproj`, plus `test/tool/native_setup_test.dart` style guard tests that check
  them. `pubspec.yaml`, the translation JSON groups and the `widgets.dart` barrel need the same.
- **G5. Config keys per module.** `AppConfig.fromMap` validates every key. Keys of a removed
  module must disappear from `app_config.dart`, `env/*.env.example` and `test/core/config`.

Per module:

| Module | Must change |
|---|---|
| **networking** | Break the cycle: `accessTokenRefresherProvider` (in `core/network/token_refresher.dart`) must not import `session_controller.dart`. Bind it by override from auth/bootstrap, or move the binding into `core/auth`. Move `ErrorMapper.fromDio` (the `dio` part of `core/errors/error_mapper.dart`) into `core/network/` so `core/errors` and the cache helper do not need `dio`. Make `API_BASE_URL` required only when networking is on. Without networking, auth (real source), remote_config, the videos feature and the `.fttemplates` scaffold cannot exist, so the CLI must refuse that combination or ship a mock-only variant. |
| **auth** | Router: make the sign-in rule in `app_redirect.dart` optional (no auth → `SessionStatus.signedIn` constant, or a rule list). `app_router.dart`: stop listening to `sessionControllerProvider` when auth is off. `startup_controller.dart`: `restore()` only when auth is on. Notifications: the "queue until signed in" rule and token registration must work without a session. `more_page.dart`: logout tile behind the module. `token_refresher.dart`: see networking. Remove the 3 routes. Decide whether `SessionController`/`SessionEpoch` stay in core as a "guest session". Remove `auth.*` translations, `shared/models/auth_user.dart` and the auth goldens. `integration_test/app_flow_test.dart` must have a no-auth variant. |
| **cache** | `bootstrap.dart`: open the cache box and start the pruner only when the module is on. `hive_boxes.dart`: `cacheBoxProvider` and the `storageOverrides(cache:)` parameter are optional. `clear_user_data.dart` + `session_controller.dart`: no `CacheStore` parameter. `PrefKeys.lastCachePrune` goes. remote_config (D-040) and the videos feature need an uncached path, otherwise the CLI marks them as "requires cache". The `.fttemplates/feature` repository needs a no-cache variant. **D-038 says every read feature is cache-first: removing cache contradicts D-038 and needs a new DECISION.** |
| **notifications** | `bootstrap.dart`: drop the `initialize()` block and the `initNotifications` parameter. `app.dart`: drop `NotificationLabelSync`. `app_router.dart`: the pending-route queue for deep links lives in `NotificationRouter`. Move it into a small router-owned `PendingRouteQueue` so deep links still work without notifications. `session_controller.dart`: logout hook (G3). Move `core/device/` with the module, or keep it as a core service. Native: remove the Android permissions, receivers, FCM meta-data, `ic_notification.xml`, desugaring (only if no other plugin needs it), the `flutter_alarm_check` channel, the iOS `aps-environment`, `UIBackgroundModes`, the `UNUserNotificationCenter` delegate line and `PERMISSION_NOTIFICATIONS`. Packages: `firebase_messaging`, `flutter_local_notifications`, `flutter_native_timezone_latest`, `timezone`, `device_info_plus`. Translations `notifications.*` and `ds_permissions.notifications*`. `AppPermission.notifications` + rationale branch. |
| **firebase** | `crash_reporter.dart` / `analytics_service.dart`: the interface files must not import the Firebase classes. Put the provider that picks the implementation in `core/firebase/` (or an `observability` binding) and keep only interface + Noop/Console in `core/crash` and `core/analytics`. `bootstrap.dart`: `initObservability` optional. Notifications: `firebaseAvailableProvider` must come from a seam that works without the module (push off). Native: remove the Gradle plugin lines and the Xcode build phase. Packages `firebase_core`, `firebase_crashlytics`, `firebase_analytics`. Config flags + `PrefKeys.collectionConsent`. While Firebase is off, `firebase_messaging` keeps `firebase_core`, so "notifications without firebase" means local notifications only. The CLI must state this. |
| **remote_config** | `startup_controller.dart`: drop `_loadRemoteConfig`. `app_router.dart`: drop the `appGateStatusProvider` listen. `app_redirect.dart`: `gate` defaults to `ok` already, but the file imports the page names, so the gate rule must move into the module. `app_shell.dart`: drop `SoftUpdateBanner` (it imports a feature widget into core). Remove 2 routes, 3 config keys, `PrefKeys.dismissedUpdateVersions`, `app_gate.*` translations, goldens, `integration_test/helpers/flow_setup.dart` overrides. |
| **video** | Remove the 8 `app_video_*` files from the `widgets.dart` barrel. `showcase`: `media_section.dart` and the `showcase_page.dart` override must be optional. `home_page.dart`: drop the `VideosRoute` tile. `routes.dart`: drop 2 routes, `_devOnlyRedirect`, and the `'videos'` row of `routeForDeepLink`. `video_player` package, `ds_media.*` + `videos.*` translations, media + videos goldens. Integration tests walk the videos screens: they need a variant. Fix D-028 ("nothing imports them" is false, P-07). |
| **deep_links** | `app_router.dart`: `deepLinkRedirect` and `_rememberDeepLink` must be optional. `routeForDeepLink` (notifications need it too) must stay in core even when deep links are off. Native: the meta-data and 2 intent filters (Android), `CFBundleURLTypes` + `FlutterDeepLinkingEnabled` (iOS). With `flutter_deeplinking_enabled` removed, notification taps still work (they call `router.go`). `tool/rename_app` must skip missing deep-link entries without failing, and `test/tool/native_setup_test.dart` must accept their absence. |
| **app_lock** | `app.dart`: drop `AppLockOverlay`. `routes.dart`: drop `SecuritySettingsRoute`. `more_page.dart`: drop the tile. `widgets.dart`: drop `app_lock_screen.dart`. `PrefKeys.appLock`, `security.*` translations, the `lock_screen`/`security_settings` goldens. Native: `USE_BIOMETRIC`, `NSFaceIDUsageDescription`, both secure-screen channels. `MainActivity` can go back to `FlutterActivity` only if no other plugin needs `FlutterFragmentActivity`. `local_auth` package. The secure screen is a separate capability (D-041). Decide whether it stays in core when app_lock is removed (it is used only by `app_lock_controller.dart` today). |

---

## 4. Problems found (most severe first)

| # | Severity | Problem | Where | Suggested action |
|---|---|---|---|---|
| P-01 | **Blocker (gate)** | `flutter analyze` reports 40 errors + 11 warnings, all in untracked files. The feature uses `LocaleKeys.productOrders_*` keys that exist in no JSON file, and its generated `*.g.dart` files are missing. The test folder name contains spaces and a timestamp (`test/features/product_orders 13-13-36-595/`): it is a leftover scaffold, not committed work | `lib/features/product_orders/`, `test/features/product_orders 13-13-36-595/` | **Done (2026-12-27):** moved, not deleted, to `~/riverpod_core_product_orders_backup_20261227/` (owner instruction) |
| P-02 | **Critical (security)** | `authUseMockSource = true` is a compile-time constant in core. Every flavor, prod included, signs in through `MockAuthSource` until someone edits the constant. A generated "large" app would ship mock sign-in | `core/auth/auth_endpoints.dart:15`, `features/auth/data/sources/auth_remote_source.dart:61` | Drive it from `AppConfig` (an `AUTH_MOCK` key forbidden in prod), or fail at startup in prod when it is true. Needs a DECISION |
| P-03 | **High (architecture)** | Import cycle networking ↔ auth: `token_refresher.dart` → `session_controller.dart` → `dio_client.dart` → `token_refresher.dart` | `core/network/token_refresher.dart:48-51` | Bind `accessTokenRefresherProvider` by override in auth/bootstrap |
| P-04 | **High (architecture)** | Import cycle auth ↔ notifications. Notifications also imports `core/router/routes.dart`, so it depends on every feature page (videos included) | `core/auth/session_controller.dart:14`, `core/notifications/notification_service_provider.dart`, `core/notifications/routing/notification_router_provider.dart` | Logout hooks (G3); inject the route resolver into `NotificationRouter` |
| P-05 | **High (dependencies)** | `firebase_auth`, `google_sign_in`, `cloud_firestore` are dependencies, but no file in `lib/` imports them. They add native pods/AARs and build time to every app, and they contradict NOTIFICATIONS.md ("no Firestore") in spirit | `pubspec.yaml`, D-012 | Owner decision: drop them (supersede D-012) or turn them into an optional "social sign-in" module |
| P-06 | **High (architecture rule)** | A feature imports another feature: `home_page.dart` → `features/showcase/.../showcase_page.dart`; `more_page.dart` → `features/auth/data/auth_repository.dart`. ARCHITECTURE.md forbids both | `features/home/presentation/pages/home_page.dart:8`, `features/more/presentation/pages/more_page.dart` | Move `ShowcasePage.isEnabled` to config/core; expose logout through `SessionController` (already the one logout path) |
| P-07 | **High (doc vs code)** | D-028 says the showcase and videos features "can be deleted without touching anything else (nothing imports them)". False: `routes.dart`, `home_page.dart`, `routeForDeepLink`, `widgets.dart` users, integration tests and flow setup import them | D-028 | Fix the code (G1/G2) or supersede D-028 |
| P-08 | **Medium (layer rule)** | `core/` non-UI imports a feature widget: `core/router/app_shell.dart` imports `features/app_gate/.../soft_update_banner.dart`. ARCHITECTURE allows the router to wire *pages*, not to embed feature widgets | `core/router/app_shell.dart:4` | Module hook for shell banners, or move the banner into the design system |
| P-09 | **Medium (layer rule)** | Non-UI core imports `core/design_system/` (forbidden by D-026): `core/notifications/notification_providers.dart` → `design_system/tokens/brand_config.dart`. `core/design_system/widgets/permissions/permission_rationale_dialog.dart` imports `core/permissions/`, which D-031 does not allow (only connectivity, errors, utils) | as listed | Move `brandSeedColor` to `core/config` or a brand file outside design_system; extend D-031 or invert the dependency |
| P-10 | **Medium (native)** | `android/app/build.gradle.kts` declares `coreLibraryDesugaring("…desugar_jdk_libs:2.1.4")` and then `resolutionStrategy { force("…:2.0.4") }`. The force wins, so the declared version is silently downgraded. The file also has two Arabic comments (CLAUDE.md: everything English) | `android/app/build.gradle.kts` (dependencies + configurations blocks) | One version, the one `flutter_local_notifications` 22 requires; English comments. Verify with an Android build |
| P-11 | **Medium (dead code)** | `MainActivity.kt` registers the MethodChannel `flutter_alarm_check` (`canScheduleExactAlarms`), but nothing in `lib/` calls it (`local/` uses the plugin's own API) | `android/app/src/main/kotlin/.../MainActivity.kt` | Remove, or wire it if it is needed. Confirm on a device |
| P-12 | **Medium (generator)** | The feature scaffold (`.fttemplates/feature`, `tool/new_feature.dart`) always imports `core/network/dio_client.dart` and `core/storage/cache/*`. A small app without networking/cache cannot use the scaffold | `.fttemplates/feature/lib/features/__name__/data/*.tmpl` | Variants per module set, or the CLI refuses the scaffold |
| P-13 | **Medium (wiring)** | The deep-link pending queue lives in the notifications module (`_rememberDeepLink` builds a `NotificationTap`). Without notifications, links that arrive before sign-in are lost | `core/router/app_router.dart:69-85` | Router-owned pending queue used by both |
| P-14 | **Low (store review)** | iOS declares `NSMicrophoneUsageDescription` and the Podfile enables `PERMISSION_MICROPHONE`, but no `lib/` code records audio or video. App Store review rejects usage strings for unused permissions only when they are wrong, but unused permissions are noise for every generated app | `ios/Runner/Info.plist`, `ios/Podfile` | Tie them to the media module, or remove them |
| P-15 | **Low (unused code)** | `core/network/pagination/*`, `core/network/transfer/*` and `core/media/media_service.dart` have no consumer in `lib/` (tests only). That is fine for a library, but the CLI must treat them as opt-in, not as part of "networking" by default (`media_service` pulls `image_picker`, `image_cropper`, `file_picker`, `flutter_image_compress` + UCrop activity + camera/photo permissions) | as listed | Treat `media` as its own optional module |
| P-16 | **Low (doc drift)** | ARCHITECTURE.md tree still shows `storage/database/ # the one local DB (Drift, D-004)` (superseded by D-034). CONVENTIONS.md points to `core/l10n` formatters (now `core/utils/formatting`, D-035). NETWORKING.md says `core/services/connectivity/` (code: `core/connectivity/`). TESTING.md says `core/widgets` (now `core/design_system/widgets`). STATE_AND_DATA.md describes logout as a `ProviderScope` key change (code: `SessionEpoch.bump()`). NOTIFICATIONS.md says the permission request goes through `PermissionService` with `AppPermission.notifications` and also, in the next section, that "`AppPermission` has no `notifications` value yet" (the value exists; D-039 item 3 is out of date) | ai-docs | Fix in one docs branch |
| P-17 | **Low (repo hygiene)** | `lib/core/services/` holds only `.DS_Store`; `.DS_Store` files sit in `lib/`, `lib/core/`, `lib/features/`, `test/`, `test/features/` | as listed | Check `.gitignore` covers `.DS_Store` |
| P-18 | **Info (SDK)** | 183 of the 197 `info` lines are `deprecated_member_use`: `package:flutter/material.dart` is deprecated since Flutter 3.47 in favour of `package:material_ui/material_ui.dart` (installed SDK: Flutter 3.50.0 stable). They come from the SDK, not from the modules, and do not fail `flutter analyze` on their own | ~70 files in lib + test | **Done:** owner commit 7a991b1 + D-047 |

---

## 5. Security findings (most severe first)

Checked: secrets in `env/`, token storage, logs and crash reports, transport (HTTPS, cleartext,
ATS), Android backup, cached user data, deep-link and notification payloads, the mock sign-in
switch, permissions, dependencies. What is already correct is listed at the end so it is not
redone.

| # | Severity | Finding | Where | Suggested action (Phase 2) |
|---|---|---|---|---|
| S-01 | **Critical** | Mock sign-in in every build, prod included (= P-02). Nothing stops a release build with `authUseMockSource = true` | `core/auth/auth_endpoints.dart:15` | Release/prod build fails (or the app refuses to start in prod) while it is true. Needs a DECISION on where the switch lives |
| S-02 | **High** | Android backup is on by default: no `android:allowBackup`, `fullBackupContent` or `dataExtractionRules` in the manifest, no `res/xml/`. The Hive boxes (`settings`, `cache`, user-scoped cached data) and shared prefs go to Google backup and device transfer. `flutter_secure_storage` values restored to a new device cannot be decrypted (keystore keys are not backed up), which is a known source of read errors after restore | `android/app/src/main/AndroidManifest.xml` | **Done:** D-048. Verify on a device (see the Phase 1 report) |
| S-03 | **High** | Cached user data is stored unencrypted. The Hive `cache` box has no `HiveAesCipher`; anything a feature caches (user-scoped keys `user/<id>/…`) is plain on disk and, with S-02, in backups | `core/bootstrap/bootstrap.dart:36-37`, `core/storage/hive_boxes.dart` | **Done:** D-048 |
| S-04 | **Medium** | Crash reports get the raw error. `AppLogger` redacts bearer tokens and `key=value` secrets, but `reportError` passes the original `error` object to `crashReporter.recordError`, unredacted. An exception whose text holds a token, an email or a response body reaches Crashlytics | `core/bootstrap/bootstrap.dart` (`reportError`), `core/crash/crash_backend.dart:32-38` | **Done:** D-048 |
| S-05 | **Medium** | Session expiry does not wipe local user data. `_endLocally` (refresh failed) deletes only the stored user; the cache and the `user.*` prefs stay until the next explicit logout. Cache keys contain the user id, so another user does not see them, but the data stays on disk | `core/auth/session_controller.dart` (`_endLocally`) | **Done:** `_endLocally` runs the same `clearUserData` as logout (secrets, cache rows, user-scoped prefs); a failing wipe is logged and still signs the user out. Test: `test/core/auth/session_controller_test.dart` |
| S-06 | **Medium** | iOS keychain survives uninstall. After a reinstall, `restore()` finds the old tokens and the app opens signed in. There is no first-launch wipe | `core/auth/session_controller.dart` (`restore`), `core/storage/secure_storage.dart` | First-launch marker in prefs (prefs are deleted on uninstall); when absent, `secure.clearAll()` |
| S-07 | **Medium** | Permissions for code that is not used. Android declares `CAMERA` and `SCHEDULE_EXACT_ALARM`; iOS declares camera, microphone and photo usage strings and the Podfile enables `PERMISSION_CAMERA/PHOTOS/MICROPHONE`. Only `media_service.dart` (no consumer in `lib/`, P-15) needs camera/photos; nothing records audio. `SCHEDULE_EXACT_ALARM` is restricted by Play policy and needs a declaration | `AndroidManifest.xml:9-10`, `ios/Runner/Info.plist:27-34`, `ios/Podfile:48-51` | Tie each permission to its module (media, notifications); drop the microphone. Decide if exact alarms are needed (inexact works without the permission) |
| S-08 | **Medium** | Unused dependencies in every app: `firebase_auth`, `google_sign_in`, `cloud_firestore` (= P-05). More native code and attack surface for nothing | `pubspec.yaml`, D-012 | Owner decision (D-012 is an owner rule): remove, or move into an optional social sign-in module |
| S-09 | **Low** | Notification `url` accepts `http` and any host. A tapped push opens it in the browser | `core/notifications/routing/notification_router.dart:133-140` | `https` only; optional host allow-list in config |
| S-10 | **Low** | `VideoDetailRoute` takes a `url` query parameter and plays it, so a deep link can make the app play any URL. Prod redirects these routes home (`_devOnlyRedirect`), so dev/staging only | `core/router/routes.dart` (`VideoDetailRoute.url`) | Accept `url` only from in-app navigation, or only `https` |
| S-11 | **Low** | Logs: the network log line contains the URL path, and `AppLogger.redact` does not mask emails or phone numbers. A path like `/users/<email>` is logged in dev. Dev only, but devices are shared and logs are copied into tickets | `core/network/interceptors/logging_interceptor.dart`, `core/logger/app_logger.dart` | Mask emails/phones in `redact`; keep the path but no ids if the API puts personal data in paths |
| S-12 | **Low** | The `env/` asset folder is bundled whole, so the `*.env.example` files ship inside the app too. They hold no secrets today | `pubspec.yaml` (`assets: - env/`) | Bundle only the flavor file, or accept and keep the "never secrets" comment |
| S-13 | **Info (to verify)** | Dev uses `http://10.0.2.2:8080`. Android blocks cleartext by default (targetSdk ≥ 28) and there is no debug-only network security config, so the dev flavor probably cannot reach a local http server on Android | `env/dev.env.example`, `android/app/src/debug/` | Verify with a dev run. If needed, a debug-only `network_security_config.xml` allowing `10.0.2.2` and `localhost` only |
| S-14 | **Info** | Certificate pinning is not present. As planned: not added by default; proposed per app with a key-rotation plan | `core/network/dio_client.dart` | No change |
| S-15 | **Medium** | iOS backup: Hive files live in the app documents directory, which iCloud and device backups include, and `flutter_secure_storage` uses the default keychain accessibility (not `…ThisDeviceOnly`), so tokens and the cache key can move to a restored device. With D-048 the cache is encrypted, but the key may travel with it in an encrypted backup | `core/bootstrap/bootstrap.dart` (`Hive.initFlutter`), `core/storage/secure_storage.dart` | **Done:** D-050 (keychain this-device-only + one-time migration; Hive folder stays in backups, explained there) |

Already correct (no action):
- No secret in `env/`: only `APP_NAME`, URLs, timeouts, log level, flags, an empty `CRASH_DSN`. Real `env/*.env`, `google-services.json`, `GoogleService-Info.plist`, `key.properties`, `*.jks`, `*.keystore` are git-ignored.
- Tokens and the session user are only in `flutter_secure_storage` (`core/auth/session_controller.dart`, `SecureKeys`).
- `AppConfig.fromMap` rejects a non-https `API_BASE_URL` outside dev (`core/config/app_config.dart:150`). No `usesCleartextTraffic` and no `NSAppTransportSecurity` exception.
- The network log is allow-list only (method, path, status, time; no headers, query or body) and is added only at log level debug. Analytics and Crashlytics get an opaque user id only; the background push handler logs no payload.
- Logout wipes secrets, the cache box and `user.*` prefs, then resets analytics/crash user ids.
- Deep links: `parseAppLink` accepts only our host or scheme and exactly `type/id`; `routeForDeepLink` is an allow-list; every route except splash/onboarding/auth/gate pages needs a signed-in session (`app_redirect.dart`). Notification taps go through the same mapping, and a tap before sign-in is queued.
- Release builds are refused without `android/key.properties`; the debug key is never used for a release artifact.

---

## 6. Performance and memory findings (static review, not measured)

Nothing here is measured yet. Phase 3 starts with a profile-mode baseline on a real low-end
Android device; each item below must be confirmed by that baseline before it is changed.

| # | Severity | Finding | Where | Suggested action (Phase 3) |
|---|---|---|---|---|
| F-01 | **High (likely)** | Startup does all module init before the first frame: env, Hive (2 boxes), Firebase (`initObservability`), prefs, the full notification init (timezone lookup, local plugin init, launch tap, FCM `initialize` and token start), formatting, EasyLocalization; then `runApp`. Push init can wait on the platform/network | `core/bootstrap/bootstrap.dart:69-121`, `core/notifications/notification_service.dart:98-130` | Measure. Keep only what the first frame needs (env, config, storage, locale) before `runApp`; start push/FCM and Firebase after the first frame. The launch tap must still be read before the router's first redirect |
| F-02 | **Medium** | Images are decoded at full resolution. `AppImage` builds `Image(image: CachedNetworkImageProvider(url))` with no `cacheWidth`/`ResizeImage`/`memCacheWidth`, so a 4000 px photo in a 100 px avatar is decoded at 4000 px | `core/design_system/widgets/display/app_image.dart:66` | Decode at display size × device pixel ratio (one change in the primitive, D-021) |
| F-03 | **Medium** | No `CancelToken` on reads. Repository calls (videos, remote config, auth) keep running after the owning provider is disposed; only `transfer/` uses tokens | `features/videos/data/**`, `core/remote_config/**` | Cancel on `ref.onDispose` in the cached-repository helper path, except uploads/downloads |
| F-04 | **Medium** | 95 `keepAlive: true` providers in 48 files, never reviewed as a set. Most are services (fine). The ones that hold data (`videos_repository.dart`, `app_gate_providers.dart`, `remote_config_provider.dart`, notification settings) need a reason each | `rg "keepAlive: true" lib` | One table: provider, why alive, what it holds. Families: only 2, both keyed by id; check they auto-dispose |
| F-05 | **Medium** | Bottom navigation tap ignored for ~2-3 s after popping a detail page (README "Known issues" 1, iOS simulator). Two integration steps are skipped because of it | `core/router/app_shell.dart`, README:524 | Reproduce on a device first, then fix |
| F-06 | **Low** | JSON is parsed on the UI isolate: Dio decodes in the main isolate and the cache helper calls `jsonDecode` on the stored payload (`videos_repository.dart:71`). Fine for today's small payloads | `features/videos/data/videos_repository.dart:71`, `core/storage/cache/cache_store.dart` | Only for payloads measured as large: `Isolate.run`/`compute` in the helper, so features do not hand-roll it |
| F-07 | **Low** | No `leak_tracker` in widget tests | `test/` (no match) | Enable leak tracking in `test/flutter_test_config.dart` with `leak_tracker_flutter_testing` (a dev dependency, so a DECISION first) |

Dispose check (heuristic: controllers, `FocusNode`, `Timer`, `listen(` vs `dispose`/`cancel`/`onDispose`
per file): no file in `lib/` creates more than it disposes, except a false positive in
`core/notifications/push/push_service.dart` (its two subscriptions are in a list cancelled in
`dispose()`). The toast `OverlayEntry` in `app_messenger.dart` is removed before a new one is
shown. `context.mounted`/`ref.mounted` checks appear in 15 places; the async gaps without one were
not reviewed line by line. That review belongs in Phase 3.

---

## 7. Gate snapshot on this checkout (2026-12-27, Flutter 3.50.0)

- `flutter analyze`: exit 1, 248 issues (40 errors, 11 warnings, 197 infos). Every error and
  warning is in the untracked `product_orders` folders (P-01). 183 infos are P-18; the other
  14 are in `product_orders` too.
- `flutter test`: exit 1. **1390 passed, 3 failed.** The 3 failures are the 3
  `product_orders` test files, which do not compile: missing `*.g.dart` / `*.freezed.dart`
  and missing `LocaleKeys`. Every committed test passed.
- Not verified: the gate without the untracked folders (nothing was moved), and Android/iOS
  builds (P-10, P-11 need one).
- **Re-run after `product_orders` was moved out (baseline for the upgrade):** `flutter analyze`
  183 issues, all `deprecated_member_use` infos (P-18), 0 errors, 0 warnings; it still exits 1
  because infos are fatal by default. `flutter test`: all 1390 tests passed.
