// SPDX-License-Identifier: GPL-3.0-or-later
// Madeira Converter Exception: see LICENSE-EXCEPTION.md

import Foundation

/// Madeira Studio mode (the programs fork of Madeira): the storefront and
/// gaming switches default to OFF, with no UI reaching them, while an
/// explicit `env.NAME = value` in madeira.cfg (or the process environment)
/// still wins — that is how upstream tested these switches off, so the
/// disabled paths are the same code paths a `MADEIRA_STEAM_LIBRARY = 0`
/// configuration took.
///
/// This type deliberately never calls `MadeiraConfig.flag` for the keys it
/// gates: both flag funnels (`MadeiraConfig.flag` and
/// `SteamSignIn.flag`) consult `flagFallback` as their last resort, so an
/// explicit user setting is honoured and an unset store key is off.
enum StudioMode {
    /// This build is Madeira Studio (programs/DAWs), not the gaming build.
    static let enabled = true

    /// Flag-name prefixes and exact keys that are off unless explicitly set.
    /// MADEIRA_<X>... keys for Steam, Dock, Epic, GOG, Big Picture, plus the
    /// itch and EA roots and the download machinery. Everything else
    /// (JIT, memory, graphics, runtimes, input) keeps upstream's default.
    private static let disabledPrefixes = [
        "MADEIRA_STEAM", "MADEIRA_DOCK", "MADEIRA_EPIC", "MADEIRA_GOG",
        "MADEIRA_BIG_PICTURE",
    ]
    private static let disabledKeys: Set<String> = [
        "MADEIRA_ITCH", "MADEIRA_EA",
        "MADEIRA_BACKGROUND_DOWNLOADS", "MADEIRA_DOWNLOAD_NOTIFICATIONS",
    ]

    /// Whether `name` (a flag key without the `env.` prefix, as passed to
    /// `flag(_:)`) is a store/gaming key that defaults off in Studio Mode.
    static func isStoreFlag(_ name: String) -> Bool {
        if disabledKeys.contains(name) { return true }
        return disabledPrefixes.contains { name.hasPrefix($0) }
    }

    /// The fallback both flag funnels use when the user set nothing: store
    /// keys fall back to off, everything else to the caller's fallback.
    static func flagFallback(_ name: String, fallback: Bool) -> Bool {
        isStoreFlag(name) ? false : fallback
    }

    /// The Wine prefix's drive_c and the prefix itself. These are upstream
    /// `MadeiraDock.prefix`/`drive` (the Dock's Steam client is gone in the
    /// store removal, but the prefix paths are load-bearing non-game code).
    static var prefix: URL { MadeiraDock.prefix }
    static var drive: URL { MadeiraDock.drive }

    /// Standard VST2/VST3 plug-in folders inside drive_c, x64 and x86
    /// spellings and the Steinberg locations DAWs scan by default.
    static let vstFolders: [String] = [
        "Program Files/Common Files/VST3",
        "Program Files/VST3",
        "Program Files/Steinberg/VSTPlugins",
        "Program Files/VSTPlugins",
        "Program Files (x86)/Common Files/VST3",
        "Program Files (x86)/VSTPlugins",
        "Program Files (x86)/Steinberg/VSTPlugins",
    ]

    /// Folders the Studio pages create and inventory. `Installers` holds
    /// imported .exe/.msi/.bat/.cmd files (copied out of Files/USB so the
    /// original can go away); the rest are where installers and users put
    /// VST2 .dll plug-ins and VST3 bundles.
    static var installersFolder: URL { drive.appendingPathComponent("Installers", isDirectory: true) }

    /// Create the Installers folder and the standard VST folders. Only
    /// touches the prefix when it already exists (drive_c present), so it
    /// is safe before the prefix template has been seeded.
    static func prepare() {
        guard FileManager.default.fileExists(atPath: drive.path) else { return }
        let fm = FileManager.default
        for relative in ["Installers"] + vstFolders {
            let url = drive.appendingPathComponent(relative, isDirectory: true)
            if !fm.fileExists(atPath: url.path) {
                try? fm.createDirectory(at: url, withIntermediateDirectories: true)
            }
        }
    }
}
