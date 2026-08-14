# Notice — Launch Guide

This guide gets you from this checkout to Notice running on your own iPhone in Gdańsk (or anywhere — the app works wherever there's Wikipedia coverage nearby).

## 0. What's already verified vs. what you must verify

Verified in this environment, on real Xcode with a real Simulator (see `PROGRESS.md` for full details):
- Backend installs, type-checks, and passes its full test suite (38 tests); a live request against real Gdańsk coordinates returns a real sourced discovery in mock mode.
- `ios/project.yml` generates `Notice.xcodeproj` via XcodeGen.
- **The iOS app builds successfully** (`xcodebuild ... build`, Debug and Release configurations, zero warnings under our control).
- **All 42 iOS tests pass** (`xcodebuild ... test`: 36 unit + 6 UI tests).
- **Every required screen/state was visually reviewed** via screenshots captured against the real running app in Simulator — see `docs/screenshots/` and `PROGRESS.md`.
- No OpenAI key, secret, or credential exists anywhere in `ios/` or in the built app bundle (checked by grep, including the compiled `.app`).
- Several real bugs surfaced only by actually compiling/running the app were found and fixed — see `PROGRESS.md` for the list (a SwiftData attribute-type crash, a persistence crash-on-corruption path, `API_BASE_URL` silently failing to reach the app via two compounding xcconfig/Info.plist issues, a location-mock race condition, and a SwiftUI accessibility duplicate-node bug).

**Not verified here** — no physical iPhone or Apple ID is available in this environment:
- Physical-device install and signing.
- The manual device test checklist (§12 below) — mobile-data walk test, real GPS/compass behavior.

**Update after physical-device testing:** the app installed and ran on a real iPhone, but showed "Notice can't connect right now" after location was granted. Root cause: `Debug.xcconfig` pointed at `http://localhost:8787`, which only resolves on Simulator (shared network stack with the Mac) — on a real device, `localhost` means the phone itself. Fixed by pointing both `Debug.xcconfig` and `Release.xcconfig` at a live ngrok HTTPS tunnel onto the backend, verified end-to-end with a real `POST /v1/discover` call and a rebuilt/reinstalled app. Full detail in `PROGRESS.md`'s "Physical-device connectivity fix" section, including a second real bug found in the process (`npm run build`'s output path didn't match `npm start`'s expectation) and why the current URL is temporary — §4 below explains the permanent-hosting options.

---

## 1. Prerequisites

Detected on this machine:

| Tool | Detected | Needed for |
|---|---|---|
| Node.js | v22.23.2 | backend |
| npm | 10.9.8 | backend |
| **Xcode.app** | **26.6 (build 17F113), installed** | iOS build/Simulator/device |
| iOS Simulator runtime | 26.5 | running the app in Simulator |
| XcodeGen | installed via Homebrew (`brew install xcodegen`) | generating `Notice.xcodeproj` |
| Homebrew | 6.0.15 | installing XcodeGen |

If Xcode is ever reinstalled or updated, re-run once:

```bash
sudo xcode-select -s /Applications/Xcode.app
sudo xcodebuild -license accept
xcodebuild -downloadPlatform iOS   # downloads the matching Simulator runtime if missing
```

---

## 2. Backend: install, type-check, test, run

```bash
cd notice/backend
npm install
npm run typecheck
npm test
npm run dev
```

`npm run dev` starts the server on `http://localhost:8787` in **mock mode** (no `OPENAI_API_KEY` set). Mock mode still calls real Wikipedia geosearch and returns a real, sourced discovery — it just skips the OpenAI ranking/rewriting step and picks the top-scored candidate deterministically. This is enough to develop and demo the full iOS app with zero API cost and zero secrets.

Sanity check while it's running:

```bash
curl -s http://localhost:8787/health
curl -s -X POST http://localhost:8787/v1/discover \
  -H "Content-Type: application/json" \
  -d '{"latitude":54.3487,"longitude":18.6531,"interests":["history","architecture","strange"]}'
```

You should get back a `"status":"found"` discovery about somewhere in central Gdańsk with a real `wikipedia.org` source URL.

## 3. Get a real OpenAI key (for real ranking/rewriting quality)

1. Go to platform.openai.com → **Dashboard → API keys**.
2. Create a **restricted project key** (not your main/org key): scope it to the "Responses API" only if the UI offers per-capability scoping, and to a dedicated project for this app so you can track spend and revoke it independently of anything else you use OpenAI for.
3. **Set a low monthly budget and usage alert** on that project (Dashboard → your project → Limits/Billing). Start conservative — a few dollars — since V1 traffic should be light.
4. Set it locally, never in a committed file:
   ```bash
   cd notice/backend
   cp .env.example .env
   # edit .env and set OPENAI_API_KEY=sk-...
   ```
   `.env` is already in `.gitignore` — confirm with `git check-ignore backend/.env` if you initialize git. (`npm run dev`/`npm start` load it automatically via Node's `--env-file-if-exists` — requires Node ≥22.9.0, already reflected in `engines` in `package.json`.)
5. Restart the backend process (`npm run dev`, or `npm run build && npm start` if running the built version) so it picks up the new `.env`. The startup log will stop printing "OPENAI_API_KEY not set — running in mock ranking mode."
6. Optionally set `OPENAI_MODEL` in `.env` to try a different model; the default (`gpt-5-mini`) is chosen for cost/speed and is fully configurable without a code change — including automatically adapting its `reasoning.effort` usage per-model (see `PROGRESS.md`).

**Never** put this key in `ios/`, in an Xcode build setting that ships in the app bundle, in `Info.plist`, or in the app's Keychain. The iPhone never needs it — it only ever talks to your backend.

## 4. Deploying the backend

The backend is plain Node/TypeScript on Hono (`@hono/node-server` for local dev), portable to most Node-compatible hosts (Fly.io, Render, Railway, a VPS, or an edge platform after swapping the entry adapter). Minimal steps for any of them:

1. `npm run build` (compiles to `dist/`, entry point `dist/server.js`).
2. Set environment variables on the host: `OPENAI_API_KEY`, `OPENAI_MODEL` (optional), `PORT` (if the host requires a specific one), and any of the tuning vars in `.env.example`.
3. Start command: `node dist/server.js`.
4. Confirm `GET /health` responds, then point both iOS build configs at the deployed HTTPS URL (step 5 below).

Set the budget/alert from step 3 on whatever OpenAI project key you use in production, separate from any local development key if you'd like cleaner spend tracking.

**Current state of this checkout:** both `Debug.xcconfig` and `Release.xcconfig` point at a live **ngrok tunnel** (`ngrok http 8787`) onto a locally-running `node dist/server.js`, not a permanent host — see the comments in those two files and `PROGRESS.md`'s "Physical-device connectivity fix" section for exactly why and how. This works today but is temporary: the tunnel URL changes if `ngrok` restarts, and stops working entirely if this Mac, the backend process, or the tunnel goes down. Treat it as a bridge to real testing, not a destination.

For a **permanent** URL, pick one host and follow its own quick-start (all require creating an account and logging in — a human-only step no agent can do for you):

- **Fly.io** — `brew install flyctl`, `flyctl auth login`, then from `backend/`: `fly launch` (accept the Node detection), `fly secrets set OPENAI_API_KEY=sk-...`, `fly deploy`. Gives a `https://<app>.fly.dev` URL.
- **Render** — render.com → New → Web Service → connect this repo (root directory `backend/`) → Build Command `npm install && npm run build` → Start Command `node dist/server.js` → add `OPENAI_API_KEY` under Environment. Gives a `https://<app>.onrender.com` URL. No CLI needed.
- **Railway** — railway.app → New Project → Deploy from repo (root `backend/`) → same build/start commands and env var as Render. Gives a `https://<app>.up.railway.app` URL.

Once you have a permanent URL, replace the ngrok URL in both xcconfig files with it (step 5) and you're done with deployment — no need to keep the ngrok tunnel or your Mac running for the app to work anymore.

## 5. Configure API base URLs for iOS

Wired in `ios/Config/Debug.xcconfig` and `ios/Config/Release.xcconfig` (both currently point at the ngrok tunnel above — see §4). To switch to a different backend, edit the `API_BASE_URL` line in either file — **remember xcconfig treats a literal `//` as a comment**, so write `https:$()/$()/your-host.example.com`, not `https://your-host.example.com`, or the URL will be silently truncated (this caused the original "can't connect" bug on a physical device, compounded with `localhost` only being reachable from Simulator, never a real iPhone). Re-run `xcodegen generate` after any `project.yml` change (plain xcconfig edits don't require regeneration, just a rebuild).

## 6. Generate and open the Xcode project

```bash
cd notice/ios
xcodegen generate
open Notice.xcodeproj
```

## 7. Signing: add your Apple ID and a unique bundle id

1. In Xcode, select the **Notice** project → **Notice** target → **Signing & Capabilities**.
2. Under **Team**, choose your Apple ID (Xcode → Settings → Accounts to add it first if needed — a free personal team works for Simulator and your own device).
3. Change **Bundle Identifier** from the placeholder `com.headsup.notice` to something unique to you, e.g. `com.<yourname>.notice`. Do this in `ios/Config/Debug.xcconfig` and `ios/Config/Release.xcconfig` (both have `PRODUCT_BUNDLE_IDENTIFIER`), then re-run `xcodegen generate`, or edit it directly in Xcode's Signing tab (Xcode will offer to update it for you — either works, but the xcconfig is the source of truth if you regenerate).

## 8. First build

This has already succeeded in this environment (see `PROGRESS.md`), so it should build cleanly for you too:

```bash
xcodebuild -project Notice.xcodeproj -scheme Notice -destination 'generic/platform=iOS Simulator' build
```

or just hit **Run** in Xcode targeting an iPhone Simulator.

Once it builds:

```bash
xcodebuild -project Notice.xcodeproj -scheme Notice -destination 'platform=iOS Simulator,name=iPhone 16 Pro' test
```

This should report `** TEST SUCCEEDED **` across all 42 tests (36 unit + 6 UI).

## 9. Simulator location testing with Gdańsk coordinates

Two options, both already supported by the code:

- **Simulator menu**: with the app running, Simulator → Features → Location → Custom Location, and enter e.g. `54.3487, 18.6531` (Gdańsk Main Town Hall). To simulate walking, use **Custom Location** with periodic updates, or:
- **GPX route**: a sample route is at `ios/Notice/Resources/GdanskWalk.gpx`. In Xcode, select the Notice scheme → Edit Scheme → Run → Options → **Default Location**, or drag the GPX file onto a running Simulator via Debug → Location → (choose the GPX). This simulates real walking movement so the ~100–150m movement-gated discovery requests actually trigger.
- The app also ships a `MockLocationProvider` (see `ios/Notice/Services/Location/MockLocationProvider.swift`) usable from SwiftUI Previews/tests without touching Simulator location at all.

## 10. Connecting a physical iPhone

1. Enable **Developer Mode** on the iPhone if prompted: Settings → Privacy & Security → Developer Mode → toggle on → restart the phone (iOS asks you to confirm after restart). This only appears once Xcode has tried to install a build to the device.
2. Connect the iPhone via cable (or Wi-Fi after the first cable connection, if you enable it in Xcode → Window → Devices and Simulators).
3. **Trust** the computer on the iPhone's prompt, and trust the developer certificate on the phone: Settings → General → VPN & Device Management → your Apple ID → Trust.
4. In Xcode's toolbar device picker, select your iPhone (not a Simulator).
5. Press **Run**. First install may take a minute.

## 11. Free Apple Developer account limitations

If you're signing with a free (no paid Apple Developer Program membership) account:
- Apps installed this way **expire after 7 days** and must be reinstalled from Xcode (just hit Run again) — there's no way around this without enrolling in the $99/year Apple Developer Program.
- You're limited to a small number of registered devices/app-ids at a time under a free account's provisioning.
- No TestFlight or App Store distribution is possible on the free tier.

For a `wife's iPhone` walking test on a fixed week, this is fine — just replan around the 7-day reinstall if the test period runs longer.

## 12. Manual device test checklist (from the brief)

- [ ] Location permission wording reads correctly (check the rationale screen and the system prompt's description, sourced from `NSLocationWhenInUseUsageDescription` in `ios/Notice/Resources/Info.plist`).
- [ ] Test on mobile data, not only Wi-Fi.
- [ ] Walk through central Gdańsk; confirm at least 5 distinct sourced discoveries across the walk.
- [ ] "Show in Maps" opens Apple Maps at the right place.
- [ ] Poor/absent compass accuracy falls back to map-relative phrasing ("About 170 m toward the river"), never a misleading left/right claim.
- [ ] No secret exists in the installed app bundle: `Settings → General → iPhone Storage → Notice` won't show this directly, but you already confirmed via grep in this repo that no key is embedded; also check Xcode's build log doesn't print one.

## 13. Troubleshooting

- **Signing error "no signing certificate found"**: Xcode → Settings → Accounts → your Apple ID → Manage Certificates → + → Apple Development.
- **"Untrusted Developer" on the iPhone**: Settings → General → VPN & Device Management → trust your Apple ID.
- **Device not appearing in Xcode**: unlock the phone, re-trust the cable prompt, try a different cable/port, or Xcode → Window → Devices and Simulators to see pairing status.
- **"Notice can't connect right now" on a physical device, but Simulator works fine**: this is almost always `API_BASE_URL` pointing at `localhost`, which on a physical device means *the device itself*, not your Mac — this exact bug happened during this build (see `PROGRESS.md`). Options, in order of preference: (1) point at a real deployed HTTPS URL (§4) — works everywhere, including mobile data, no further config needed; (2) point at a temporary ngrok tunnel (`ngrok http 8787`, then use the `https://*.ngrok-free.app` URL it prints) — works everywhere too, but the URL changes every restart and both the backend process and the tunnel must stay running; (3) point at your Mac's LAN IP (`ipconfig getifaddr en0`), e.g. `API_BASE_URL = http:$()/$()/<your-mac-ip>:8787` — only reachable on the same Wi-Fi, and plain `http://` to a LAN IP needs an ATS exception added to `ios/Notice/Resources/Info.plist` (`NSAppTransportSecurity` → `NSExceptionDomains`) for local testing only; never ship that exception in a Release build pointed at a real HTTPS backend. Whichever you choose, remember xcconfig treats a literal `//` in the URL as a comment start — always write it as `https:$()/$()/host` (see §5), or the URL silently truncates and you're back to this same symptom.
- **A working ngrok tunnel stopped working**: the free tier's URL is not permanent — check `ps aux | grep -E "dist/server.js|ngrok http"` to confirm both processes are still running; if either died (e.g. the Mac slept or restarted), restart them (`cd backend && node dist/server.js &` then `ngrok http 8787 &`), grab the new URL from ngrok's output (or `curl -s http://127.0.0.1:4040/api/tunnels`), and update both xcconfig files with it, then rebuild. This is exactly why a permanent host (§4) is worth setting up before relying on this daily.
- **Location permission stuck at "denied"**: Settings → Privacy & Security → Location Services → Notice → While Using the App; or reset via Settings → General → Transfer or Reset iPhone → Reset → Reset Location & Privacy (last resort, affects all apps).
- **Decoding errors from `/v1/discover`**: confirm the backend version matches this repo (the schema is enforced both client- and server-side); check `backend`'s logs for the request.

## 14. Revoking/rotating the API key if exposed

1. platform.openai.com → Dashboard → API keys → find the key → **Revoke**.
2. Create a new restricted project key (repeat section 3 above).
3. Update `OPENAI_API_KEY` wherever the backend is deployed (and locally in `.env`), then restart the backend process/redeploy.
4. If you suspect the key was ever committed to git, also purge it from history (`git filter-repo` or BFG) and treat it as compromised even after revocation — rotate again after cleanup, and check `git log -p -- '*.env'` and `git log --all -S "sk-"` to confirm nothing was committed.
