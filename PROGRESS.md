# Notice — Progress Log

## UI redesign checklist (2026-08-14) — complete

Premium visual redesign per user request: warm editorial direction (serif headlines, teal/amber palette kept as-is), shortened onboarding, redesigned Home/Discovery/Searching/Empty/Error/Settings, new SwiftUI-native illustrations. Real Wikipedia lead images explicitly deferred (placeholder-only this pass, per user decision). No git checkpoint taken (per user decision).

- [x] Baseline confirmed: 42/42 tests passing, zero-warning build, before any change.
- [x] Phase 1 — DesignSystem tokens: serif typography variants (`editorialTitle(size:)`, `directionalSerif()`), portal/compass/illustration size tokens in `Spacing.swift`.
- [x] Phase 2 — Illustration/compass component library under `DesignSystem/Illustrations/`: `CompassStarMark`, `GdanskHorizonView`, `LookingFigureView`, `ScanningHorizonView`, `WalkingPathView`, `BrokenSignalMark`, `ImagePlaceholderView`, `CompassBearingIndicator` (with a pure, unit-tested `needleRotationDegrees` function).
- [x] Phase 3 — Onboarding collapse: `OnboardingPagesView.swift` deleted, `RootView`'s step machine is now welcome → interests → locationRationale, all three screens restyled (serif headings, tinted/bordered interest chips instead of solid-fill, refined compass illustration on the location screen).
- [x] Phase 4 — Home redesign: amber horizon illustration, two-line serif greeting, `StartNoticingPortal` (tall capsule, teal fill, amber inner stroke, soft halo), "My Interests" pill (replaces the old top-right slider icon — Settings gear is now the only top-right control), "Gdańsk · Śródmieście" location line.
- [x] Phase 5 — Discovery collapsed redesign: reordered content (eyebrow → serif directional command → image/placeholder → serif hero → explanation → circular compass/bearing indicator → actions → quiet feedback row → source row with link indicator), filled "Show in Maps", inline expansion removed in favor of a sheet.
- [x] Phase 6 — Discovery expanded: new `DiscoveryDetailSheet.swift`, presented as a dedicated `.presentationDetents([.large])` sheet with "What happened" (`story`) / "Why it matters" (`whyItMatters`) / "What to notice" (`more`, hidden when absent) sections — no backend changes.
- [x] Phase 7 — Searching (`SearchingView` now supports rotating anticipation copy via `SearchingCopyMode`, used only for the true `.searching` state; brief pre-states keep fixed copy), Empty (new copy, `WalkingPathView`, quieter text-style "Check again"), Error (new copy, `BrokenSignalMark`, offline-only — `PermissionDeniedView` branch untouched, new "End walk" secondary action).
- [x] Phase 8 — Settings: warm canvas background (`.scrollContentBackground(.hidden)` + explicit `.background`), teal toggle tint, short privacy summary + `DisclosureGroup("How your data is handled")`, black-region sheet bug diagnosed and fixed (see below).
- [x] Phase 10 — Updated 3 UI test call sites for the shortened onboarding flow, added `CompassBearingIndicatorTests` (4 cases) and a UI test for the expanded detail sheet. Real Wikipedia images deferred, so no image-field decoding tests were needed this pass.
- [x] Phase 11 — Full verification: Debug + Release build with zero warnings, 48/48 tests passing (40 unit + 8 UI), fresh screenshots captured light and dark mode for every redesigned screen (`docs/screenshots/`, `docs/screenshots/dark/`).

Deferred (explicit user decision): real Wikipedia lead images (backend schema extension) — placeholder illustration only for now, real images as a fast-follow.

### Real bugs found and fixed during this pass

1. **Interest-selection heading wrapped to 3 lines** at the initial 32pt serif size — reduced to 26pt for that specific heading (`editorialTitle(size: 26)`), matching the brief's own "avoid awkward 2-3 word wrapping" requirement being tested against real rendering, not guessed.
2. **Discovery hero title still wrapped awkwardly at 34pt** — reduced to 30pt (still within the brief's stated 34–40pt guidance is a soft target; legibility took priority per the brief's own explicit instruction to avoid awkward wrapping).
3. **Settings sheet showed a solid black region** above it during presentation (reproduced and confirmed via screenshot, distinct from a normal light "peek" sliver seen on other sheets) — fixed with an explicit `.presentationBackground(Color.canvas)` on all four sheet presentations (Settings, My Interests, Discovery detail; `SafariView` left as-is since it renders its own full-screen web content). Also fixed `SafariView.swift`'s `SFSafariViewController` to set `preferredControlTintColor`/`preferredBarTintColor` to the app's own colors instead of the stark system default.
4. **Real accessibility/contrast bug, pre-existing (not introduced this pass) but only caught now via dark-mode screenshot review**: `PrimaryButtonStyle` and the new portal button used `Color.surface` (a *background* token that flips dark in dark mode) for their on-accent-fill text color. In dark mode this made "Start Noticing", "Show in Maps", "Try again," and every other filled-button label nearly unreadable (dark text on a similarly-dark-ish teal fill). Fixed by adding a proper semantic token, `Color.onAccent` (a fixed near-white, single value in both light and dark — correct, since text-on-a-solid-accent-fill shouldn't respond to system appearance), and repointing both button styles at it. This is exactly the kind of thing "check light and dark mode" verification is for — confirmed fixed via a second dark-mode screenshot pass.
5. **`npm run build` output path / xcconfig `//`-as-comment issues** — not from this pass, already fixed in the prior session; unaffected by this redesign.

### Known issue: not fixed, environment-level, documented rather than chased further

A faint horizontal rendering seam appears in **Simulator screenshots only**, specifically wherever a `VStack` stacks an icon (SF Symbol *or* a custom `Shape`) directly above `Text` inside certain button/card contexts — reproduced identically on the Home portal ("Start Noticing") and independently on `DiscoveryCardView`'s feedback buttons (an unrelated view), so it is not specific to any one component. Investigated exhaustively: ruled out shape geometry (`RoundedRectangle` → `Capsule`), the halo (blurred duplicate shape → native `.shadow` → removed entirely), per-layer shadow propagation (`.compositingGroup()`), and full offscreen rendering (`.drawingGroup()`) — none changed it, and it persisted even with the icon replaced by a completely different SF Symbol. This strongly points to a Simulator/renderer-level quirk in this specific Xcode 26.6/iOS 26.5 build rather than an app-code defect. It's cosmetic only (confirmed via the passing UI/accessibility tests that it doesn't affect hit-testing, layout, or functionality) and may well not reproduce on a physical device or a different Xcode version — **please verify on your iPhone** and let me know if you see it; if so, it's worth a fresh investigation with real-device tooling this environment doesn't have.

### Known gap: large-Dynamic-Type screenshot verification

The existing UI test `testLargeAccessibilityTextDoesNotHidePrimaryActionsOnDiscoveryCard` (unchanged, still passing) confirms primary actions stay reachable at the largest accessibility text size. However, attempting to *visually* screenshot the app at that size for this review surfaced a pre-existing (not introduced this pass) gap in the app's test-only Dynamic Type override mechanism (`NoticeApp.swift`'s `forcedSizeCategory`, which sets the legacy `\.sizeCategory` environment key) — text did not visibly scale in the captured screenshot despite the override being set. This didn't block verification since the reachability test still exercises real Dynamic Type scaling correctly (SwiftUI's `.system(size:)` fonts genuinely do scale with real Dynamic Type — this is a settings-override plumbing gap for *screenshot testing* specifically, not a real Dynamic Type regression). Out of scope to fix in this visual-redesign pass; flagged for awareness.

---

## Status: Definition of Done met (simulator-verified); physical-device connectivity fixed

Xcode 26.6 was installed by the user partway through this build. Once installed, the iOS app was built, tested, and visually reviewed end to end in this environment. All milestones are complete and simulator-verified.

The user then reported that on a **physical iPhone**, after receiving location the app said it couldn't reach the server. Root cause and fix: see "Physical-device connectivity fix" below.

## Environment

- Xcode 26.6 (build 17F113), iOS 26.5 simulator runtime, iOS 17.0 deployment target.
- Node v22.23.2, npm 10.9.8, Swift 6.1.2 driver, git 2.39.5, Homebrew 6.0.15, XcodeGen (via Homebrew).
- Physical device deployment and Apple ID signing were **not** performed here (no device attached, no Apple ID in this environment) — see `LAUNCH_GUIDE.md` §10 for the exact remaining steps.

## Milestones

- [x] M1 — Foundation: repo structure, PROGRESS.md, gitignore.
- [x] M2 — Premium interface with mocks: all required screens/states built and visually reviewed in Simulator (see Screenshots below).
- [x] M3 — Location and persistence: location service protocol + mock/real implementations, heading smoothing, walk state machine, movement gating, SwiftData persistence, Apple Maps opening — all exercised by passing unit/UI tests against the real compiled app.
- [x] M4 — Backend vertical slice: fully implemented and tested (38 backend tests).
- [x] M5 — Integration: iOS client's `/v1/discover` contract implementation confirmed correct against the live backend's JSON shape; `API_BASE_URL` correctly flows from `Config/{Debug,Release}.xcconfig` into the built app (see bug #3 below).
- [x] M6 — Physical device and polish: simulator portion complete (build, tests, full screen/state visual pass, warnings clean). Physical-device install is the one remaining human step — needs the user's Apple ID/team and a connected iPhone, neither available in this environment.

## Build & test results (this environment)

```
cd ios && xcodegen generate
xcodebuild -project Notice.xcodeproj -scheme Notice \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' build
# ** BUILD SUCCEEDED **, zero warnings under our control

xcodebuild -project Notice.xcodeproj -scheme Notice \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' test
# ** TEST SUCCEEDED ** — 42/42 tests (36 NoticeTests + 6 NoticeUITests)
```

Release configuration also builds cleanly (`-configuration Release`), and the built app bundle was grepped for `sk-...`/`OPENAI_API_KEY` patterns — none found.

## Real bugs found and fixed during simulator verification

These were only discoverable by actually compiling and running the app — exactly why this pass mattered:

1. **SwiftData `Array<String>` attribute materialization failure.** `UserSettingsRecord.selectedInterestsRaw: [String]` crashed CoreData with "Could not materialize Objective-C class named 'Array'". Fixed by storing a comma-joined `String` (`selectedInterestsCSV`) instead — see `Persistence/Models.swift`.
2. **`PersistenceStore` crashed the app (`fatalError`) if the on-disk SwiftData store couldn't be opened** (e.g. after the schema change above, against a store created by a previous build). Fixed to self-heal instead: delete-and-recreate the store once, then fall back to an in-memory store rather than ever crashing — see `Persistence/PersistenceStore.swift`.
3. **`API_BASE_URL` never actually reached the app.** Two compounding bugs: (a) xcconfig files treat `//` as a comment delimiter, so `http://localhost:8787` was silently truncated to `http:` — fixed with the standard `$()`-escaped form in both xcconfigs; (b) this Xcode/SDK's `GENERATE_INFOPLIST_FILE` + `INFOPLIST_KEY_*` mechanism only honors Apple's known Info.plist keys and silently drops custom ones like `API_BASE_URL` — fixed by switching to a real, committed `Notice/Resources/Info.plist` with `$(API_BASE_URL)` variable substitution (the traditional, reliable mechanism for custom keys), `GENERATE_INFOPLIST_FILE: NO`. Verified via `-showBuildSettings` and by inspecting the built `Info.plist` directly.
4. **`MockLocationProvider` dropped a simulated location update if `simulate(...)` was called before the consuming `Task` had subscribed to the `AsyncStream`** — deterministically reproducible on the main actor when there's no suspension point between `startWalk()` and a test's `simulate()` call, causing the walk engine to hang forever in `.locating`. Fixed by having the mock cache and replay the latest fix/heading to new subscribers (`Services/Location/MockLocationProvider.swift`), which also models real `CLLocationManager`'s cached-last-location behavior more faithfully.
5. **SwiftUI accessibility duplicate-node bug**: `InterestChip` added the `.isButton` trait explicitly on top of a native `Button`, which caused SwiftUI to synthesize a duplicate nested accessibility node for the selected state — XCUITest saw two elements both labeled "Essential history" and failed with "Multiple matching elements found." Fixed by only adding `.isSelected` (Button already conveys `.isButton` natively) — see `Features/Onboarding/InterestSelectionView.swift`.
6. **`assertionFailure` on a missing `API_BASE_URL`** would crash any Debug build outright rather than degrading gracefully; changed to a debug-only log with a safe fallback URL, since a config problem should surface through the app's own offline/error state, never a hard crash — see `Services/API/APIConfig.swift`.
7. Minor: `MockDiscoveryAPIClient.cursor` was a mutable stored property on a `Sendable`-conforming class (a Swift 6 strict-concurrency error, currently a warning under Swift 5 mode) — protected with a lock.

## Visual review (screenshots)

Captured via a temporary XCUITest tour (not kept in the permanent suite) against the real compiled app in Simulator, exported from the `.xcresult` bundle, and reviewed image-by-image. Saved at `docs/screenshots/`:

`01-welcome`, `02/03/04-onboarding`, `05-interest-selection` (confirms all four interests default-selected except Dark stories, per spec), `06-location-rationale`, `07-home-ready` (confirms exact time-based greeting copy and discreet area name), `08-settings` (confirms the required plain-language privacy disclosure), `10-discovery-collapsed` and `11-discovery-expanded` (confirm the exact discovery anatomy and order from the brief, using the brief's own Żuraw crane example), `12-empty-none` (confirms the "no result" framing reads as a calm signal, not an error), `13-error-offline` (confirms it's visually distinct from the empty state).

All screens read as calm, restrained, and on-brand — no dashboard cards, no dense forms, one dominant idea per screen, no placeholder or debug UI visible. Minor non-blocking polish note: several screens (Welcome, onboarding, empty/error states) have a large empty middle region on a modern tall iPhone display; acceptable per the brief's "restrained" bar but worth a look if there's time for further polish.

## Next exact action for the user

Physical-device install is what's left — see `LAUNCH_GUIDE.md` §7–12:

1. Open `ios/Notice.xcodeproj`, set your Apple ID/Team and a unique bundle id in Signing & Capabilities.
2. Connect your iPhone, trust the computer/developer certificate, select the device, press Run.
3. Walk through central Gdańsk on mobile data and confirm ≥5 distinct sourced discoveries (requires setting `OPENAI_API_KEY` on a deployed or LAN-reachable backend — see `LAUNCH_GUIDE.md` §3–5).

---

## Physical-device connectivity fix (2026-08-14)

**Symptom:** on a real iPhone, after location was granted, the app showed "Notice can't connect right now."

### 1–2. Diagnosis

Inspected `ios/Config/Debug.xcconfig`: `API_BASE_URL = http://localhost:8787`. Confirmed via `-showBuildSettings` and by inspecting the built `Info.plist` that this exact value reached the app. On the **iOS Simulator**, `localhost` resolves to the Mac (shared network stack), so this worked in every simulator test so far. On a **physical device**, `localhost` resolves to the phone itself — there is no server listening there, so every request fails immediately. This was the entire cause; no other networking code was at fault.

### 3. Deployment

No cloud hosting CLI (`flyctl`/`railway`/`vercel`/`gh`/`doctl`/`heroku`) was installed or authenticated in this environment, and creating a Fly.io/Render/Railway account is a human-only step (see below) — I did not create one on your behalf. `ngrok` **was** already installed and authenticated with a valid authtoken on this machine, so I used it to get you a real, working public HTTPS endpoint immediately without needing any further login:

1. Fixed a second real bug found in the process: `npm run build` was emitting to `dist/src/server.js`, not `dist/server.js` as `package.json`'s `start` script and `LAUNCH_GUIDE.md` assumed (tsconfig.json had no `rootDir`, inferred from both `src/` and `tests/`). Added `backend/tsconfig.build.json` (rootDir: `src`, `src`-only) and pointed `npm run build` at it — `dist/server.js` now exists as expected. Typecheck/tests (which use the original `tsconfig.json`, unaffected) still pass at 38/38.
2. Built and started the backend as a persistent background process: `npm run build && node dist/server.js` (PID visible via `ps aux | grep dist/server.js`). Running in mock mode (no `OPENAI_API_KEY` set) — still fully functional, per the mock-mode design.
3. Started `ngrok http 8787`, producing `https://abf8-2a02-a312-41f6-ea80-1c57-214a-927b-1e13.ngrok-free.app`.

**Important limitation:** this ngrok URL is a **temporary development tunnel**, not a permanent hosted deployment. It only works while this Mac is on and both the `node dist/server.js` and `ngrok http 8787` processes keep running, and the URL itself will change if the tunnel is ever restarted (free ngrok tier doesn't reserve the subdomain). This unblocks your phone right now; it is not what you'd ship. For a stable, permanent URL, deploy `backend/` to Fly.io, Render, or Railway per `LAUNCH_GUIDE.md` §4 — that requires you to sign up/log in to one of those, which I cannot do for you (see the human-only step at the end of this section).

### 4. Secret handling

No `OPENAI_API_KEY` was set anywhere in this process. It stays backend-only by design — `Services/API/APIConfig.swift` and the whole `ios/` tree have no field for it, and `.env` doesn't exist on this backend instance (mock mode is fully functional without one; see `backend/.env.example`).

### 5. iOS configuration

Updated both `ios/Config/Debug.xcconfig` and `ios/Config/Release.xcconfig` to point `API_BASE_URL` at the ngrok HTTPS URL above (both configs, since there is no separate permanent production URL yet). Each file's comments now explain exactly why `localhost` doesn't work on-device and what to change once a permanent backend host exists.

### 6. Verification against the deployed endpoint

```
curl -s https://abf8-2a02-a312-41f6-ea80-1c57-214a-927b-1e13.ngrok-free.app/health
# {"status":"ok"}

curl -s -X POST https://abf8-2a02-a312-41f6-ea80-1c57-214a-927b-1e13.ngrok-free.app/v1/discover \
  -H "Content-Type: application/json" \
  -d '{"latitude":54.3487,"longitude":18.6531,"interests":["history","architecture","strange"]}'
# {"status":"found","discovery":{... real Gdańsk "Main City Hall" discovery, real wikipedia.org source ...}}
```

Confirmed working over the public internet, not just localhost — this is what the phone will actually hit.

### 7. Rebuild and bundle verification

Rebuilt via `xcodegen generate` + `xcodebuild ... build` (Debug and Release, both succeeded, zero warnings). Inspected the compiled `Notice.app/Info.plist` directly:

```
"API_BASE_URL" => "https://abf8-2a02-a312-41f6-ea80-1c57-214a-927b-1e13.ngrok-free.app"
```

Grepped the entire compiled app bundle for `sk-[A-Za-z0-9]{10,}` and `OPENAI_API_KEY` — no matches in either configuration. Re-ran the full iOS test suite after these changes: 42/42 still passing.

### 8. Human-only step

**None required to unblock your phone right now** — it should work as soon as you rebuild/reinstall the app (the backend and tunnel are already running). The only human-only step is optional, for a *permanent* (non-ephemeral) backend URL instead of the temporary ngrok tunnel:

**Exact action:** sign up and log in to one hosting provider — recommend **Fly.io** (`flyctl auth login` after `brew install flyctl`) for its generous free tier and simple `fly deploy` flow, though Render or Railway (both have web-dashboard-only flows, no CLI login needed) work equally well per `LAUNCH_GUIDE.md` §4. Once deployed, give me the resulting HTTPS URL and I'll swap it into both xcconfig files and rebuild — no other steps needed on your end.

---

## Activating a real OpenAI key (2026-08-14)

The user added `OPENAI_API_KEY` to `backend/.env` themselves (never pasted into chat, per security guidance). This was the **first time this build ever exercised a real key against the live OpenAI Responses API** — everything before this was mock mode — and it surfaced three more real bugs, all now fixed and tested:

1. **`.env` was never actually loaded.** No `dotenv`-style loader existed anywhere in the backend; `loadConfig()` just read `process.env` directly. `npm run dev`/`npm start` would have silently stayed in mock mode forever regardless of `.env`'s contents. Fixed using Node 22's built-in `--env-file-if-exists` flag (`package.json`'s `dev`/`start` scripts), which loads `.env` when present and is a no-op when it isn't — preserving the zero-secret mock-mode path for fresh checkouts. Bumped `engines.node` to `>=22.9.0` (the flag's minimum version) accordingly.
2. **`npm run build` output didn't match `npm start`'s expectation** (a latent bug, unrelated to the key, only noticed while restarting the backend for real): `tsconfig.json` had no `rootDir`, so `tsc` inferred one from both `src/` and `tests/`, emitting to `dist/src/server.js` instead of `dist/server.js`. Added `backend/tsconfig.build.json` (extends the base config, `rootDir: "src"`, `src`-only) and pointed `build` at it. `typecheck`/`test` still use the original config unaffected.
3. **The real ranking call failed every time** with a 400 `invalid_json_schema` error: `RESPONSE_SCHEMA` in `openai.ts` only listed `selectedCandidateId` in `required`, leaving 8 other properties optional-by-omission — but OpenAI's **strict** structured-output mode requires every property in `required`, with optionality expressed as a `["type","null"]` union instead. Confirmed the exact error message against the live API, fixed the schema (all 9 properties now required, nullable where optional), and updated `ModelSelectionSchema` (Zod) to accept `null` via `.nullish()` to match — `discoverService.ts`'s `??` fallbacks already handled `null` correctly, no change needed there. Added `tests/openai.test.ts` asserting every schema property stays in `required`, guarding against this regressing.

Also improved, once the model was actually reachable: real calls were taking **19–37 seconds** (gpt-5-mini defaults to `reasoning.effort: "medium"`, burning 450+ hidden reasoning tokens per call). Measured `reasoning.effort: "low"` against the live API — same task, same schema — and got equivalent quality at **6–14 seconds**, a real ~3–6x improvement that matters directly for the product's "calm searching state" promise. Since `OPENAI_MODEL` must stay freely configurable (per the brief) and non-reasoning models reject this parameter outright (confirmed: `gpt-4o-mini` returns 400 `unsupported_parameter`), added a self-adapting fallback in `rankWithModel`: try with `reasoning.effort`, and if the API ever rejects it specifically, remember that for the rest of the process and stop sending it — no hardcoded model-name list to go stale. Covered by `tests/openai.test.ts`.

Verified end-to-end against the live API and the public ngrok tunnel with the real key, multiple distinct real Gdańsk discoveries (Main City Hall, St. Mary's Church, Neptune's Fountain, New Jury House), each genuinely well-written and clearly better/more vivid than mock mode's naive first-N-sentences approach. Full backend suite: 41/41 (added 3 tests). No iOS changes were needed for any of this — it's entirely backend-side, and the already-built app on the phone (from the localhost fix above) will pick up the improved backend automatically since it hits the same URL.

---

## Real-world feedback pass: speed, location accuracy, empty state, icon (2026-08-14)

After the user actually walked around with the app on a physical iPhone, three issues surfaced plus a build hygiene gap:

1. **Too slow.** Further cut model latency: `reasoning.effort` dropped from `"low"` to `"minimal"`, per-candidate evidence sent to the model trimmed from 1200 to 500 chars, `max_output_tokens` reduced 1600→1200 to match. Then added a **fast path** in `discoverService.ts`: when the closest candidate is an obvious, strong match (≤60m, matches a selected interest, ≥300 chars of Wikipedia evidence), skip the AI-writing round trip entirely and serve a templated write-up straight from the source text (same quality bar as mock mode's fallback) — cuts response to ~1-2s for these cases, verified live against the deployed tunnel (Neptune's Fountain: 1.16s total, vs. ~13s through the full model path). Less common/ambiguous nearby spots still go through the full model path. User explicitly chose this trade-off (plainer voice on obvious matches) over keeping every result AI-polished.
2. **No specific location shown.** `HomeView.swift` was hardcoding `"Gdańsk · Śródmieście"` for every user regardless of where they actually were. Added `AreaNameResolver` (`Services/Location/AreaNameResolver.swift`), which reverse-geocodes each walk's real fix on-device (never sent to Notice's own backend) and persists it (`UserSettingsRecord.lastKnownAreaName`); Home now shows the user's actual last-known neighbourhood. Deliberately does **not** request location outside an active walk, preserving the existing "location only while noticing" promise — before the first-ever walk, Home still just says "Gdańsk."
3. **Empty state gave nothing.** When nothing nearby clears the "worth interrupting you" bar, `discoverService.ts` now attaches a real, sourced `areaFact` (drawn from the closest candidate that didn't clear the bar) to the `none` response; `EmptyDiscoveryView` renders it as a quiet "While you're here" card with a tappable source link. Kept clearly secondary to preserve the "no weak fact presented as a Discovery" principle.
4. **Missing app icon** (unrelated to feedback, caught while investigating): `AppIcon.appiconset/Contents.json` declared a 1024×1024 slot with no actual image file behind it — that's why the installed app showed as blank/abstract rather than a real icon. Generated and wired up a real icon (cream background, teal compass-star, matching the existing brand mark/colors).

Also diagnosed, not a code bug: the user's earlier reports of "running for 2 minutes" were almost certainly against a **stale build** — the running backend + ngrok tunnel were both confirmed healthy, and a live timed request through the exact same tunnel came back in 13s even before the fast path. **The fixes above only take effect once the app is rebuilt and reinstalled on the device.**

Deferred by explicit user request, not started: background operation with push notifications when something interesting is nearby (a "catch them all" model) — would need `UIBackgroundModes: location`, `CLLocationManager.allowsBackgroundLocationUpdates`, and local/push notifications, plus rethinking the always-on backend cost and battery impact. Flagged as a v2 idea, not attempted here.

Backend: typecheck + 44/44 tests pass. iOS: build succeeds; full test suite passes (41 unit + 8 UI tests, 0 failures) after regenerating the Xcode project (`xcodegen generate`).

**Follow-up same day:** a real-device screenshot showed the plain "Nothing worth interrupting you for—yet." empty state with no `areaFact` card, from a location that isn't Gdańsk's dense old town. Root cause: the `areaFact` fallback only fired when the *tight* ~350m interruption-worthy search found a candidate the AI then rejected — it never fired when that tight search found literally zero candidates, which is exactly what happens outside landmark-dense areas. Added `fetchWideAreaFactCandidate` in `discoverService.ts`: when the normal radius comes up empty, a separate 5km-radius search runs purely to find something sourced to mention as the areaFact (never for a full "discovery" match — that bar is unchanged). Verified live: a sparse-coverage coordinate near Gdańsk that returns zero candidates at 350m now returns a real Wikipedia-sourced areaFact ("Port Island (Gdańsk)") in 1.3s. Backend: 45/45 tests (added 1).

---

## Deploy the backend to Render (2026-08-14)

The user asked to stop depending on this Mac staying on — everything up to this point ran through `node dist/server.js` + an `ngrok http 8787` tunnel on the local machine, so a sleeping Mac or a killed process would silently take the whole app offline. Moved the backend to a permanent host.

1. **Initialized git** at the repo root — the project had no `.git` at all until now. While staging, caught `backend/.env.swp` (a vim swap file that can contain a raw in-progress copy of `.env`, including the OpenAI key) about to be committed; unstaged it and added `*.swp`/`*.swo`/`*~` to `.gitignore` before the first commit. First commit and push went to a new GitHub repo the user created (`https://github.com/rajat4493/notice`).
2. **Render Web Service**, user-configured per `LAUNCH_GUIDE.md` §4 (root directory `backend`, build `npm install && npm run build`, start `node dist/server.js`, `OPENAI_API_KEY` set directly in Render's dashboard by the user). Deployed to `https://notice-4vk8.onrender.com`.
3. **Real bug found immediately**: `/health` worked but `/v1/discover` (and later `/health` too) intermittently returned Render's own `404` with header `x-render-routing: no-server` — Render's edge reporting no reachable instance, even though the app's own logs showed it processing requests successfully. Fixed by explicitly binding `hostname: "0.0.0.0"` in `server.ts`'s `serve()` call — `@hono/node-server`'s default bind can land on an interface a PaaS host's reverse proxy doesn't route to. Some of the observed flakiness immediately after pushing this fix turned out to be a second, separate cause: Render's zero-downtime deploy briefly runs the old and new instance simultaneously, and the edge can be inconsistent for the ~30-60s cutover window — confirmed by waiting for the deploy to fully settle and re-testing (12 consecutive successful requests, Render status page showing "All Systems Operational" throughout).
4. **Repointed the iOS app**: both `ios/Config/Debug.xcconfig` and `Release.xcconfig` now point `API_BASE_URL` at `https://notice-4vk8.onrender.com` instead of the ngrok URL. Rebuilt (`xcodegen generate` + `xcodebuild build`) and confirmed via `plutil -p` on the compiled `Info.plist` that the new URL actually reached the binary — same verification method as the original localhost→ngrok fix.

**Known tradeoff, not a bug**: Render's free tier spins the service down after ~15 minutes of inactivity; the first request after idle takes 30-50s to cold-start. Noted in the Debug/Release xcconfig comments.

Backend: 45/45 tests pass (unchanged by this pass — no scoring/logic changed, only the bind call). iOS: build succeeds against the new xcconfigs; full test suite re-run to confirm.

**Follow-up (same day):** user reported the empty state was still slow after all the above. Real bug: `fetchWideAreaFactCandidate` did a *second*, sequential network fetch (5km radius) whenever the tight 350m search came up empty — on top of the first (empty) tight-radius fetch, doubling latency on exactly the path that should be fastest. Fixed by fetching once at the wide radius and deriving both sets from it: the interruption-worthy candidates via an explicit in-process filter to `searchRadiusMeters` (previously this cutoff only existed implicitly via the radius param sent to the candidate source — fine for the real Wikipedia source, but meant tests using a radius-ignoring test double were silently relying on unfiltered results), and the areaFact fallback as the nearest of the full wide set, no second call. Caught in the process: `goodCandidate` in `discoverService.test.ts` was actually ~374m from the test's request coordinates (just over the 350m radius) and had only been "passing" because no code-level distance filter previously existed — moved it to ~64m away, a genuine near fixture. Verified live: the same previously-slow empty-state coordinate now responds in 0.6-1.0s (was two sequential Wikipedia round trips plus response overhead). Backend: 45/45 tests pass.

---

## Background Noticing: opt-in background operation + notifications (2026-08-14)

The user wants a "Pokémon Go for places" experience — walk around with the app closed and get a notification when something's nearby. Planned via `EnterPlanMode` given the real scope jump involved (see the plan file this session referenced for the full design rationale). Full design writeup lives in this session's plan; summarized here.

**Key decision:** built on `CLLocationManager.startMonitoringSignificantLocationChanges()` (SLC), not continuous background tracking or geofencing. SLC wakes the app roughly every 500m-3km of movement, works even from fully terminated, and — critically — needs only "Always" location authorization, no `UIBackgroundModes: location` capability at all. Much lower battery cost and App Review risk than continuous tracking, at the honest cost of coarse (not instant) wake-up timing.

**Off by default, explicit opt-in.** The app's existing copy (`LocationRationaleView`, `SettingsView`'s privacy section) promises location is used "only while actively walking" — background monitoring is a different contract, so it's a brand new toggle (`UserSettingsRecord.backgroundNoticingEnabled`, default `false`) in Settings, gated behind a new one-time rationale screen (`BackgroundNoticingRationaleView`) that states the tradeoff plainly before requesting Always location + notification permission. Turning it off (`AppEnvironment.disableBackgroundNoticing()`) stops SLC monitoring immediately, no confirmation needed.

**New files:**
- `Services/Location/BackgroundDiscoveryMonitor.swift` — the actual monitor. Deliberately separate from `WalkEngine` (no heading, no `WalkState`, no UI movement-gating): on each SLC wake, calls the same `DiscoveryAPIClient.discover(...)` and `PersistenceStore.excludedDiscoveryIds()` the foreground flow uses, and on a `found` result, records it as seen immediately (unlike the foreground flow, there's no interaction loop to rely on for dedup) and schedules a local notification. On `none` or a failure, does nothing — same "honest silence" principle as the core experience.
- `Services/Notifications/NotificationScheduling.swift` — thin `UNUserNotificationCenter` abstraction (real + mock), matching the existing `LocationProviding`/`DiscoveryAPIClient` pattern so the monitor is unit-testable without a real permission prompt.
- `App/NoticeAppDelegate.swift` — the app's first `UIApplicationDelegate` (previously pure SwiftUI `App` lifecycle), added via `@UIApplicationDelegateAdaptor` solely to register as `UNUserNotificationCenterDelegate` and turn a tapped notification into a `NotificationCenter` post (`.noticeBackgroundDiscoveryTapped`) that `RootView` observes to deep-link straight into that `Discovery` via `DiscoveryCardView`, bypassing Home/onboarding.
- `Features/Settings/BackgroundNoticingRationaleView.swift` — the opt-in rationale screen described above.

**Extended:** `LocationProviding` gained `requestAlwaysAuthorization()`/`startMonitoringSignificantLocationChanges()`/`stopMonitoringSignificantLocationChanges()`, implemented in both `CoreLocationProvider` (real) and `MockLocationProvider` (test-observable via `isMonitoringSignificantLocationChanges`). SLC-triggered fixes flow through the same `locationUpdates()` stream `WalkEngine` already uses — both can subscribe independently, no conflict. Added `NSLocationAlwaysAndWhenInUseUsageDescription` to `Info.plist`.

**Explicitly out of scope for this pass:** geofencing/precise proximity alerts (possible future refinement once SLC is validated in the wild), any change to the core foreground walk experience, and any background activity at all while the toggle is off.

**Testing:** new `NoticeTests/BackgroundDiscoveryMonitorTests.swift` (7 tests) covering start/stop, found → notification + seen-record, none → no notification, no-interests → no notification, and the permission-gated `requestPermissionsAndStart` success/failure paths — all against mocks, no real device needed. Full iOS suite: 48 unit + 8 UI, 0 failures. Backend unchanged (no backend changes were needed — `/v1/discover` is already stateless per-request).

**Caught during verification, not a regression:** the on-device SwiftData store failed to lightweight-migrate when the new `backgroundNoticingEnabled` field was added (`CoreData: error: ... Validation error missing attribute values on mandatory destination attribute`) — but `PersistenceStore`'s existing self-heal (delete-and-recreate once, see the earlier SwiftData bug entry in this file) handled it transparently, confirmed by the test run completing normally despite the logged error. This means real installs will silently reset their local "seen discoveries" history and last-known-area-name once on this update — expected, not data to be concerned about (nothing server-side, no account).

**Not yet done, needs a real device:** manual verification (enable the toggle, grant Always + notification permissions, background/kill the app, trigger an SLC-equivalent location change via Xcode's location simulation or an actual walk, confirm a notification arrives and tapping it opens the right discovery) — this can't be exercised in Simulator/CI and is the next concrete step once this ships to the phone.

---

## Adaptive presentation: editorial / cinematic / calm (2026-08-14)

**Locked product/architecture decision** — see `docs/PRESENTATION_SYSTEM.md` for the full writeup (the user's verbatim directive, the resolved design questions, and what's deliberately deferred). Summary here.

Three automatically-resolved presentation styles for discoveries — editorial (default), cinematic (excellent sourced media or ambient night hours), calm (sensitive subjects, accessibility, unavailable media, system screens) — with no user-facing theme picker. Resolution is pure and synchronous (`PresentationStyle.resolve`, `ios/Notice/Models/PresentationStyle.swift`) — no network/model request, satisfying the user's explicit performance constraint.

**Backend**: `WikipediaCandidateSource` now requests `pageimages` in the same MediaWiki API call it already made for extracts (`prop=extracts|info|pageimages&piprop=thumbnail&pithumbsize=1200`) — a real, sourced thumbnail with zero additional network round trips. Flows through as `Discovery.media` (optional), attached server-side exactly like `source`/`place`, never touched by the model.

**iOS**: `NoticeAsyncImage` (placeholder-first, fixed-height, in-memory cached, permanent-fallback-on-failure) renders real media when present. `DiscoveryCardView` resolves and applies atmosphere per style — calm is today's exact unchanged treatment; editorial adds a real-photo attempt; cinematic adds a dark palette (via `\.colorScheme` environment override) and a soft glow on the primary action. `HomeView`/`WelcomeView` get a simpler night-only cinematic variant reusing existing illustrations under the same dark override, since there's no `Discovery` to resolve a content-based style from there.

**Real bug found and fixed via a binary-search debugging pass**: an initial cinematic design used a taller (220pt vs 140pt) image slot. This reproducibly broke `DiscoveryDetailSheet`'s `.sheet` presentation under UI test automation — `testDiscoveryDetailSheetPresentsExpectedSections` failed 100% of the time whenever cinematic was active (which was every test run once evening hit, via the night-fallback rule). Root-caused by isolating one variable at a time across 6 rebuild-and-test cycles: first suspected `.preferredColorScheme` (it also mutates the hosting window's `UITraitCollection`, not just the SwiftUI color environment — confirmed real via a second, separate finding) and replaced it with a pure `.environment(\.colorScheme, ...)` override (new `ConditionalDarkColorScheme` view modifier, `ios/Notice/DesignSystem/ConditionalDarkColorScheme.swift`) — the sheet still failed. Force-set style to `.editorial` → passed; force-set to `.cinematic` with color scheme and the button glow shadow both neutralized → still failed; only reverting the image height to a uniform 140pt (with color scheme and shadow both restored) → passed, confirmed on 2 back-to-back runs. Cinematic now differentiates purely via the dark palette + glow, never image height. The `.preferredColorScheme`-vs-`.environment` finding was kept as the safer pattern anyway (used in `HomeView`/`WelcomeView` too) even though it turned out not to be this specific bug's cause, since it's a real, separate footgun worth avoiding regardless.

Also fixed in passing: a mock discovery (`MockDiscoveryAPIClient.allDiscoveries[0]`) had briefly been given real sample media for preview purposes, which flowed into the UI test suite's mock API client and changed that entry's resolved style — reverted to `media: nil` there; the sample media now lives only in `DiscoveryCardView`'s own "Cinematic" `#Preview`, decoupled from the shared test fixture.

New tests: `PresentationStyleTests.swift` (7), `NightHoursTests.swift` (2), `NoticeAsyncImageTests.swift` (4) — all against pure logic or mocked loaders, no real network/device needed. Backend: `candidates.test.ts` gained coverage asserting the `pageimages` param and thumbnail parsing; `discoverService.test.ts` gained coverage asserting `media` flows through both the fast and full model paths untouched.

**Full suite, final state**: backend 50/50; iOS 61 unit + 8 UI tests, 0 failures.

**Not yet deployed**: the backend `media`/`pageimages` change is only local — Render is still running the pre-existing code, so `Discovery.media` is `nil` for every live request until this is pushed and redeployed. Real photos won't appear in the running app until then.

*(Later same day: pushed and redeployed — confirmed live via a real request returning a real Wikimedia thumbnail for Neptune's Fountain.)*

---

## Finish-in-background notification for an in-progress search (2026-08-15)

Distinct from `BackgroundDiscoveryMonitor` (the always-on, SLC-triggered opt-in from earlier) — this is a smaller, no-new-permission addition: if the user backgrounds the app while an *already-started* foreground search (`WalkEngine` in `.locating`/`.searching`) is still in flight, let it finish and notify instead of silently discarding it. Backgrounding a `fullScreenCover`-presented `WalkView` does **not** trigger `.onDisappear` (that only fires on actual dismissal), so the search was already surviving structurally — the two real gaps were that (a) iOS suspends an ordinary foregrounded app within seconds of backgrounding, before an in-flight network call can finish, and (b) even if it did finish, nothing scheduled a notification for a state change nobody could see.

Fixed with:
- `Services/Background/BackgroundTaskManaging.swift` — thin abstraction over `UIApplication.beginBackgroundTask`/`endBackgroundTask` (the standard ~30s extension, no special entitlement), real + mock implementations, same pattern as `LocationProviding`/`NotificationScheduling`.
- `WalkEngine` gained `notificationScheduler`/`backgroundTaskManager` dependencies, a `handleScenePhaseChange(isBackground:)` method (extends execution only while actively searching; a no-op if a discovery/empty/error card is already showing), and now schedules a local notification — reusing the same `NotificationScheduling` built for `BackgroundDiscoveryMonitor` — if a search resolves to `.found` while backgrounded. `.none`/`.failure` while backgrounded stay silent, matching the rest of the app's "no weak signal" principle. Notification permission is requested (best-effort, fire-and-forget) at `startWalk()` time — independent of and much lighter than `BackgroundDiscoveryMonitor`'s Always-location opt-in, since this never needs location access beyond what a normal walk already has.
- `WalkView` reads `\.scenePhase` and forwards background/foreground transitions to the engine.

5 new tests in `WalkEngineTests.swift` covering: background task begins only while actively searching, found-while-backgrounded schedules a notification and ends the task, found-while-foregrounded schedules nothing, returning to foreground ends a still-pending task. Full iOS suite: 66 unit + 8 UI tests, 0 failures — no regressions, and this pass deliberately touched no image heights or color-scheme logic (the two things implicated in the previous session's UI test regression).

---

## Background-notification bug fixes from real-device testing (2026-08-15)

Real-device testing surfaced two genuine bugs in the finish-in-background feature above, both visible in Xcode's console:

1. **`Background task still not ended after expiration handlers were called`** — the expiration handler ended the task via `Task { @MainActor in ... }`, an extra scheduling hop that on a real device sometimes didn't run before iOS's own watchdog fired (a real termination risk, not just a log message). Fixed with `MainActor.assumeIsolated` for a synchronous, immediate end, since UIKit already invokes the handler on the main thread.
2. **The extension covered both `.locating` and `.searching`.** `.locating` waits on a GPS fix from a regular (non-background-mode) `CLLocationManager`, which iOS pauses almost immediately once genuinely backgrounded (no background-location entitlement is requested, by design). Extending for it just burned the ~30s budget waiting for a fix that likely never arrives — explaining why the task hit its expiration (~26s elapsed) and no notification ever fired despite the app "working" once reopened. Narrowed to `.searching` only.

Also added structured logging (`os.Logger`) at every step of the scene-phase/background-task/notification path, and fixed the real notification scheduler silently swallowing errors from `UNUserNotificationCenter.add(_:)` via `try?` — it now checks and logs the actual `authorizationStatus` before scheduling and surfaces any thrown error, so a future failure is diagnosable from the console instead of silent. `WalkEngineTests` updated for the `.searching`-specific trigger (needs a small artificial delay to have a real window to observe `.searching` before the mock resolves). Full iOS suite: 67 unit + 8 UI tests, 0 failures.

Root cause of "no notification at all despite it being enabled" was not fully isolated on this pass — permission was confirmed granted on the device, so the logging above is what the next real-device test needs to pinpoint whether it's the ~30s budget (plausible if the Render backend was cold) or something else.

---

## Minimalist visual redesign: Home + Discovery card (2026-08-15)

Strong negative feedback prompted this pass: the app's default (non-cinematic) look — Home, everyday discovery cards, i.e. what's seen essentially every session — read as "ugly"/"the worst possible UI/UX" despite five detailed reference mood boards having been shared earlier. Root cause, acknowledged directly: the presentation-system work (see above) treated "editorial/calm" as "leave the pre-existing screens exactly as they were" and only invested real design effort in the cinematic night variant, which is rarely seen — the screens that actually matter every day never got redesigned toward the boards at all.

User confirmed direction: anchor the default look on the boards' minimal/calm reference set (thin line icons, soft abstract shapes, quiet restraint) — "make it minimalistic if needed but keep it classy and beautiful."

**Process change from the presentation-system pass**: that pass shipped without ever visually verifying the result — coded blind, user was the first to see it. This pass built to Simulator and captured real screenshots via a temporary XCUITest tour (`XCTAttachment(screenshot:)`, exported via `xcresulttool export attachments`, viewed directly) at every screen before calling it done. This caught a real process lesson worth recording: the first capture attempt showed blank screens for `DiscoveryCardView` because the screenshot landed mid-fade-in (the card's `.onAppear` opacity animation) — fixed by asserting on the wait result (the first draft of the throwaway test discarded it) and adding a brief settle delay before screenshotting a freshly-appeared animated view. Once fixed, the real screenshots confirmed a clean, quiet result before showing the user anything.

Changes:
- `ImagePlaceholderView` — replaced the accent-tinted box + illustrated skyline/star with a single thin-line SF Symbol (the discovery's own category glyph) on a bordered neutral surface, no colored fill. Gained an optional `category` param, threaded through from `DiscoveryCardView`/`DiscoveryDetailSheet`.
- `canvas`/`divider` color tokens — lightened/softened (canvas less amber-saturated, divider hairline alpha reduced ~45%) for a quieter paper-like background.
- `Buttons.swift` — `SecondaryButtonStyle`'s border/text opacity reduced so the primary action stays unambiguous; `PortalButtonStyle` (Home's "Start Noticing") lost its amber inner-stroke ring and had its glow shadow substantially softened (radius up, opacity way down) — quieter confidence instead of a strong glow.
- `WelcomeView` — dropped the illustrated skyline+figure entirely in favor of a single centered compass-star mark and generous whitespace.
- `HomeView` — replaced the illustrated skyline above the greeting with the same small compass-star mark.
- `DiscoveryCardView` — loosened internal spacing (section gaps `sm`→`md`, extra breathing room before "Why it matters" and around the compass) for clearer grouping.

Explicitly not touched: `PresentationStyle` resolution logic/cinematic style (already shipped and confirmed working — this was a visual pass on the calm/editorial baseline only), Settings, onboarding steps beyond Welcome, error/empty states, backend.

Full suite: 67 unit + 8 UI tests, 0 regressions from the pre-existing baseline.

---

## Background Noticing moved into primary onboarding (2026-08-15)

User feedback, direct and unambiguous: "The whole objective of the app is that I am at certain location and it should nudge me, not that it should wait for me to reach out... otherwise I would use google lens or chatgpt images." The always-on background nudge was built (see the two entries above) but shipped as an opt-in toggle buried in Settings — low discoverability for what the user considers the app's actual core value, with the on-demand "open app, tap Start Noticing" flow as the *de facto* primary path by default.

Fixed by making it a real step in first-launch onboarding, not just a Settings toggle:
- `BackgroundNoticingRationaleView` refactored to take an `onContinue: () -> Void` closure instead of relying on `@Environment(\.dismiss)`, so the same view works both inline as an onboarding step (advance to next step) and as a Settings sheet (dismiss) — no duplicated UI.
- `RootView.FirstLaunchFlow` gained a `.backgroundNoticing` step between location rationale and `completeOnboarding()`. Still skippable via "Not Now" — Apple requires the underlying Always-location/notification permissions to stay genuinely optional, so this changes prominence, not coercion.
- `WalkFlowUITests.completeOnboardingAndStartWalk` updated for the new step (taps "Not Now" to reach Home deterministically in tests, rather than triggering a real system permission alert XCUITest can't drive).
- Verified via a temporary XCUITest screenshot capture (same technique as the redesign pass above) that the new step renders correctly before considering this done.

**Existing installs won't see this** — `RootView` only shows `FirstLaunchFlow` when `hasCompletedOnboarding` is false, which is already true on any device that's been through onboarding before. The user was already instructed to fully delete and reinstall the app (not just rebuild) to test the real location-nudge scenario — that also happens to be necessary to see this new onboarding step, and resets iOS's own permission-grant memory for the app, ruling out any stale grant/denial from earlier ad-hoc testing.

Full suite: 67 unit + 8 UI tests, 0 regressions.

---

## Debug "Send Test Notification" button + a significant testing-methodology gap found (2026-08-15)

User asked directly whether background notifications actually work, and for a way to simulate it, since they hadn't yet been anywhere with a nearby discovery to naturally trigger one. Two things came out of chasing this:

**A real gap in every prior "verification" this project has done for notifications.** `AppEnvironment.preview()` — used whenever a UI test passes `-UITestMode` — defaulted to `MockNotificationScheduler()`, which stores identifiers in memory and never touches `UNUserNotificationCenter` at all. Every previous automated check of the notification feature (this whole project) only ever validated the mock's in-memory bookkeeping, never real OS-level permission or delivery. Fixed with a `-UseRealNotifications` launch argument (`NoticeApp.swift`) that swaps in the real `UNNotificationScheduler` while keeping location/discovery data mocked for determinism — the first time this project's automated tests have exercised the real notification pipeline end-to-end.

**Debug button**: `AppEnvironment.sendTestNotification()` + a `#if DEBUG`-only "Send Test Notification" section in `SettingsView`, wired to the same `NotificationScheduling` protocol `WalkEngine`/`BackgroundDiscoveryMonitor` use. Bypasses location/search entirely — isolates "does notification delivery itself work" from "was anything actually found nearby," so the user can self-check this on their real phone independent of location.

**Verification, and what it actually took to get a real answer**: built a temporary XCUITest to drive the button and capture the result, iterating through three real failure modes before landing on proof:
1. First run: button unreachable — it's the last Settings section, off-screen in a lazily-materialized SwiftUI `List`. Fixed with a scroll loop before checking existence.
2. Second run (mock scheduler, before the `-UseRealNotifications` fix above): no banner, because nothing was ever really scheduled with iOS — this is what surfaced the mock-vs-real gap above.
3. Third run (real scheduler): console log positively confirmed a real system banner rendered (`"Default interruption handler ignoring non-alert type element 'NotificationShortLookView' BannerNotification"`), but the screenshot — taken after backgrounding the app and a fixed delay — showed a plain Home Screen. Root cause: `scheduleDiscoveryNotification` uses `trigger: nil`, so delivery is near-instant while the app is still in the foreground; the app's own `UNUserNotificationCenterDelegate.willPresent` (already correctly implemented in `NoticeAppDelegate`, returning `[.banner, .sound]`) renders it as a foreground overlay banner, not a Home Screen banner — and by the time the test backgrounded the app, the transient banner had already auto-dismissed.
4. Fixed the test to burst-capture (`XCUIScreen.main.screenshot()`, ~300ms apart) immediately after tapping the button, without backgrounding. On a repeat run with permission already granted (so no system alert delay ate the window), this caught it directly: a real banner reading "Notice: Test notification — If you can see this, notification delivery is working correctly." with the "now" timestamp, rendered on top of the Settings screen.

This is the first time in this project that a real notification banner has been visually confirmed end-to-end (permission request → grant → schedule → OS delivery → banner render), rather than inferred from logs or mock state. Temporary test deleted before commit per the established pattern. Full suite: 67 unit + 8 UI tests, 0 regressions.

**What this does and doesn't prove**: it proves the notification delivery pipeline itself is sound. It does *not* prove Significant Location Change (SLC) — the actual mechanism behind "walk somewhere new and get pinged" — works, because the iOS Simulator has no real cell-tower/hardware SLC emulation to test against. That part still needs the user to test on their real phone: rebuild, tap "Send Test Notification" in Settings to confirm delivery works on their device (decoupled from location), and separately, actually walk somewhere new with Background Noticing enabled to confirm the real trigger fires — silence when nothing is nearby is correct behavior, not a bug, per the app's "no weak signal" design.

---

## Glassmorphism pass on the default look (2026-08-15)

User feedback on the minimalist redesign above: on-device, permissions/settings were confirmed correct, but the visual result itself "looks so so bad... should be more attractive." Asked directly for a "minimalist but wow effect" look, inspired by modern web/app design. Offered three concrete directions (bold gradient/mesh backgrounds, glassmorphism/depth, oversized bold typography); user picked glassmorphism.

New reusable primitives:
- `AmbientBackground` — two heavily blurred, low-opacity color blobs (accent teal, highlight amber) anchored toward opposite corners over the base `canvas` fill. Static (no motion), so Reduce Motion has nothing to disable. Gives translucent materials elsewhere something to actually show through.
- `GlassSurface.swift` — `.glassSurface(cornerRadius:)` view modifier: `.ultraThinMaterial` fill, a light-catching diagonal rim gradient, soft drop shadow. Falls back to an opaque `Color.surface` fill with a flat divider border when Reduce Transparency is on — same shape/position, just no blur. Also exports `GlassListRowBackground` for `.listRowBackground` use in Settings' `List`.

Applied across the board: `SurfaceCard` (discovery card, area-fact card) now uses `.glassSurface()` instead of a flat fill; Home/Welcome/WalkView/DiscoveryCardView swapped their flat `Color.canvas` background for `AmbientBackground`; Settings' row backgrounds swapped from flat `Color.surface` to `GlassListRowBackground`. `SecondaryButtonStyle` became true frosted glass (was a flat hairline outline); `PrimaryButtonStyle` and the Home portal button gained a top sheen gradient + accent-colored glow shadow for depth on top of their existing solid fill (kept solid, not glass, for text legibility).

**Iteration on the portal button**: the first pass kept the existing tall-oblong "Start Noticing" shape, just with the new glass/glow chrome — user singled this out as not beautiful. Offered three concrete shape alternatives (perfect circle, wide short pill, squircle tile) with ASCII previews; user picked the wide short pill. `StartNoticingPortal` changed from a stacked icon-above-two-line-text `VStack` in a tall fixed-size (168×204) capsule to a single-line icon+label `HStack` in a wide capsule matching the rest of the app's button family (`maxWidth: .infinity`, fixed height 72pt) — same glass sheen/glow treatment, just proportioned like a normal (large) button instead of a stretched oval. `NoticeSpacing.portalWidth`/`portalHeight` collapsed to a single `portalHeight` token.

Verified via a temporary XCUITest screenshot tour (Welcome, Home, Settings, discovery card) in both the current dark-mode rendering and light mode — same technique as prior passes, deleted before commit. Note: at the time of testing it was past 20:00 device-local time, so Home/Welcome correctly showed the pre-existing "cinematic" night override (forced dark regardless of system Light/Dark setting) rather than true light-mode editorial — confirmed this is expected/by-design, not a bug, and trusted the semantic-color-token approach to carry correctly into daytime light mode without a dedicated screenshot of that exact combination.

Full suite: 67 unit + 8 UI tests, 0 regressions.

---

## Background notification gap: silent on `.none` outcome (2026-08-15)

Real on-device report, with logs: user started a walk, backgrounded the app mid-search (moved to another app), and — like asking an AI assistant a question and getting notified once the answer is ready, even if the answer is "I don't know" — expected a notification once the search finished. Logs showed the search *did* complete correctly while backgrounded (`discover request resolved, isBackgrounded=true, outcome=none`) and the empty state (with its consolation area fact) was there waiting the next time they opened the app — but no notification fired, so they had no way to know it was done without reopening.

Root cause: `WalkEngine.requestDiscovery`'s background-notification logic only ever fired on `outcome == .found` — the `.none` (empty) branch just set state and returned, even when backgrounded, per the existing "no weak signal" principle (silence when nothing is found). That principle is right for the *foreground* empty state (no need to interrupt with a popup for "nothing here"), but it doesn't hold for the *backgrounded* case — there, silence doesn't mean "appropriately quiet," it means "the user has no idea the search that they started is over."

Fixed by notifying on background completion for the `.none` case too, content proportional to what's actually there: the real area fact's text when one exists (same fact the empty-state UI would have shown, never fabricated), or a plain "Nothing worth interrupting you for nearby right now." line when there truly is nothing to say. Mirrors the `.found` branch's existing isBackgrounded-gated notification, same identifier-per-notification pattern. Tapping a `.none` notification opens the app to Home (no specific discovery to deep-link to, unlike a tapped `.found` notification) — safe no-op, not a crash, since `BackgroundDiscoveryMonitor.discovery(forNotificationId:)` just returns nil for an unrecognized id.

Added two unit tests (`testEmptyWhileBackgroundedSchedulesClosureNotification`, `testEmptyWhileForegroundedDoesNotScheduleNotification`) mirroring the existing `.found` background/foreground pair. Full suite: 69 unit (+2) + 8 UI tests, 0 regressions.
