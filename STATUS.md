# Madeira Studio — Status

_Last updated: 2026-12-14. **✅ CHECKPOINT 1 PASSED:** Actions run
`49168894657` succeeded at `2a2b2be`; artifact `Madeira-ipa` (205 MB, contains
`Madeira.ipa`) is on the fork. T1/T2/T3 are now compile-verified. Next:
owner's iPhone first-test (PLAN → "iPhone first-test steps") and/or T4–T6.
Branch: `madeira-studio`. Upstream clone: https://github.com/willfaust/Madeira
(shallow, main @ `fbad430`). **Not pushed** — no GitHub credentials/`gh` here;
owner forks + pushes (see `docs/FORKING.md`, PLAN T12)._

> Re-plan v2 is in `PLAN.md`. **Owner decision (2026-12-13): Steam/Epic/GOG/
> itch/EA/Dock code does NOT need to be removed — hiding it via T3 is fine.**
> T7/T8/T9 are **CANCELLED** (risk notes retained in `PLAN.md`). Remaining
> total: **≈11–17 h active work, 2–3 days wall-clock** with Actions cycles.
> Per-task difficulty and times are in `PLAN.md`.
>
> **🛑 CHECKPOINT 1 (added by owner):** after T2+T3, STOP and hand the repo to
> the owner to fork + push for a first Actions build (proves T1/T2 compile
> early). No deletion gate anymore (T7–T9 cancelled). T4–T6 and T10–T12
> continue locally while the first build runs.
>
> **🎵 First-test milestone:** once the IPA is green → run Reaper (or another
> light DAW) with one free **instrument** VST (Surge XT / Vital), confirm
> **MIDI input works** and **audio plays**. Exact iPhone steps are in
> `PLAN.md` → "iPhone first-test steps". **Build-failure guide for
> T1/CoreMIDI** is in `PLAN.md` → "Build-failure guide".
>
> **Scope notes (v1):** MIDI is **USB-MIDI only** (no in-app Bluetooth
> pairing) — needs a USB-C iPhone or a Lightning-to-USB adapter. **Actions
> must be enabled on the new fork** (Actions tab → enable workflows), and the
> heavy jobs sit exactly at GitHub's **360-min** limit. Upstream already has
> `workflow_dispatch`; T11 adds `madeira-studio` to the push branches.
> Log sharing exists upstream: **Settings → Advanced → Diagnostics → "Get
> Help from Claude"**, or `Documents/madeira-log.txt` in Files. IPA filename
> is **`Madeira.ipa`** (internal product name unchanged). Details in
> `PLAN.md` → "Fork & CI operational notes".

## Done

- [x] Owner decisions collected (DAW-first, name *Madeira Studio*, push-ready
      local clone, USB drives + MIDI).
- [x] Upstream cloned (shallow, no submodules locally — Actions checks out
      `willfaust/FEX|wine|dxmt|madeira-dock` itself).
- [x] **T1 — Native CoreMIDI backend** written into
      `build/ntdll-unix/audio_null_ios.c` (+1227/−88 lines): enumeration
      (+ built-in AUGraph synth destination), input notify ring, SysEx
      queueing, output, WoW64 conversions, both unix tables wired. Adapted
      from Wine's `dlls/winecoreaudio.drv/coremidi.c` (Madeira Wine fork,
      LGPL) into this file's mirrored-struct style. Local sanity checks pass
      (one definition per entry point, both tables reference new functions,
      braces 448/448). **Not compile-verified** — no macOS/iOS SDK here;
      first real compile is the Actions `xcode-27` run (T14).
- [x] Re-plan v2 written (`PLAN.md`) with per-task difficulty/time.

## Not started (next, in order — see PLAN.md)

- [x] **T2** (diff 4) pbxproj: `CoreMIDI.framework` (A1000309/A2000309) +
      `StudioMode.swift` (C1000A01/C2000A01) registered. Re-parsed: 472 defs,
      no duplicate IDs, all 225 buildfiles resolve, each new entry exactly
      once per list.
- [x] **T3** (diff 3) `StudioMode.swift` (store/Dock/Big-Picture keys default
      off, explicit cfg/env wins), both flag funnels patched
      (`MadeiraConfig.flag`, `SteamSignIn.flag`), `MadeiraApp` calls
      `StudioMode.prepare()`. Flag-logic audit: 45 keys off, 56 on, no
      non-store key caught (e.g. `MADEIRA_DOTNET_FUSION` stays on).
      **Entry-point audit pending (~30 min, part of T13):** confirm every UI
      entry keys off those flags — Settings pages (`.steam/.gog/.itch/.epic/
      .ea` `shown`), long-page settings sections, ContentView dev menu +
      sheets (`.steamSignIn/.gogSignIn/.epicSignIn/.eaSignIn/.dock`),
      Onboarding (`steps(signIn:dock:)`, section `shown`), library store
      tabs (`LibraryStoreTab.available`) and Dock start guards.
- [x] **🛑 CHECKPOINT 1 — PASSED:** owner forked + pushed; after 2 fixes
      (mesa DNS re-run; iOS `MIDISynth`/`Scope_Global` constants) run
      `49168894657` is green, artifact `Madeira-ipa` (205 MB).
- [ ] **NEW PRIORITIES (owner, 2026-12-14) — plan written, awaiting approval
      before any coding:**
  - **T15 (top priority, diff 6): mouse clicks don't work in Wine windows**
    (upstream bug, not our regression — also fails on official IPA). Read-only
    investigation done: touch gestures already implemented (tap=left,
    2-finger=right); `ignoreTouchesWithMouse` filter is the deliberate
    "taps off mouse" behaviour (`madeira-input.json` can disable it);
    upstream issue **#584** shows clicks *reaching* Wine but having no effect.
    Plan: add click logging first (diff 2) → try filter-off (diff 1) →
    trace-and-fix delivery (diff 6, ~4–8 h). Physical-mouse needs
    AssistiveTouch on iPhone.
  - **T16 (diff 3–4 / 7): nicer Windows desktop** — wallpaper (3),
    theme/colors (3–4), touch-friendly DPI scaling (4), optional launcher
    shell (7). Start A+B+C.
  - **T17 (diff 4): boot straight into the desktop** in Studio Mode;
    Settings via corner button + 3-finger swipe down; if JIT isn't enabled,
    show the library with JIT setup first (no auto-boot).
  - **Order:** T15 → T17/T16 → T4–T6 → T10–T12 → T13/T14 → **T18 Apple
    Pencil Pro (iPad, later)**. **No code until the owner approves.**
  - **T18 Apple Pencil Pro (owner, 2026-12-14):** Step 1 pencil-as-mouse
    (diff 4, reuses T15 fix; upstream PR #581 = hover + squeeze right-click,
    no pressure). Step 2 pressure/tilt (diff 8): **Wine 11.4 on iOS cannot
    deliver pen pressure today** — `wintab32` is built but the only tablet
    backend is X11 (`winex11.drv/wintab.c`); the iOS window driver
    (`driver_ios.c`) has no pen path, so a new Wintab/`WM_POINTER*` pen
    backend is needed (map `UITouch.force`/`altitudeAngle`/`azimuthAngle`
    into pressure/tilt packets); Krita reads Wintab (legacy) or Windows
    Pointer pen messages (Qt) — without this backend it only sees a mouse.
    Step 3 optional squeeze/double-tap shortcuts (diff 3). Every step
    verifiable only on a real iPad build (pressure/tilt/palm-rejection can't
    be validated on CI or by headers).
- [ ] **T4** (diff 5, ~2–3 h) Programs/Installers settings page.
- [ ] **T5** (diff 4, ~1–1.5 h) MIDI devices page.
- [ ] **T6** (diff 5, ~2–3 h) VST + USB sample-library page (Omnisphere STEAM).
- [ ] **T10** (diff 2, ~1 h) Rebrand `Info.plist`, README, settings groups.
- [ ] **T11** (diff 3, ~1 h) Actions rename + tag→Release job.
- [ ] **T12** (diff 2, ~1–1.5 h) `STUDIO.md`, `FORKING.md`, delete store docs.
- [ ] ~~**T7** (diff 5) Delete store sources~~ ❌ **CANCELLED** (owner: hiding
      is fine). Retained note in PLAN.md.
- [ ] ~~**T8** (diff 9) Neutralize ~260 store call sites~~ ❌ **CANCELLED**.
      Retained risk note: highest difficulty, unverifiable type inference —
      the reason deletion was dropped.
- [ ] ~~**T9** (diff 8) Remove Dock runtime/component/submodule~~ ❌
      **CANCELLED**. Retained risk note: `dock` component load-bearing in
      packaging contracts; `MadeiraDock.drive/prefix` used by non-store code.
- [ ] **T10** (diff 2, ~1 h) Rebrand — README must not claim store code is
      gone; keep GPL + Converter Exception + Credits.
- [ ] **T13** (diff 4, ~1–2 h) Verification pass (pbxproj re-parse, host
      checks, **T3 entry-point audit**, grep audit) + commit. No dock/store
      contract surgery needed.
- [ ] **T14** (diff 6, ~2–4 h over CI) GitHub build green from logs
      (T1/T2/T4/T5/T6 fallout only).

## Verification log

| Check | Result |
|---|---|
| MIDI C: single definitions, table refs | Pass (scripted count) |
| MIDI C: brace balance `{}` | 448/448 |
| Host checks `tests/host/check-*.py` | Full pass deferred to T13. Smoke on this PC (both environment-blocked, contracts untouched): `check-clean-bootstrap.py` fails via WSL bash + Windows temp paths; `check-runtime-components.py` ran 14 tests/387 s → FAILED (1 failure + 1 error) with `/bin/bash: C:UsersUtenteAppDataLocalTemp...: No such file or directory` — WSL path mangling, not the code. Rerun in Actions. |
| pbxproj integrity (T2) | Pass (472 defs, 0 dup IDs, 225 buildfiles resolve) |
| Studio flag logic (T3) | Pass (45 store keys off, non-store keys on) |
| Swift compile | Impossible here (no Xcode/iOS SDK) — Actions is the gate |
| IPA build | **Pass** — run `49168894657` success @ `2a2b2be`, artifact `Madeira-ipa` 205 MB |

## Known risks

1. ~~**T8 was the crux**~~ — **CANCELLED** by owner decision. Retained
   context: ~260 call sites into 15 store types in the monoliths would have
   needed blind type-inference surgery (difficulty 9). Hiding via T3 avoids
   it entirely; T3's entry-point audit (T13) is the remaining coverage work.
2. ~~**T9 (Dock removal)**~~ — **CANCELLED**. Retained context: the `dock`
   runtime component is load-bearing in `runtime-components.json`/packaging
   verification/host tests, and `MadeiraDock.drive/prefix` are prefix
   accessors used by non-store code. Leaving the component built is safe:
   with Studio flags off, Dock is unreachable.
3. **Audio is render-only upstream** (no WASAPI capture, no ASIO): DAWs play
   and sequence MIDI in v1; recording audio inputs is future work.
4. **Shallow clone**: owner may prefer `git fetch --unshallow origin` before
   pushing to keep full history (time/bandwidth cost). In `FORKING.md`.
5. **No compile feedback locally**: every Apple-API assumption (CoreMIDI,
   AUGraph RemoteIO output, SwiftUI signatures) is only confirmed by Actions.

## Files changed so far

- `build/ntdll-unix/audio_null_ios.c` — CoreMIDI backend (T1).
- `app/Madeira/StudioMode.swift` — NEW: Studio flag defaults + `prepare()` (T3).
- `app/Madeira/MadeiraConfig.swift`, `app/Madeira/SwiftSteam/SteamSignIn.swift`
  — flag funnels consult `StudioMode.flagFallback` (T3).
- `app/Madeira/MadeiraApp.swift` — `StudioMode.prepare()` on appear (T3).
- `app/Madeira.xcodeproj/project.pbxproj` — `CoreMIDI.framework` +
  `StudioMode.swift` (T2).
- `PLAN.md`, `STATUS.md` — planning/status.
- Nothing else (T4–T6, T10–T14 pending; T7–T9 cancelled).
