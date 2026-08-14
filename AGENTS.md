# Agent instructions for this repository

Authoritative spec: `../HeadsUp_BUILD_BRIEF.md` (one level up from this file, at the repo checkout root the brief was handed from). Treat it as the source of truth for product scope, visual system, API contract, and Definition of Done.

Also locked: `docs/PRESENTATION_SYSTEM.md` — the editorial/cinematic/calm adaptive presentation system. Do not reopen or rescope without explicit user approval.

## Non-negotiables

- Never place, print, log, or request the `OPENAI_API_KEY` (or any secret) inside `ios/`. It belongs only in `backend/`'s environment (see `backend/.env.example`).
- One discovery shown at a time in the core experience — never a list/feed/map of pins.
- Every factual discovery keeps a real, server-attached source URL. The model never writes coordinates, distances, bearings, ids, or URLs — those are computed/attached server-side in `backend/src/discoverService.ts` after validating the model's selection against the exact candidate set it was offered.
- Keep `PROGRESS.md` current after any milestone-level change; keep `LAUNCH_GUIDE.md` in sync with actual commands.

## Where things live

- `backend/` — TypeScript (Hono + Zod), Node ≥20, tested with Vitest. `npm run typecheck && npm test` must pass before considering a change done.
- `ios/` — SwiftUI, iOS 17+, generated via XcodeGen from `ios/project.yml`. Requires full Xcode (not just Command Line Tools) to build/test/run.
