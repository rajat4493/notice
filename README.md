# Notice

**Look up. Something here is worth noticing.**

Notice reconnects people with the physical world by revealing one fascinating, relevant thing near them at the right moment — during a walk, not through a map full of pins or a chat interface. First city: Gdańsk, Poland.

This repository is a monorepo:

```text
notice/
  ios/            Native SwiftUI iPhone app (iOS 17+)
  backend/        TypeScript API — candidate retrieval, deterministic scoring,
                   OpenAI-backed ranking/rewriting, caching, rate limiting
  PROGRESS.md      Running build log and current status
  LAUNCH_GUIDE.md  Exact steps to run this on your own iPhone
```

## Quick start (backend)

```bash
cd backend
npm install
npm run typecheck
npm test
npm run dev   # http://localhost:8787, runs in mock mode without any secret
```

See [LAUNCH_GUIDE.md](LAUNCH_GUIDE.md) for the full path: local backend → OpenAI key → iOS simulator → physical iPhone.

## Quick start (iOS)

```bash
cd ios
xcodegen generate
open Notice.xcodeproj
```

Requires Xcode (not just Command Line Tools) — see LAUNCH_GUIDE.md for details and known environment caveats for this build.

## Design principles

One discovery at a time. No feed, no map of pins, no chatbot. A weak fact is worse than silence — if nothing nearby is genuinely worth an interruption, Notice says so plainly and stays quiet. See `PROGRESS.md` for current implementation status and any open items.

## Privacy and security

- The OpenAI API key lives only in the backend's environment (`OPENAI_API_KEY`). It is never present in the iOS app, its configuration, or its bundle.
- The backend only ever receives coarse, rounded coordinates and never persists exact coordinates or a movement history.
- See the in-app Settings screen and `backend/src/logger.ts` for exactly what is (and isn't) logged.
