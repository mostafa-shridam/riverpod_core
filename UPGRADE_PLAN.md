You are upgrading this Flutter + Riverpod template. Read CLAUDE.md, ai-docs/ and
ai-docs/MODULES_AUDIT.md first.

GOAL
One high-quality template that generates small, medium and large apps, is easy to
rebrand, and has excellent security, performance and UI/UX.

WORKING RULES
- Do one phase at a time. After each phase, report and wait for my approval.
- Run flutter analyze and flutter test after each phase. Add no new issues. The
  existing material deprecation infos are a known baseline.
- Write a failing test before fixing a bug. Never delete or weaken a test.
- Small commits on a branch. Never push.
- Record decision changes in ai-docs/DECISIONS.md. If this prompt conflicts with
  CLAUDE.md, stop and ask me.
- Never claim an improvement you did not test or measure. Say what needs a real device.
- First save this whole prompt as UPGRADE_PLAN.md in the repo root.

PHASE 0: cleanup (skip anything already done)
- Do not delete product_orders. Move its lib and test folders outside the repo.
- Commit MODULES_AUDIT.md and add it to ai-docs/README.md.
- Fix prod mock auth: mock auth only in the dev flavor, never in staging or prod.
- Add any missing security, performance and memory leak findings to the audit.

PHASE 1: security
- No secrets in the app or env files. Tokens only in secure storage.
- No tokens or personal data in logs or crash reports.
- HTTPS only in staging and prod. No cleartext traffic.
- Check Android backup rules, unencrypted cache, and cleanup on logout.
- Validate deep links and notification payloads. Protected routes require a session.
- Only the permissions that included modules need.

PHASE 2: performance and memory
- Measure first in profile mode (cold start, frame times, memory, app size).
  If you have no real device, give me the commands and wait for the numbers.
- Defer non-essential startup work. Lazy lists, const, select where measured.
- Decode images at display size. Parse large JSON off the UI isolate.
- Dispose controllers, focus nodes, timers and subscriptions. Cancel requests on
  dispose, except transfers meant to continue. Review every keepAlive provider.
- Add leak_tracker checks. Fix the bottom navigation tap delay.
- Report before and after.

PHASE 3: architecture and modules
- Feature-first: page -> provider -> repository -> data source.
- Abstract repository interfaces. domain/ only where logic is complex or reused.
- Break the three import cycles. No feature imports another feature.
- Each module registers itself in one place, so it can be removed cleanly.
- Make unused packages part of an optional module (ask me before removing any).

PHASE 4: CLI
- tool/create.dart with --name, --size small|medium|large, --add, and an
  interactive mode. It copies to a new folder and strips only the copy.
  small: core, design system, localization.
  medium: small + networking, auth, cache.
  large: medium + notifications, firebase, remote_config, app_lock, deep_links.
  video is added only with --add.
- Resolve module dependencies and tell the user what was added.
- CI generates every size and each module alone, then analyzes, tests and builds.

PHASE 5: brand and UI/UX
- brand.yaml + tool/apply_brand.dart: name, colors, font, logo, icon, splash.
- Propose two color and toast styles with screenshots, and let me choose.
- Toasts (success, error, warning, info) and light, fast animations in the design
  system. Respect reduced motion.
- Check ar/en, RTL, light/dark, tablet and 2.0x text.

Start with Phase 0 only.
