# Changelog

All notable changes to this image are documented here. Format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); release tags
(`v*.*.*`) track the bundled OSCAR version.

## [2.2.0] - 2026-12-29

Closes #43.

### Added

- HTTPS access on port `3001` (self-signed certificate), in addition to the
  existing plain HTTP port `3000`. WebCodecs/WebRTC requires a secure
  context, so `3001`/HTTPS is the one to use directly in a browser; `3000`
  is meant for a reverse proxy to terminate real TLS and forward to (see
  README's "Ports and avoiding the self-signed certificate warning").
- `MIGRATION.md` — step-by-step guide for moving existing OSCAR 1.x data
  into OSCAR 2.x using OSCAR's own first-start import wizard.
- `AGENTS.md` — repository guidance for AI coding agents.

### Changed

- **Base image**: `ghcr.io/linuxserver/baseimage-kasmvnc:debianbookworm` ->
  `ghcr.io/linuxserver/baseimage-selkies:ubunturesolute`.
- **Remote desktop protocol**: VNC -> WebRTC/WebCodecs (lower latency,
  smoother rendering).
- **OSCAR**: `1.7.1` (Qt5, binary `OSCAR`) -> `2.2.0` (Qt6, binary
  `OSCAR20`).
- **Default data folder**: `OSCAR_Data` -> `OSCAR20_Data` (this is OSCAR
  2.x's own default, not a project-specific rename).
- The OSCAR `.deb` download is now verified against its published SHA-256
  checksum before being installed.

### BREAKING CHANGES

- **Data volume path changed, and OSCAR 2.x requires its own data
  migration step** -- you cannot just rename the folder.
  - Old: `/config/Documents/OSCAR_Data`
  - New: `/config/Documents/OSCAR20_Data`
  - Per OSCAR's own upgrade docs
    (<https://www.sleepfiles.com/OSCAR/ReferenceGuide/installing.html>):
    "Do not choose the `OSCAR_Data` folder OSCAR 1.x uses. OSCAR 2 needs a
    separate folder." OSCAR 2 stores data as a SQLite database and migrates
    your 1.x data itself, interactively, the first time it starts -- this
    is not something a shell script or `mv` can do for you.
  - To migrate your history: mount your existing `OSCAR_Data` folder
    alongside a new `OSCAR20_Data` folder (the README examples do this by
    default) and let OSCAR 2's own first-start wizard (or *File -> Profiles
    -> Import from OSCAR...*) copy it over. See `MIGRATION.md` for the full
    walkthrough. If you skip this, OSCAR will simply start with a fresh,
    empty profile.
- **Access URL changed.**
  - Old: `http://<host>:3000`
  - New: `https://<host>:3001` (accept the self-signed certificate warning,
    or terminate TLS at a reverse proxy in front of the container).
- **`docker run`/`docker-compose` updates needed:**
  - Publish both `3000` and `3001` (`3001` is the one to actually use
    directly).
  - Add `--shm-size=1gb` (`shm_size: "1gb"` in compose) -- recommended by
    LinuxServer.io for the Selkies base image.
  - Mount your new `OSCAR20_Data` folder, and (if you have existing v1.x
    data) your old `OSCAR_Data` folder alongside it. See README and
    `MIGRATION.md`.

### Fixed

- OSCAR's own settings file (remembered data folder, last shutdown state)
  was written to `/config/.config/OSCAR_Team/OSCAR 2.0.conf`, outside of
  any of the documented data volumes. If `/config/.config` wasn't also
  persisted, OSCAR would re-run its first-start setup wizard on every
  container restart, even though the actual CPAP data in `OSCAR20_Data`
  was untouched. OSCAR is now launched with `XDG_CONFIG_HOME` pointed at
  `/config/Documents/OSCAR20_Data/.config`, so its settings live inside
  the `OSCAR20_Data` volume you already mount -- no extra volume needed.

### Not affected

- `rogerrum/docker-oscar-cron` (`cron.Dockerfile`) is unchanged. It is
  based on plain Ubuntu and only runs the ezShare downloader script; it has
  no dependency on the KasmVNC/Selkies base image or OSCAR itself.
- The ezShare cron job configuration (`CRON_HOUR`/`CRON_MIN` env vars) and
  the `/config/SDCARD` volume are unchanged.

### Credits

Thanks to @jsapede for the detailed write-up and testing in #43 that this
change is based on.
