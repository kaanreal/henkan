# Henkan 変換

> A careful osu!mania ↔ Etterna / StepMania converter. Name idea by Kesrie.

Henkan keeps map details intact—millisecond timing, BPM changes, long notes,
metadata, and snapping. Drop in an `.osu`, `.osz`, or `.sm` and convert.

[![Release](https://img.shields.io/github/v/release/kaanreal/henkan?display_name=tag&style=flat-square)](https://github.com/kaanreal/henkan/releases/latest)
[![AUR](https://img.shields.io/aur/version/henkan-bin?label=AUR&style=flat-square)](https://aur.archlinux.org/packages/henkan-bin)
[![winget](https://img.shields.io/winget/v/kaanreal.Henkan?label=winget&style=flat-square)](https://github.com/microsoft/winget-pkgs/tree/master/manifests/k/kaanreal/Henkan)
[![Chocolatey](https://img.shields.io/chocolatey/v/henkan?label=Chocolatey&style=flat-square)](https://community.chocolatey.org/packages/henkan)

![Henkan converter](public/screenshots/main-menu.png)

## Install

Packages pin checksums from GitHub Releases. Availability depends on each channel;
check the linked package or use a direct download if a registry is behind.

| Channel | Install | Availability |
| --- | --- | --- |
| Homebrew desktop | `brew install --cask kaanreal/tap/henkan` | [Tap](https://github.com/kaanreal/homebrew-tap/blob/main/Casks/henkan.rb), Apple Silicon, macOS 12+. The v1.9.0 DMG is not notarized. |
| Homebrew CLI | `brew install kaanreal/tap/henkan-cli` | [Tap](https://github.com/kaanreal/homebrew-tap/blob/main/Formula/henkan-cli.rb), built from source |
| AUR | `yay -S henkan-bin` | [Package](https://aur.archlinux.org/packages/henkan-bin), x86-64 Linux; pending first publication |
| Nix desktop | `nix run github:kaanreal/henkan` | [Project flake](flake.nix), x86-64 Linux |
| Nix CLI | `nix run github:kaanreal/henkan#henkan-cli -- --help` | x86-64 Linux; [nixpkgs submission](https://github.com/NixOS/nixpkgs/pull/557821) is separate |
| WinGet | `winget install --id kaanreal.Henkan --exact` | [Community manifest](https://github.com/microsoft/winget-pkgs/tree/master/manifests/k/kaanreal/Henkan), Windows x64 |
| Chocolatey | `choco install henkan` | [Community package](https://community.chocolatey.org/packages/henkan), Windows x64; use WinGet or the direct v1.9.0 installer while the approved version is behind |

Prefer a standalone installer? Download the AppImage, DMG, or Windows setup
executable from [GitHub Releases](https://github.com/kaanreal/henkan/releases/latest).

## What it does

- Converts osu!mania (`.osu` / `.osz`) and Etterna/StepMania (`.sm`) maps both ways
- Converts 4K osu!mania gameplay skins (`.osk`, `.zip`, or folders) and Etterna dance noteskins both ways
- Preserves timing points, holds, chart metadata, preview points, and snapping
- Handles individual maps and pack folders
- Runs as a native Tauri desktop app, CLI, and browser-capable converter

## A quick tour

| Pack conversion | Map preview |
| --- | --- |
| ![Pack conversion](public/screenshots/pack-conversion.png) | ![Map preview](public/screenshots/preview.png) |

## Built with care

Tauri + React + Rust + WebAssembly. Licensed under the [MIT License](LICENSE).

If Henkan helped your maps find a new home, a star on GitHub is always lovely.
