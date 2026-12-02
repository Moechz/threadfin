# Security notes — T1 (CVE) remediation for `threadfindocker`

**Last updated:** 2 December 2026
**Package:** `threadfindocker` 1.2.37-5
**Image:** `docker.io/fyb3roptik/threadfin:1.2.37` (pinned tag; index digest
`sha256:96122ab220e14b881cbd40d7f8c7b022e1f9c6ecfe05aca2ab801e0321dc0d61`)
**Image build date:** 2025-09-11 · **Base OS:** Ubuntu 24.04.3 LTS

This file is the remediation note the App Center review asks for under **T1** (“High or
critical severity CVE detected”). It records what was scanned, what can be upgraded, why the
remaining findings are not reachable in this application, and the follow-up plan. Nothing
here claims that an unfixed CVE is fixed.

## 1. Can the image be upgraded? (checked first)

The image is maintained by the upstream Threadfin project and published only on Docker Hub.
On 2 December 2026 the registry tag list and the manifests were queried:

| Check | Result |
|---|---|
| Docker Hub tags for `fyb3roptik/threadfin` | **183 tags**, newest release tag `1.2.37` |
| `fyb3roptik/threadfin:latest` | resolves to the same amd64 config as `1.2.37` (single-arch, no arm64) |
| `fyb3roptik/threadfin:1.2.38`, `1.2.39`, `1.3.0` | **manifest unknown** — the git tags exist but the project never published an image for them |
| `fyb3roptik/threadfin:main` | older rolling build (amd64 config created 2024-05-21, Ubuntu 22.04), not a security update |
| `1.2.37-nvidia` / `-main` variants | CUDA / older base, larger attack surface, no newer packages |

The package therefore stays on `fyb3roptik/threadfin:1.2.37`. Rebuilding the vendor image
ourselves and pushing it to Docker Hub was not possible in this environment (the store only
accepts Docker Hub images, and this workstation has no push-capable Docker Hub credential),
so no unverified “home-made” image is substituted. The package version increments to
**1.2.37-5** for the packaging fixes below.

## 2. Scan method and result

The image was inspected locally (`docker run … dpkg-query -W`, 393 packages) and every
package was matched against the **OSV.dev Ubuntu 24.04** ecosystem on 2026-12-02, using the
exact installed version. Severity is Ubuntu's own rating (the same rating the review uses).

| Severity | Matches |
|---|---|
| Critical | **0** |
| High | **3** (2 distinct CVEs in OpenSSL, 1 in APT) |
| Medium | 362 |
| Low / negligible | 59 |
| USN advisories without their own severity | 57 (mapped to the CVE records above) |

The three high findings are listed below with their fixed versions. The medium findings are
tracked in the same OSV query; they are not “high or critical” and are not the T1 trigger.
The reviewer's attached HTML report was not preserved by the mail fetcher, so this scan was
re-run independently rather than copied from the attachment.

## 3. High findings and reachability

| CVE | Package (installed → fixed) | CVSS / Ubuntu | What the flaw needs | Reachable in Threadfin? |
|---|---|---|---|---|
| **CVE-2026-109518** (USN-8996-1) | `apt` 2.8.3 → 2.8.4ubuntu0.1 | CVSS 4.0 vector, Ubuntu **high** | An `apt-get`/`apt` package download that follows a redirect and retries; an on-path attacker then substitutes an unverified `.deb` and gets root **during package installation** | **No.** The container never invokes APT at runtime. The image is immutable and the app has no package-management feature; the only package installation happens in the vendor's build, before the image digest is pinned. A user cannot reach `apt` through the web UI, M3U/EPG fetching, or the update check. |
| **CVE-2026-45447** (USN-8414-1) | `openssl` 3.0.13-0ubuntu3.5 → 3.0.13-0ubuntu3.11 | CVSS 3.1 8.8, Ubuntu **high** | An application that calls `PKCS7_verify()` on an attacker-supplied S/MIME / PKCS#7 signed message; empty `digestAlgorithms` SET triggers a use-after-free | **No.** Threadfin does not parse S/MIME or PKCS#7. Its own HTTP client is the statically linked Go binary (`CGO_ENABLED=0`, Go `crypto/tls`), not OpenSSL. OpenSSL is linked by `curl` (used only for the localhost healthcheck, plain HTTP) and by ffmpeg/VLC for media/TLS helpers, neither of which calls `PKCS7_verify` on playlist or EPG input. |
| **CVE-2026-84782** (USN-8847-1) | `openssl` 3.0.13-0ubuntu3.5 → 3.0.13-0ubuntu3.16 | CVSS 3.1 8.2, Ubuntu **high** | A **DTLS** handshake with a retransmission that suspends a write mid-message; the peer can read heap memory or crash the process | **No.** Threadfin serves TCP HTTP (tuner + web UI) and proxies HTTP/HLS streams; it does not terminate DTLS. ffmpeg/VLC are invoked for media streams (typically HTTP/HLS/MPEG-TS over TCP), not as a DTLS server. There is no DTLS listener in the compose file. |

The high findings are therefore **present in the image but outside the code paths this
package exposes**. That is a reachability argument, not a claim that the CVEs are patched;
the fixed package versions are recorded above so the next image rebuild can be checked.

## 4. Compensating controls in 1.2.37-5

- Non-root `user: "1000:1000"`; `cap_drop: [ALL]`; `no-new-privileges:true`.
- Read-only root filesystem; only the configuration volume and two small `tmpfs` mounts are
  writable.
- No host network, no Docker socket, no `cap_add`, no `privileged`; one published port.
- The application's own HTTP client is Go's TLS stack; OpenSSL is not on the request path
  for playlists, EPG or the web UI.
- Docker log rotation (10 MiB × 3) limits how long any provider URL in an upstream error can
  be retained; see the residual F10 note in `PRIVACY.md`.
- The built-in updater cannot replace the installed binary (the container user does not own
  it), so a compromised update endpoint cannot write into the running package.

## 5. Follow-up plan

1. Re-check the Docker Hub tag list and the image digest on every packaging release and at
   least monthly. When `fyb3roptik/threadfin` publishes a newer image, move the pinned tag,
   rebuild both architectures and re-run this scan.
2. If a high/critical CVE becomes reachable before the vendor rebuilds (for example a TLS
   flaw in Go's `crypto/tls` or in the HTTP path), stop shipping the image and either wait
   for the vendor or publish a documented, reproducible rebuild — not an untested image.
3. Keep the package's compensating controls (non-root, read-only, no caps) in place; they
   reduce the impact of any residual library flaw.

## 6. References

- OSV: <https://osv.dev/> (Ubuntu 24.04 ecosystem)
- Ubuntu CVE pages: <https://ubuntu.com/security/CVE-2026-109518>,
  <https://ubuntu.com/security/CVE-2026-45447>,
  <https://ubuntu.com/security/CVE-2026-84782>
- Upstream project: <https://github.com/Threadfin/Threadfin>
- Docker Hub image: <https://hub.docker.com/r/fyb3roptik/threadfin>
