# Madeira Studio — Re-plan (v2)

**Fork of [willfaust/Madeira](https://github.com/willfaust/Madeira)** — Windows
x86/x86-64 programs on jailed iOS via FEX-Emu + Wine + DXMT — retargeted from
games to **programs**, DAW/music first. App name: **Madeira Studio**.
Prepared locally → owner creates the GitHub fork → pushes → GitHub Actions
(macOS `xcode-27` runners) builds the IPA. Owner forks/pushes; there are no
GitHub credentials or `gh` on this PC.

---

## Owner decisions (locked, 2026-12-13)

1. **Programs:** DAWs + plug-ins first (FL Studio / Ableton / Cubase / Reaper
   class); generic `.exe`/`.msi` installers as the entry path.
2. **Name:** Madeira Studio (display name; internal target/product names stay
   `Madeira` so upstream build scripts and `dist/Madeira.ipa` keep working).
3. **GitHub:** local clone made push-ready; owner forks on github.com and
   pushes `main`.
4. **USB:** USB drives (sample libraries, e.g. an Omnisphere `STEAM` folder)
   + USB/Bluetooth MIDI. No raw USB device passthrough (impossible on jailed
   iOS); drives come through the Files picker, as upstream already does.

## Strategic re-plan — what changes vs. the first draft

**Owner decision (2026-12-13): the store/Dock code does NOT need to be
removed — hiding it is fine.** ✅ So the v1 approach is the build-safe one:

- **T3 is the hiding mechanism.** Every storefront (Steam/Epic/GOG/itch/EA/
  Dock/Big Picture) already sits behind a `madeira.cfg` kill-switch
  (`MADEIRA_STEAM_LIBRARY=0`, `MADEIRA_EPIC=0`, …). Studio Mode defaults those
  45 keys **off** (explicit user setting still wins), and every UI entry
  point keys off the same flags, so the stores are not visible in Studio
  Mode. The ~70 store Swift files and 5 store modules stay in the tree,
  unreachable by default.
- **T7/T8/T9 (source deletion + Dock runtime removal) are CANCELLED** — see
  the table for the retained risk notes that motivated the cancellation.

**Why hiding is acceptable here (and deletion was risky):** the kept
monoliths (`Library.swift` 404 KB, `ContentView.swift` 276 KB) have ~260 call
sites into 15 store types, and the Dock runtime component is load-bearing in
`tools/build/runtime-components.json`, the packaging verification, and the
host tests. Deleting all that with no local Swift compiler (difficulty 8–9,
below) risked days of red CI for zero user-visible benefit over hiding.
T3's job is therefore **complete coverage**: audit every UI entry point
(settings pages, dev menu, Onboarding, library tabs/sheets, Dock start
paths) and confirm each is behind a default-off switch.

## What upstream already gives us (do not rebuild)

- Persistent Wine prefix, `.exe/.bat/.cmd` library entries, PE inspection
  (`LibraryModel.inspect`), Wine Mono/Gecko/VC++ runtime installs.
- `ExternalDrives`: USB folders persist as security-scoped bookmarks and are
  mounted into the prefix (`drive_c/External/<name>` + a `dosdevices/<letter>:`
  drive) every launch — exactly what a USB sample library needs.
- Wine ships a complete CoreMIDI unixlib; Madeira's iOS audio driver replaced
  it with a stub returning `DRV_FAILURE` (DAWs saw zero MIDI devices). Porting
  that backend in is the core music feature — **already written**, see STATUS.

---

## Tasks, difficulty (1–10) and time

Time = focused agent/dev time, **excluding GitHub Actions wall-clock**.
Difficulty drivers: `D` = depends on Apple-only compile I can't run locally,
`M` = monolith surgery, `N` = new code, `B` = build/CI wiring.

| # | Task | Diff | Why | Est. time |
|---|------|:---:|-----|----------:|
| T1 | Native CoreMIDI backend (`audio_null_ios.c`, 64-bit + WoW64) | **8** | N,D — WinMM↔CoreMIDI, notify ring, 32-bit repack | **Done** (see STATUS) |
| T2 | `CoreMIDI.framework` + new Swift files in `project.pbxproj` | **4** | B — hand-edit pbxproj, re-parse to verify | 30–45 min |
| T3 | **Store/Dock hiding:** Studio Mode flag defaults (45 keys off; cfg still wins) + full entry-point audit (~30 min) | **3** | — two flag funnels + `MadeiraApp` hook, then verify every UI entry point keys off those flags | 30–45 min **done** + ~30 min audit |
| T4 | Programs/Installers page (import `.exe/.msi`, `.msi` batch wrapper, scan Program Files, add library entry) | **5** | N — `LibraryModel.inspect`/`save` reuse, `UTType`/`UIDocumentPicker` | 2–3 h |
| T5 | MIDI devices page (CoreMIDI enumerate, refresh, test note) — **v1 is USB-MIDI only**, no in-app Bluetooth pairing | **4** | N,D — `MIDIDriverListCreate`/`MIDIDestinationCreate` API correctness | 1–1.5 h |
| T6 | VST + USB library page (VST2/VST3 folders, `.dll`/`.vst3` inventory, symlink `STEAM` → `C:\ProgramData\Spectrasonics\STEAM`) | **5** | N — path safety (`ExternalStoragePath`), bookmark remount ordering | 2–3 h |
| T7 | ~~Delete store sources~~ | **5** ❌ **CANCELLED** (owner: hiding is fine). Retained note: 70 files + 5 modules + bridging-header C helpers in the tree. | — |
| T8 | ~~Neutralize store call sites~~ | **9** ❌ **CANCELLED**. Retained risk note: ~260 sites into 15 types in the monoliths, type inference unverifiable locally — the difficulty that justified cancelling. | — |
| T9 | ~~Remove Dock runtime/component/submodule~~ | **8** ❌ **CANCELLED**. Retained risk note: `dock` is load-bearing in `runtime-components.json` + packaging verification + host tests; `MadeiraDock.drive/prefix` are used by non-store code. | — |
| T10 | Rebrand (`Info.plist`, README, settings groups, credits) — README must **not** claim the store code is gone; keep GPL + Converter Exception + Credits | **2** | — plist + docs | 1 h |
| T11 | Actions: rename, **add `madeira-studio` to push branches**, drop Steam check, tag→Release IPA | **3** | B — YAML, no macOS-only logic | 1 h |
| T12 | Docs (`STUDIO.md`, `FORKING.md`, delete store docs) | **2** | — write, cross-link | 1–1.5 h |
| T13 | Verification: pbxproj re-parse, host python checks (incl. the T3 entry-point audit), grep audit, commit. **No dock/store contract surgery needed** (T7–T9 cancelled) | **4** | B — dock/Steam host tests stay as-is and should pass untouched | 1–2 h |
| T14 | GitHub build green + fixes from logs (T1/T2/T4/T5/T6 fallout only) | **6** | D — remote-only compile feedback; far fewer unknown surfaces now that deletions are cancelled | **2–4 h spread over CI cycles** |
| T15 | UI easter egg (owner request): put the string **"why is adult Link so hot"** somewhere random in the UI (e.g. a footer/debug label in a Settings page) | **1** | — one label, arbitrary spot | ~5 min |

**Active effort total (remaining):** ≈ **11–17 hours** of focused work
(T7/T8/T9 cancelled: −7–13 h vs. the previous draft).
**Wall-clock with Actions:** realistically **2–3 days**, because each cold
`xcode-27` build (LLVM twice + FEX + Wine + DXMT + app) is **several hours**,
and T14 likely needs **1–3 build-fix iterations**. Subsequent builds reuse
component caches and are much faster.

## Order (dependency-driven) — with an early build checkpoint

**🛑 CHECKPOINT 1 — first GitHub build, before any deletions.** ← **WE ARE HERE**
After **T2** (CoreMIDI.framework + new-file registration in `project.pbxproj`)
and **T3** (Studio Mode flag defaults), **stop and hand the repo to the
owner**: fork it on GitHub, push branch `madeira-studio`, and let Actions do a
first build. This proves the MIDI backend (T1) and the flag changes compile
early, while the build is cheap to iterate on. (At this checkpoint no new
Swift pages exist yet, so T2 is mainly the CoreMIDI framework link + pbxproj
integrity; the T4–T6 pages register as they land.) Owner decision
2026-12-13: store/Dock deletion (former T7–T9) is **cancelled** — hiding via
T3 is sufficient — so there is no deletion gate at this checkpoint anymore;
the first green build just de-risks T1/T2 before T4–T6 land.
- **Status:** T1 ✅, T2 ✅, T3 ✅ — **Checkpoint 1 PASSED 2026-12-13:**
  Actions run `49168894657` green at `2a2b2be`, artifact `Madeira-ipa`
  (205 MB). T1 needed two iOS-SDK constant fixes (`kAudioUnitSubType_MIDISynth`,
  `kAudioUnitScope_Global`); the build script now surfaces `.err` diagnostics
  in CI logs. Next: owner's iPhone first-test, and T4–T6.
- While that first build runs, **T4 → T5 → T6** continue locally (the three
  new pages; independent of each other).
- **T10 → T11 → T12** (rebrand + CI + docs) also proceed in parallel — cheap,
  no deletions.
- Owner monitors the run; if it fails, fix from the log (see "Build-failure
  guide") before any deletion work.

**After CHECKPOINT 1 is green:**

4. ~~T7–T9 deletions~~ ❌ **CANCELLED** (owner decision: hiding via T3 is
   enough). The difficulty/risk notes are retained in the task table.
5. **T13** verify everything (incl. the T3 entry-point audit), commit on
   `madeira-studio`.
6. **T14** iterate from Actions logs until the IPA is green again.

## 🎵 First-test milestone (once the IPA is green)

Goal: **Reaper (or another light DAW) with one simple free VST, MIDI input
working, and audio playing.** Steps for the owner on the iPhone are written
out in the **"iPhone first-test steps"** section below; the artifact is a
working DAW session, not just an app that opens.

## Tasks that CANNOT be verified without a real build

These are only confirmed by the Actions `xcode-27` run — there is no Xcode /
iOS SDK on this Windows PC:

| Task | What only a build/device proves |
|---|---|
| **T1** CoreMIDI backend | That the mirrored WinMM structs/constants match Wine's ABI, CoreMIDI/AUGraph calls compile for iOS, and the unix tables link. |
| **T2** pbxproj wiring | That new files land in the right target and `CoreMIDI.framework` resolves at link time. |
| **T4** Installers page | `UIDocumentPicker`/`UTType` signatures, `.msi` batch actually launches `msiexec`. |
| **T5** MIDI page | `MIDIDriverListCreate`/`MIDIDestinationCreate` API correctness on-device. |
| **T6** VST/USB page | Symlink into `C:\ProgramData\Spectrasonics` works through the prefix, bookmark remount ordering. |
| ~~**T7/T8/T9** Deletions~~ ❌ CANCELLED | Superseded by T3 hiding; if deletion is ever revived, type-inference errors only surface at compile. |
| **T14** IPA green | End-to-end: the app launches, Wine boots, a DAW runs, MIDI+audio work. |

Local checks (pbxproj re-parse, host python tests, grep audits) catch
structural problems but **not** Apple-API or type-inference errors.

## Build-failure guide — what to look for in the logs

If **T1 (CoreMIDI)** fails to compile, in the GitHub Actions log (the `app`
job → `Build IPA` step, and `xcodebuild` output) look for, in `audio_null_ios.c`:

- **`use of undeclared identifier` / `unknown type name`** for `MIDIClientRef`,
  `MIDIPortRef`, `AUGraph`, `AUNode`, `MusicDeviceMIDIEvent` → the
  `CoreMIDI`/`AudioUnit` headers aren't being picked up, or
  `CoreMIDI.framework` isn't linked (T2). Check the `#include
  <CoreMIDI/CoreMIDI.h>` block and the pbxproj Frameworks phase.
- **`implicit declaration of function`** → C99 mode issue; the file may need
  `-std=c11` or a prototype ordering fix.
- **`conflicting types` / `redefinition`** for `ios_midi_*` or struct names →
  a name collides with an existing symbol in the file; rename the local one.
- **`member access into incomplete type`** / **`field ... not found`** → my
  mirrored `struct ios_midihdr`/`ios_midiopendesc`/`ios_notify_context`
  layout disagrees with Wine's; compare against `mmsystem.h`/`mmddk.h`/
  `mmdevapi/unixlib.h` in the Wine fork.
- **`too many/few arguments` or pointer-width warnings on the WoW64 table** →
  the 32-bit param repack (`ios_wow64_midi_*`) doesn't match
  `notify_context32`/`MIDIHDR32`; check `PTR32` casts and `ios_wow_host_ptr`.
- **Linker: `Undefined symbols for architecture arm64: _MIDIClientCreate…`** →
  `CoreMIDI.framework` not linked into the app target (T2 again).
- **Runtime (not compile)**: if it builds but a DAW shows no MIDI devices,
  check stderr for `[midi] CoreMIDI: N input(s), M output(s)` — if the client
  failed it prints `[midi] MIDIClientCreate … (no MIDI backend)` and we fall
  back to upstream's zero-device behavior.

## 📱 iPhone first-test steps (run once the IPA is green)

Prereqs: iPhone on iOS 26+, JIT enabled (StikDebug or built-in StikJIT — see
upstream `docs/JIT.md`), the IPA sideloaded with your Apple ID (SideStore /
AltStore / Sideloadly). Keep the phone plugged in; a DAW + FEX translation is
heavy.

1. **Install & boot.** Sideload the Actions-built **`Madeira.ipa`** (the
   workflow artifact; internal product name stays `Madeira`), open it, enable
   JIT. In Settings confirm **JIT** and **Memory+** are green. (Enable Actions
   on the fork first — see "Fork & CI operational notes".)
2. **Get Reaper.** On a PC, download the free **REAPER** Windows x64 installer
   (`reaper*-win64-install.exe`) from reaper.fm — it's small (~15 MB) and
   free to evaluate. (Alternative light DAWs: a free trial of FL Studio, or
   **LMMS**/**Waveform Free**.)
3. **Copy the installer in.** Via the Files app (or a USB drive), put the
   Reaper `.exe` into the app's `Installers` folder (T4 adds an in-app import
   button; until then, drop it in `Madeira/wine/drive_c/Installers`).
4. **Run the installer.** In **Programs and installers**, tap the Reaper
   `.exe` → it runs under Wine. Walk through Reaper's setup (portable install
   into `C:\REAPER` is fine and keeps paths simple).
5. **Add the DAW to the library.** Use **Add an installed program** (T4) to
   scan `Program Files` / `C:\REAPER` and add `reaper.exe`.
6. **Add one free VST.** Download a simple free **instrument** VST3 — **Surge
   XT** or **Vital** (free tier). Copy its `.vst3` into
   `C:\Program Files\Common Files\VST3` (T6 creates and lists this folder).
7. **Connect MIDI (USB, v1).** Plug a USB-MIDI keyboard **before** launching
   Reaper. This needs a **USB-C iPhone**, or a Lightning iPhone with a
   **Lightning-to-USB adapter** (e.g. Apple's Camera Adapter, ideally the
   powered one — keyboards can exceed the phone's power budget). v1 is
   **USB-MIDI only**; there is no in-app Bluetooth pairing. Confirm the
   keyboard appears in the app's **MIDI devices** page (T5); tap **Test note**
   to hear the built-in synth.
8. **Launch Reaper.** In Reaper: Options → Preferences → Audio → Device,
   pick the **WASAPI** device (the RemoteIO-backed output). Then Preferences →
   MIDI → enable your keyboard as input.
9. **Confirm the three things:**
   - **MIDI in** — arm a track with the VST, play the keyboard; you should
     see MIDI activity and hear notes.
   - **VST works** — the instrument loads and makes sound (no missing-plug-in
     error).
   - **Audio out** — audio plays through the speaker/headphones.
10. **Capture the log if it fails.** The share feature **does exist upstream**
    (verified `app/Madeira/ClaudeHelp.swift`): **Settings → Advanced →
    Diagnostics → "Get Help from Claude"** opens the system share sheet with
    the guide, a summary, the logs and `madeira.cfg`. The raw files also live
    in the app's **Documents** folder (Files app → On My iPhone → Madeira):
    **`madeira-log.txt`** and `Give-to-Claude-with-log-and-cfg.txt`. Share
    those, especially any `[midi]` lines; that's what T14 debugging uses.

> Note: this validates MIDI **in** + WASAPI **out**. **Recording** audio from
> a mic/interface is **not** in v1 (the iOS audio driver is render-only), and
> there is **no ASIO** — use WASAPI in the DAW.

## Verification (after every phase)

- Re-parse `project.pbxproj`: each new file referenced exactly once; Sources +
  Frameworks phases consistent; no dangling fileRef after deletions.
- Run host python checks that run on Windows (`tests/host/check-*.py`); update
  the ones that encode removed contracts (dock, Steam transport, control presets).
- Grep audit: zero references to deleted types; no store UI reachable by default.
- IPA build: GitHub Actions `xcode-27` is the only real compile gate (no Xcode here).

## Explicitly out of scope for v1 (documented with reasons)

- **ASIO driver** (WineASIO needs JACK): DAWs use the WASAPI path that already
  renders through RemoteIO. Documented in `STUDIO.md`.
- **Audio input / recording**: the iOS driver is render-only upstream
  ("Only render endpoints; refuse capture"). MIDI in + WASAPI out is the v1 path.
- **Raw USB peripherals / kernel drivers** (iLok dongles, ASIO4ALL): impossible
  on jailed iOS. USB = Files-visible drives + MIDI.
- **32-bit VST bridging**: a 64-bit DAW needing 32-bit plug-ins relies on the
  DAW's own in-process bridge under WoW64; not added here.
- **Bluetooth MIDI pairing in-app**: v1 is **USB-MIDI only**. CoreMIDI still
  picks up Bluetooth devices paired by iOS/another app, but Madeira Studio
  does not pair them itself. A later item could add pairing; not v1.
- **Steam Cloud / saves / achievements / workshop / Big Picture**: hidden by
  default via T3 (owner decision: source removal cancelled — the code stays
  in the tree, unreachable unless the user explicitly sets the flags in
  `madeira.cfg`).

## Fork & CI operational notes

- **Actions must be enabled on a new fork.** GitHub forks have workflows
  disabled by default; after pushing, the owner opens the fork's **Actions**
  tab and clicks **"I understand my workflows, go ahead and enable them"**.
  Without this the first build never runs.
- **Branch/trigger consistency (verified upstream).** Upstream
  `.github/workflows/build.yml` triggers on `push` to `[main,
  'codex/pr-build-*']`, on `pull_request`, and already has
  **`workflow_dispatch:`** (manual run) — no need to add dispatch. T11 adds
  **`madeira-studio`** to the push branches (and/or the owner merges
  `madeira-studio` → `main` on the fork and pushes `main`, which upstream
  already triggers on). Until T11 lands, the reliable trigger on the fork is
  **Actions → Build IPA → Run workflow** (workflow_dispatch) or pushing to
  `main`.
- **6-hour job limit.** GitHub caps a job at **6 h (360 min)**. Upstream's
  heavy jobs (`llvm`, `fex`, `i386`, `runtime`, `app`) are already declared
  `timeout-minutes: 360`, so they sit exactly at the cap. If a cold LLVM/FEX
  build ever exceeds it, split that stage or lean harder on the component
  caches; watch for `The job has exceeded the maximum execution time`.
- **IPA filename (fixed).** Internal target/product names stay `Madeira`, so
  the build still produces **`dist/Madeira.ipa`** and the artifact is named
  **`Madeira-ipa`** (T11 may rename the artifact to `MadeiraStudio-ipa`; the
  file inside stays `Madeira.ipa`). The first-test steps below use the real
  name `Madeira.ipa`.
