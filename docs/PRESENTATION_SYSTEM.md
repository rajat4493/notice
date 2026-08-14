# Presentation system: editorial / cinematic / calm

**Status: LOCKED architecture/design decision.** This document records the user's verbatim product directive and the implementation that resulted from it. Do not reopen, rescope, or replace this system without explicit user approval — see the directive quoted below.

## The directive (verbatim, 2026-08-14)

> Implement Notice as one coherent brand with three automatically selected presentation styles:
> 1. editorial — default for history, architecture, hidden details, human stories and legends;
> 2. cinematic — only for live/night events or discoveries with excellent sourced media;
> 3. calm — fallback for unavailable media, sensitive subjects, accessibility and system screens.
>
> Do not add a user-facing theme selector. Users may choose only Automatic, Light or Dark appearance.
>
> Preserve the same screen anatomy, actions, typography roles, compass, feedback, sources and accessibility across every style. Presentation may change atmosphere, never interaction logic.
>
> Legends must be visibly labelled. Sensitive historical content must use restrained presentation. Never fabricate media, citations, live-event timing or visual details.
>
> **Performance constraint:** adaptive presentation must never introduce another network or model request. Choose editorial/cinematic/calm locally from data already present in the discovery response. Render text and controls immediately. Load optional media asynchronously with a bundled editorial placeholder. Cache successful media. On failure or delay, remain in Calm/Editorial mode without layout movement.

The user also shared five external reference mood-board images (not stored in this repo) which resolved several open design questions through a same-session Q&A — summarized below where they affected the implementation.

## What this implementation is, concretely

### Resolution rules

**Discovery cards** (`PresentationStyle.resolve(for:accessibility:)`, `ios/Notice/Models/PresentationStyle.swift`) — pure, synchronous, no `async` in the signature (a structural guarantee it cannot perform I/O):

1. Accessibility override (Reduce Motion, Reduce Transparency, or Dynamic Type ≥ accessibility1) → **calm**. Always wins.
2. `category == .dark` (sensitive subjects) → **calm**, restrained.
3. A real sourced image with width ≥ 800px is present → **cinematic**.
4. It's night locally (`NightHours.isNight`, 20:00–06:00 device-local time) → **cinematic**.
5. Otherwise → **editorial** (the default).

**Home / Welcome** (no `Discovery` to key off): a simpler two-way check — accessibility override → today's existing screen (unchanged); else night hours → the same screen with `.colorScheme(.dark)` forced; else → today's existing screen. There is no separate "calm Home" — today's Home/Welcome already reads as editorial (serif headline, warm palette), and there's nothing further to restrain there once the accessibility override is respected, so building a redundant third Home layout was deliberately skipped.

### Rendering

- **Calm**: pixel-for-pixel today's existing `DiscoveryCardView` treatment. Never attempts to load real media, even if present on the discovery — restraint means restraint.
- **Editorial**: identical to calm, except the image slot tries `NoticeAsyncImage` when `discovery.media` is present (falls back to the same branded placeholder otherwise).
- **Cinematic**: a soft accent glow on the primary action, and — the one mechanism doing most of the visual work — the environment's `\.colorScheme` forced to `.dark` on the card regardless of the user's system Light/Dark setting (via `.environment(\.colorScheme, .dark)`, **not** `.preferredColorScheme` — see the note on `ConditionalDarkColorScheme` below). Every existing semantic color token (`Color.canvas`, `.surface`, `.inkPrimary`, `.accent`, `.divider`, etc.) already has a designed, contrast-checked dark value in the asset catalog; forcing dark mode reuses it for free instead of inventing a fourth color palette. Same component order, same buttons, same compass, same feedback row, same source disclosure as editorial/calm. The image slot's height is fixed at 140pt for every style — a taller (220pt) cinematic slot was tried and reverted after it reproducibly broke `DiscoveryDetailSheet`'s sheet presentation under UI test automation in this exact Xcode/Simulator environment (isolated by binary search — see `DiscoveryCardView.imageHeight`'s doc comment for the full account).

**`.preferredColorScheme` vs. `.environment(\.colorScheme, ...)`:** the former also pushes an override onto the hosting window's `UITraitCollection`, not just SwiftUI's color environment. That side effect reproducibly broke `.sheet` presentation on `DiscoveryCardView` under UI test automation. `ConditionalDarkColorScheme` (`ios/Notice/DesignSystem/ConditionalDarkColorScheme.swift`) sets only the environment value, which resolves `Color.xxx` identically with no window-level side effect. `HomeView`/`WelcomeView` use the same helper for their night-cinematic variant.

Media itself (`Discovery.media`) is a real Wikipedia-sourced thumbnail (see below) — never AI-generated, never a stock/licensed asset. `NoticeAsyncImage` (`ios/Notice/Services/Media/NoticeAsyncImage.swift`) renders its placeholder at a **fixed reserved height** immediately, loads the real image asynchronously via `URLSession`, caches successes in an in-memory `NSCache` for the process's lifetime, and **permanently** falls back to the placeholder on any failure — no retry loop, no layout jump either way.

### Backend: media, with zero additional requests

`WikipediaCandidateSource` (`backend/src/candidates.ts`) already makes one MediaWiki API call per discovery search to fetch article extracts. Adding `pageimages` to that same request's `prop` parameter (`prop=extracts|info|pageimages&piprop=thumbnail&pithumbsize=1200`) returns a thumbnail URL + dimensions in the **same response** — no second round trip. The resulting `Discovery.media` field is attached server-side from the chosen candidate, exactly like `source`/`place` — the model never sees or writes it, matching the existing invariant that factual/structural fields are never model-generated.

## What was explicitly deferred, and why (not fabricated)

- **Live/timed events** ("Happening Now," countdown timers, "Best for the next N minutes," a "Remind me later" feedback action) — these appeared in the user's reference mood boards but require a real event data source that doesn't exist anywhere in this app or backend. Building the UI for it would mean displaying fabricated timing, which the directive itself explicitly forbids ("never fabricate... live-event timing"). Cinematic's "night" trigger is implemented via the free, local device-clock check (`NightHours`); the "live event" half of that trigger is not implemented and should not be inferred as done from this document's existence — it needs its own real data-sourcing plan first.
- **Bespoke hand-illustrated per-landmark artwork**, as shown in the mood boards, isn't achievable without either an impossible bespoke-illustration library covering an open-ended set of world landmarks, or AI image generation per discovery — the latter would violate both the no-extra-model-request performance constraint and "never fabricate visual details" (a generated engraving of a specific historical clock could invent details that aren't real). Real sourced Wikipedia photography was used instead, confirmed with the user as an acceptable substitute.
- **Real bundled photography for Home/Welcome's night variant** — the mood boards showed full photographic Gdańsk imagery there. This environment has no image licensing/sourcing tooling, so the night variant reuses the existing abstract illustrations (`GdanskHorizonView`, `CompassStarMark`) under a forced dark palette instead — confirmed with the user as an acceptable substitute.

## Explicitly out of scope

- Any user-facing style/theme picker — forbidden by the directive.
- Any change to Settings, error/empty states, or other non-discovery/non-Home screens — already the calm/restrained baseline the directive describes as a fallback role, not something needing new logic.

## Performance constraints — how each is satisfied

| Constraint | How it's satisfied |
|---|---|
| No additional network/model request | `PresentationStyle.resolve` takes no `async` parameter — structurally cannot perform I/O. Media comes from the existing Wikipedia extract call via an added parameter, not a new call. |
| Style resolution under 10ms | Resolution is a handful of field comparisons and one `Calendar` hour lookup — no loops, no I/O, no allocation of note. |
| No blocking on image download | Text and controls render immediately in all three styles; `NoticeAsyncImage` loads in a `.task`, never gating the rest of the view. |
| No content jumping when media loads | The image slot's height is fixed at 140pt and reserved before any load attempt, identically across all three styles — placeholder and real image occupy the exact same frame. |
