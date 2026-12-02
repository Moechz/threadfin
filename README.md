# threadfin-for-tos

> TerraMaster TOS 7 App Center — **Docker application** package for
> [Threadfin](https://github.com/Threadfin/Threadfin).

Current package: **1.2.37-5** · image `fyb3roptik/threadfin:1.2.37` (Docker Hub) ·
host port **8066** → container port **34400**.

## What this is

A TOS 7 Docker application archive that installs Threadfin through the App Center
(`threadfindocker_x86_64.tar.gz` / `threadfindocker_aarch64.tar.gz`, one archive per
architecture). Each archive contains exactly the four files TOS requires:

| File | Purpose |
|---|---|
| `config.ini` | TOS application metadata (`application_type: docker`, id `threadfindocker`, version, platform, `path` + `open_path`) |
| `threadfindocker.lang` | 23-language text file (TOS requires 14) |
| `threadfindocker.svg` | application icon (SVG, compliant 73.4% glyph) |
| `docker-compose.yml` | one service, image `fyb3roptik/threadfin:1.2.37` |

There is **no `webui.bz2`** and no fifth top-level entry: the official
`TOSAppSelfTestingTool -c` check passes with **0 warnings** (D20 fixed in 1.2.37-5). The
App Center opens the real Threadfin UI directly because `config.ini` sets
`path: http://${ip}:8066` and `open_path: true`.

## How it works

| | |
|---|---|
| Container image | `fyb3roptik/threadfin:1.2.37` (Docker Hub, used unmodified) |
| Open | `http://<NAS-IP>:8066/web/` (container port 34400) |
| First run | the web UI asks you to create the administrator account |
| Runs as | non-root `user: "1000:1000"`; `cap_drop: [ALL]`; `no-new-privileges`; read-only root filesystem |
| Writable paths | the config volume below, plus `tmpfs` at `/tmp/threadfin` (64 MiB) and `/home/threadfin/cache` (256 MiB) |
| Persistent data | `/home/threadfin/conf` → `/Volume1/DockerAppData/threadfindocker/conf` |
| Logs | stdout/stderr (`docker logs threadfindocker`), rotated at 10 MiB × 3 |
| Health check | `curl -fsS http://<container-host>:34400/` |
| Stop | `SIGINT` + `init: true`; verified to exit with status 0 in under a second |

Threadfin is an HDHomeRun emulator and IPTV proxy: it merges the M3U playlists and XMLTV
guide data you configure and exposes them to Plex, Emby, Jellyfin or an HDHomeRun client as
one tuner on your LAN. It proxies live streams; it does not record them.

## Repository layout

```
.
├── src/
│   ├── config.ini              TOS metadata (help/version/platform placeholders)
│   ├── threadfindocker.lang    23-language text (release note, description, important)
│   ├── threadfindocker.svg     icon
│   └── docker-compose.yml      service definition (read-only, caps dropped, SIGINT)
├── scripts/
│   ├── build.sh                stage + verify + pack one architecture
│   └── build-dual.sh           both architectures + official check
├── test/
│   └── smoke.sh                functional smoke test (discovery + lineup + web UI)
├── tools/verify.py             review-standards hard gate used by build.sh
├── tosapp.json                 build spec (image, ports, user, translations)
├── PRIVACY.md                  privacy policy and third-party endpoint table
├── SECURITY.md                 T1/CVE scan, reachability analysis, follow-up plan
├── NOTICE.md                   licences, image digest, trademarks
└── CHANGELOG.md                per-version remediation record
```

## Install and first run

1. Install `threadfindocker_x86_64.tar.gz` or `threadfindocker_aarch64.tar.gz` from the
   App Center (Docker applications cannot be side-loaded through the `.deb`-only manual
   install page).
2. Open `http://<NAS-IP>:8066/web/`.
3. Create the administrator account on the first visit.
4. Add your IPTV playlist (M3U) and XMLTV guide, map channels, then point Plex/Emby/Jellyfin
   or an HDHomeRun client at the tuner address shown in the UI.

The package installs from Docker Hub. If `registry-1.docker.io` is unreachable, configure a
registry mirror in DockerEngine first. The host port is **8066** and is deliberately not
changed by this release (§12 of the runbook: a port collision is not a defect and is not a
reason to republish).

## Privacy

The app runs entirely on your NAS. **The developer does not collect, receive or have access
to any data processed by the application.** There is no telemetry, no analytics and no
account with the developer. See [PRIVACY.md](PRIVACY.md) for the full policy.

| Topic | Detail |
|---|---|
| Data processed | settings (IPTV/EPG URLs, tuner count), the web UI account, imported channel list, guide data, channel mappings, logo cache, user-created backups |
| Where stored | `/Volume1/DockerAppData/threadfindocker/conf` on your NAS |
| Retention | until **you** delete it; playlist/guide is replaced on your schedule, logos on demand |
| Your rights | access/export by copying the folder or using the UI backup; correct in the UI; delete in the UI or by removing the folder |
| Deletion channel | the data folder, or **moechz@163.com** (answered within 30 days) |
| Security | uid 1000, read-only rootfs, `cap_drop: ALL`, `no-new-privileges`, no privileged/host network/Docker socket, one published port, pinned image tag |

## Third-party services (C8 / API disclosure)

The developer operates no server on this path. The application contacts only:

| Service | Endpoint | Data sent | Destination |
|---|---|---|---|
| IPTV playlist | the M3U URL you enter | a playlist request; the URL may contain the provider credentials you stored | your IPTV provider |
| IPTV streams (proxy) | stream URLs in that playlist | your player's stream request, proxied; the provider sees your NAS IP and requested stream | your IPTV provider |
| XMLTV guide | the guide URL you enter | a guide request (credentials if embedded in the URL) | your EPG provider |
| Channel logos | image URLs in the playlist | an image request | the host the provider lists |
| Web UI assets | `cdn.jsdelivr.net` (Bootstrap), `cdnjs.cloudflare.com` (Font Awesome, clipboard.js) | your browser IP/user-agent and the asset requested — no playlist/stream data | Cloudflare, US/EU |
| Update check | `api.github.com/repos/Threadfin/Threadfin` (and `github.com/.../releases` only if an update is found) | release metadata; no user data | GitHub, US |
| Media servers / players | the address of this app that you give them | tuner and guide requests | your LAN |
| HDHomeRun discovery (SSDP) | multicast on the local network | discovery messages | your LAN |
| Image pull at install | `registry-1.docker.io` or your mirror | anonymous pull | Docker Hub, US / your mirror |

There is no telemetry, no analytics SDK and no advertising. See `PRIVACY.md` §6 for the
longer table.

## Security and T1 (CVE) position

`SECURITY.md` is the T1 remediation note. Short version:

- The vendor image is pinned at the newest published build, `fyb3roptik/threadfin:1.2.37`
  (2025-09-11). Docker Hub has 183 tags; `1.2.38`, `1.2.39` and `1.3.0` exist only as git
  tags and have **no** published image, so there is nothing newer to move to.
- An OSV.dev scan of all 393 Ubuntu 24.04 packages (2026-12-02) found **0 critical, 3 high**:
  CVE-2026-109518 (apt), CVE-2026-45447 and CVE-2026-84782 (OpenSSL). The fixed versions and
  a reachability argument for each are in `SECURITY.md`. None of the three is on Threadfin's
  runtime path. This is documented as a residual risk, **not** as “fixed”.
- The package adds compensating controls: non-root, `cap_drop: ALL`,
  `no-new-privileges`, read-only rootfs, log rotation, no host network and no Docker socket.

## Uninstall and data deletion (F11)

A Docker application has no package uninstall hook, so the App Center cannot delete the data
folder by itself. To remove the app completely:

```bash
# stop and remove the container (the data folder is kept)
docker compose -p threadfindocker down

# delete the configuration and all user data
rm -rf /Volume1/DockerAppData/threadfindocker
```

In the App Center UI, choose the app's **delete data** option when uninstalling if available;
it removes the same folder. If you want to keep your settings, back up
`/Volume1/DockerAppData/threadfindocker/conf` first — it is plain JSON plus the logo cache.
The container-internal `/tmp/threadfin` and `/home/threadfin/cache` are `tmpfs` mounts and
disappear with the container.

## Logs and sensitive data (F10)

The app logs to stdout/stderr; the package sets `-debug=0`, writes no log file on the NAS and
rotates Docker's `json-file` log at 10 MiB × 3. Upstream error text can include the failing
provider URL (which may contain the credentials embedded in your IPTV/EPG URL). The
configuration files are created `0600` (umask 077) so they are not world-readable. Redact
URLs, usernames and tokens before sharing `docker logs` output in an issue.

## Licence and attributions

| Component | Licence | Notes |
|---|---|---|
| Threadfin | MIT | <https://github.com/Threadfin/Threadfin> — upstream application, used unmodified inside the image |
| `fyb3roptik/threadfin:1.2.37` image | MIT (application); bundled ffmpeg/VLC under their own licences | Docker Hub image of the upstream release, pulled at install time; index digest `sha256:96122ab220e14b881cbd40d7f8c7b022e1f9c6ecfe05aca2ab801e0321dc0d61` |
| This packaging (compose, metadata, translations, icon, scripts, docs) | MIT | see `LICENSE` |

“Threadfin”, “TerraMaster” and “TOS” are trademarks of their respective owners. This is an
independent community package by Moechz; it is not affiliated with or endorsed by the
Threadfin project or TerraMaster. The icon is a generic “play” mark, not the upstream logo.
Full details: [NOTICE.md](NOTICE.md).

## Build

```bash
# both architectures; runs the self-check and the official -c check
bash scripts/build-dual.sh 1.2.37-5

# official check (the tool is not committed; use the toolkit copy)
/Volume1/projects/docker/issue-watch/toolkit/TOSAppSelfTestingTool \
  -c out/threadfindocker_x86_64.tar.gz
/Volume1/projects/docker/issue-watch/toolkit/TOSAppSelfTestingTool \
  -c out/threadfindocker_aarch64.tar.gz
```

`scripts/build.sh` stages the four files, substitutes `@@VERSION@@` / `@@PLATFORM@@`,
normalises line endings and then runs `tools/verify.py` as a hard gate (archive layout,
JSON validity, required fields, 14+ languages, version consistency, Docker Hub only, fixed
tag, non-root user, per-service healthcheck/TZ/restart, data path, no comment inside a
sequence, `x-app-meta` position, no literal secrets, icon limits). `build-dual.sh` builds
`aarch64` and `x86_64`, writes `_x86_64` / `_aarch64` assets plus `.sha256` sidecars, and
runs the official tool. There is no post-processing step that adds a fifth file.

## Test

```bash
# functional smoke (HDHomeRun discovery + device XML + lineup API + web UI)
bash test/smoke.sh http://127.0.0.1:8066
```

The release gate also runs the isolated `stage.py` (non-root/caps/read-only/volume/HTTP)
and `smoke.py` (restart stability, page/API probes, fatal-log scan) from the issue-watch
workspace.

## Limitations

- Only x86_64 and aarch64 are packaged. The image also ships arm/v7, but TOS accepts only the
  two declared architectures.
- The image is the newest available vendor build (1.2.37, 2025-09-11). It is rebuilt when the
  vendor publishes a newer one; the CVE position and reachability are documented rather than
  silently declared fixed.
- The web UI is plain HTTP on the LAN. Put it behind a TLS reverse proxy before exposing it
  to the internet.
- Docker applications cannot be updated in place by the App Center; uninstall and reinstall
  to upgrade — the data folder is kept by default.
- The upstream app's own update check cannot replace the installed binary (the container user
  does not own it); package updates come through the App Center.

## Support

- Issues and questions: <https://github.com/Moechz/threadfin/issues>
- Email: moechz@163.com
- Privacy: [PRIVACY.md](PRIVACY.md) · Security/T1: [SECURITY.md](SECURITY.md) ·
  Licence: [NOTICE.md](NOTICE.md)

---

Packaged for TOS 7 by Moechz. Upstream image used unmodified from Docker Hub.
