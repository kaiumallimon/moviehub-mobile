# 🎬 MovieHub Mobile — Circle FTP Cinema in Your Pocket

<div align="center">

![MovieHub Logo](assets/icon_lg.png)

**A Netflix-style Android cinema app for ultra-fast Circle FTP streaming.**
Enjoy high-bitrate movies and TV series at unmetered ISP speeds with full multi-track audio switching, embedded subtitles, offline downloads, and a premium OTT interface — the mobile companion to [MovieHub Desktop](https://github.com/kaiumallimon/moviehub).

[![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white)](#system-requirements)
[![Framework](https://img.shields.io/badge/Built%20with-Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](#tech-stack)
[![Audio Engine](https://img.shields.io/badge/Audio-Dual%20Audio%20%26%20Multi--Channel%20Support-E50914?style=for-the-badge&logo=dolby&logoColor=white)](#the-solution)
[![Network](https://img.shields.io/badge/Network-Circle%20FTP%20%2F%20BDIX%20Peered-10B981?style=for-the-badge)](#zero-configuration-streaming)
[![CI](https://img.shields.io/github/actions/workflow/status/kaiumallimon/moviehub-mobile/android-release.yml?style=for-the-badge&label=APK%20Build)](#getting-started)

</div>

---

## 🌟 Overview

**MovieHub Mobile** brings the desktop MovieHub experience to your phone. If your internet service provider (ISP) supports **Circle FTP** (or high-speed local BDIX peering), MovieHub streams directly from your ISP's local cache with zero buffering, instant seek times, and true multi-audio support — no VLC, no link copying, no broken web player.

> ⚠️ **Network requirement:** MovieHub only works on a Wi-Fi network that supports Circle FTP. It will not work on other Wi-Fi networks or on mobile data. If the server can't be reached, the app tells you upfront instead of failing silently — and your downloads still play fully offline.

---

## 🛑 The Problem: Why the Traditional Circle FTP Web Player Fails

### 1. 🔇 Silent Dual-Audio & Multi-Track Releases
Most high-definition movies and anime releases contain **multi-track audio** (e.g., Dual Audio Hindi + English, Japanese + English, or 5.1/7.1 surround sound encoded in AC3, EAC3, or DTS). Mobile web players **cannot natively decode or switch alternate audio tracks**, causing complete silence or locking you into an unwanted dubbed language.

### 2. 📝 Broken or Missing Subtitles
Modern video releases store soft subtitles inside MKV/MP4 containers (SSA, ASS, SRT). The web player fails to parse or render these embedded subtitle tracks, leaving viewers without subtitles.

### 3. 😫 The Hectic "VLC Workaround"
Copy the raw streaming URL, open VLC, paste the link, switch the audio track, hunt for subtitles — and repeat for every single episode. On a phone, it's even worse.

### 4. 🗂️ Outdated Browsing & Lack of Continuity
The standard FTP web portal resembles an old file directory: no playback resume, no progress bars, no episode auto-progression, no watchlist, and no downloads for watching away from home.

---

## ⚡ The Solution: What MovieHub Solves

```
┌────────────────────────────────────────────────────────────────────────┐
│                        TRADITIONAL METHOD                              │
│                                                                        │
│   Circle FTP Web  ──►  Copy Stream URL  ──►  Open VLC  ──►  Find Subs  │
│   (No Audio/Subs)      (Manual Step)         (Clunky)       (Manual)   │
└────────────────────────────────────────────────────────────────────────┘
                                    VS
┌────────────────────────────────────────────────────────────────────────┐
│                       THE MOVIEHUB EXPERIENCE                          │
│                                                                        │
│   Tap "Play"  ───────────────────────────────────────►  Flawless Play  │
│   • Dual Audio Switching   • Embedded Subtitles     • Instant Seek     │
│   • Offline Downloads      • Continue Watching      • Netflix-Style UI │
└────────────────────────────────────────────────────────────────────────┘
```

---

## ✨ Key Features & Capabilities

### 🎙️ Intelligent Universal Audio Engine
- **Flawless Multi-Audio Playback**: Powered by libmpv (media_kit), handling AC3, EAC3 Dolby Digital, and DTS streams that browsers and stock players choke on.
- **One-Click Track Switching**: Toggle between Hindi, English, Japanese, commentary, or alternate language streams from the Netflix-style Audio & Subtitles panel.
- **Zero Silence Guarantee**: No more missing dialogue or silent playback.

### 💬 Comprehensive Subtitle Support
- **Embedded Track Extraction**: Instantly parses and displays embedded subtitle tracks stored within the video file, with proper language names.
- **On-the-Fly Subtitle Synchronization**: Fine-tune subtitle timing (±0.5s steps) directly while watching.

### 🚀 Zero-Configuration Direct ISP Streaming
- **Native BDIX Peering**: Streams directly through your ISP's gigabit local cache — no international bandwidth caps, no buffering.
- **Smart Reachability Check**: On launch, the app verifies the Circle FTP server is reachable on your current Wi-Fi and shows a clear error page (with auto-retry) if it isn't.

### 📥 Offline Downloads
- **Background Downloads**: Download movies and episodes with progress notifications, pause/resume, and speed/ETA display.
- **Multi-Connection Speed**: Parallel chunk downloading when the server supports range requests.
- **Full Offline Library**: Downloads store the complete title information — overview, artwork, and episode list — so details pages and playback work with no connection at all. Downloaded titles are always played from local storage first.

### 🖥️ Native Cinema Player Suite
- **Netflix-Style Landscape Player**: Replay/forward 10s with seek splash, red seek bar with buffered indicator, episode list, next-episode button, and a playback speed slider (0.5x–1.5x).
- **Gesture Controls**: Swipe the left edge for brightness, right edge for volume; pinch to zoom-to-fill.
- **Smart Progress Tracking**: Continue Watching with progress bars on Home and in My List, plus resume-where-you-left-off playback.
- **Series Hub**: Season selector with numbered Netflix-style episode rows.

### 🎨 Modern Glassmorphic Cinema UI
- Deep OLED dark mode, floating glass navigation, auto-rotating hero, landscape section rows, masonry categories, instant search, haptic feedback, and shimmer loading — a premium OTT interface throughout.
- **Movies & Series Only**: Software, games, and other non-video content from the catalog is filtered out automatically.

---

## 📊 Feature Comparison

| Feature | Circle FTP Web Portal | VLC Manual Streaming | 🎬 **MovieHub Mobile** |
| :--- | :---: | :---: | :---: |
| **Instant 1-Tap Play** | ✅ | ❌ *(Manual copy/paste)* | **✅ Instant** |
| **Dual Audio / Language Switch** | ❌ *(Muted / Not selectable)* | ✅ | **✅ 1-Tap In-Player** |
| **Multi-Channel Audio (AC3/EAC3/DTS)** | ❌ *(Silent)* | ✅ | **✅ Native libmpv Engine** |
| **Embedded Subtitles** | ❌ *(Broken)* | ✅ | **✅ Native In-Player** |
| **Subtitle Sync Adjustment** | ❌ | ✅ | **✅ In-Player Controls** |
| **Continue Watching & Watchlist** | ❌ | ❌ | **✅ Persistent History** |
| **Offline Downloads** | ❌ | ❌ | **✅ Background + Offline Library** |
| **TV Series Season & Episode Hub** | ❌ *(Messy links)* | ❌ *(Manual file browsing)* | **✅ Netflix-Style Episodes** |
| **Requires External Software / VLC** | N/A | ❌ *(Requires VLC installed)* | **✅ Zero Dependencies Needed** |
| **Modern Streaming UI** | ❌ | ❌ | **✅ Premium OTT Interface** |

---

## 🛠️ Tech Stack

- **Framework**: Flutter (Android; iOS-ready codebase)
- **Player**: media_kit / libmpv for dual-audio MKV and embedded subtitles
- **State & Routing**: flutter_bloc, get_it, go_router
- **Networking**: Dio, direct Circle FTP API (no dedicated backend)
- **Storage**: Hive CE for watchlist, progress, downloads, and settings
- **Downloads**: background_downloader with grouped notifications

---

## 💻 System Requirements

- **Operating System**: Android phone (arm64 recommended)
- **Network**: Wi-Fi connection from an ISP that supports Circle FTP / BDIX local peering. Mobile data and other Wi-Fi networks cannot reach the server (downloads still work offline).
- **Dependencies**: **None.** No external codecs, players, or runtimes are required.

---

## 🚀 Getting Started

1. **Download**: Grab the latest `moviehub.apk` from the [Releases](../../releases) tab.
2. **Install**: Allow installation from your browser/file manager when Android asks.
3. **Stream**: Launch MovieHub while connected to your Circle FTP Wi-Fi. Discover thousands of movies and TV series and stream instantly!


---

## ⚖️ Disclaimer

*MovieHub is an independent, client-side media player and interface. It does not host, upload, or index any media files on external servers. All playback streams are accessed directly from the user's local network ISP infrastructure via their existing ISP peering privileges.*
