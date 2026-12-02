# Changelog

All notable user-visible changes to the Threadfin TOS application package.

## 1.2.37-5 — 2026-12-02

Remediation of the 2026-12-01 x86_64 review (`1.2.37-4`) and its body findings.

### Security (T1)
- **No newer upstream image exists.** Docker Hub publishes 183 tags for
  `fyb3roptik/threadfin`, the newest release is `1.2.37` (2025-09-11), and
  `latest` resolves to the same amd64 config. The upstream git tags
  `1.2.38`, `1.2.39` and `1.3.0` have **no** Docker image (`manifest unknown`);
  `main` is an older 2024 build. The image therefore stays pinned at
  `fyb3roptik/threadfin:1.2.37`.
- Added **`SECURITY.md`** with the OSV.dev Ubuntu 24.04 scan (393 packages,
  2026-12-02: 0 critical, 3 high), the installed → fixed versions for
  CVE-2026-109518 (apt), CVE-2026-45447 and CVE-2026-84782 (OpenSSL), and a
  reachability argument for each. None of the three sits on Threadfin's
  runtime path (APT is never invoked at runtime; the Go binary uses Go TLS and
  never calls `PKCS7_verify`; no DTLS listener exists). This is documented as a
  residual risk, **not** as “fixed”.

### Review body findings
- **D20 — extra top-level entry:** removed the `webui.bz2` front-end bundle and
  the `scripts/add-webui.sh` post-processing step. The archive now contains
  exactly the four files the official tool requires (`config.ini`,
  `threadfindocker.lang`, `threadfindocker.svg`, `docker-compose.yml`), so the
  official check passes with **0 warnings**. `config.ini` still has `path` +
  `open_path`, which opens the real UI at `http://<NAS-IP>:8066/web/`; the
  redirect bundle is not needed for that mode.
- **F3 — service fails to stop cleanly:** added `init: true` (reaps
  ffmpeg/VLC children), `stop_signal: SIGINT` (Threadfin handles SIGINT and
  calls `os.Exit(0)`) and `stop_grace_period: 30s`. Measured: `docker stop`
  now exits with status 0 in **< 1 s** instead of waiting 10 s for SIGKILL.
- **S11 — file permissions not minimised:** added `cap_drop: [ALL]`,
  `security_opt: [no-new-privileges:true]`, a read-only root filesystem with
  only the config volume and two small `tmpfs` mounts writable, and an
  entrypoint that applies `umask 077` before `exec`ing Threadfin. Verified
  `settings.json`/`authentication.json` are created `0600` and the config
  directories `0700`, still as uid 1000.
- **F10 — sensitive information in logs:** added Docker `json-file` log
  rotation (10 MiB × 3) and documented the residual risk: upstream error text
  can include the failing provider URL (which may contain credentials). The
  package does not add log files and runs with `-debug=0`; users are told to
  redact logs before sharing. No plaintext password/token is written by the
  packaging itself.
- **F11 — residual data after uninstall:** README and PRIVACY.md now have an
  explicit uninstall/data-deletion section: stop and remove the container,
  then delete `/Volume1/DockerAppData/threadfindocker/`; the App Center's
  “delete data” option is described too. A Docker package has no uninstall
  hook, so this is documented rather than silently claimed as automatic.
- **C8 — third-party disclosure re-checked:** the endpoint table in
  `PRIVACY.md`/README matches what the delivered image actually contacts
  (user-configured IPTV/EPG/logo URLs, jsDelivr/cdnjs CDNs, GitHub update
  check, Docker Hub pull). The image is not changed by this release, so the
  disclosure was verified against the same image rather than rewritten from
  assumptions.

### Changed
- `tosapp.json` and all 23 `threadfindocker.lang` sections now carry the
  `1.2.37-5` release note (two truth sources kept in sync; no ASCII `;` in the
  lang values).
- README rewritten with Repository layout, Privacy/API disclosure, Notices,
  Build, Test, Security and Uninstall sections; `SECURITY.md` added.
- NOTICE.md updated for the new package version and the removed bundle.
- Added `test/smoke.sh` (HDHomeRun discovery + device XML + lineup API + web
  configuration UI). It is executed by `smoke.py` during the release gate.

## 1.2.37-4 — 2026-11-19

Remediation of the 2026-11-15 review of `1.2.37-2` (11 items).

### Added
- Privacy policy (`PRIVACY.md`) and licence notice (`NOTICE.md`) for Threadfin.
- README sections for privacy, third-party services, licence and support.
- `webui.bz2` front-end bundle (F22/F07/F02). **Superseded in 1.2.37-5:** the
  2026-12-01 review flagged the bundle as D20 (extra top-level entry), so it
  was removed again; the real UI is opened directly through `open_path`.

### Fixed
- The Simplified and Traditional Chinese descriptions described a **different
  application** (a habit tracker, `beaverhabitsdocker`); they now describe
  Threadfin.
- The `important` text said `http://<NAS-IP>:port/web/` (a literal `port`) and
  described a first start that does not exist; it now points at
  `http://<NAS-IP>:8066/web/`.
- The package `help` field now opens the privacy policy instead of the issue
  tracker (C3/C5).
- Removed stale build metadata from `tosapp.json`.

## 1.2.37-3 — 2026-11-17

- Added a first privacy policy / licence notice / README compliance sections.
  Submitted but withdrawn before review; superseded by `1.2.37-4`.

## 1.2.37-2 — 2026-11-12

### Changed
- Icon: replaced the letter monogram with a functional vector mark (the
  upstream project does not publish a compliant SVG).

## 1.2.37-1 — 2026-11-11

### Added
- First release: `fyb3roptik/threadfin:1.2.37` packaged as a TOS 7 Docker
  application, published on port 8066, running as uid 1000; data under
  `/Volume1/DockerAppData/threadfindocker/`.
