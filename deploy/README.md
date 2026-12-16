# MoniBank Modern — independent VPS deployment

This is a deployment-only overlay for the existing MoniBank-Modern repository.
It does not replace Java, React, COBOL, JCL, the working Legacy project or the
host's Nginx configuration. Apply it in the Modern repository root.

## 1. Build both images first

Open the local project in PowerShell, extract the overlay into its root, and
review the new files. Confirm the local repository's origin is
`StormSister/MoniBank-Modern`, not the original Legacy repository.

```powershell
git remote -v
git status
git add .github/workflows/build-modern-images.yml compose.prod.yml monibank-backend/Dockerfile monibank-backend/.dockerignore monibank-backend/docker/entrypoint.sh monibank-frontend/Dockerfile monibank-frontend/.dockerignore monibank-frontend/nginx.conf deploy/
git diff --cached --stat
git commit -m "Add independent Modern Docker deployment and GHCR build"
git push origin main
```

Open GitHub Actions and check **Build Modern images**. The build runs the
backend Maven tests and frontend Node tests before publishing two separate
images. The registry uses one immutable `sha-<full Git commit>` tag for both
images. Wait for the *entire workflow* to succeed before deploying either
image. Do not separately deploy arbitrary latest tags. The packages should
remain private until intentionally reviewed and published.

No secrets are needed for the build: the workflow's repository `GITHUB_TOKEN`
has package-write permission. The runtime environment and TLS CA are separate.

## 2. Inspect the VPS before making changes

```bash
docker compose version
docker ps --format 'table {{.Names}}\t{{.Ports}}'
ss -ltn | grep ':8089' || true
uname -m
free -h
```

Port 8089 is only a suggested port; choose another if occupied. The images are
currently built for Linux AMD64, corresponding to x86_64 on the VPS. Do not
change or stop the Legacy containers. Check free memory as both new containers
will share the VPS with existing workloads.

## 3. Prepare independent VPS configuration

The eventual VPS layout is:

```
/srv/monibank-modern/
  compose.prod.yml
  .env                        # shared image SHA + frontend bind port
  config/
    backend.env                # runtime RACF password (restricted, outside Git)
    monibank-ca.cer            # public DER-encoded RACF CA only
```

Install the Compose file and example templates after reviewing the live server.
Use the same successful GitHub Actions tag for both containers. Private GHCR
images require a credential with permission to read the packages (e.g. a
read:packages classic PAT on the VPS); enter it through Docker's
`--password-stdin` and do not put it into Git or chat. Review the existing VPS
Docker login/credential helper first. Do not reuse a more privileged token
unnecessarily. See GitHub's official documentation on package permissions:
https://docs.github.com/en/packages/learn-github-packages/about-permissions-for-github-packages

Copy `deploy/backend.env.example` to the server's real `config/backend.env`
with restrictive permissions (e.g. owner root, mode 0600 when using sudo
Docker). Set the MBKAPI credential there, not in application.yml. If needed,
quote the value with single quotes for Compose env-file literal treatment.
Docker administrators can inspect container environment variables, so restrict
access to the Docker socket. No genuine .env file should be placed in the
local Git checkout.

Transfer only `monibank-ca.cer` exported from the trusted Windows CA store.
No private key or server certificate private material is required. The CA's
SHA-256 must match the value independently verified against RACF. On VPS:

```bash
sha256sum /srv/monibank-modern/config/monibank-ca.cer
```

Expected DER-file SHA-256 from the lab's RACF verification on 16 Dec 2026:
`0e447f8f3eb6723a37b1f8a7994baa229e34451ef36e2b56663d63187753d87c`

The expected SHA-256 is present in the sample runtime config; verify it again
if the CA rotates. The public file can be readable to the unprivileged
container user; make it root-owned and not writable by the application.

When integration is enabled, the entrypoint imports this exact CA into a
fresh private-directory PKCS12 truststore on every container start. It uses
only public CA material. The conventional password `changeit` is for the
integrity of this generated public-only truststore, not for RACF access.
The JRE verifies the real z/OS Connect hostname normally. No trust-all / TLS
verification bypass is used. A wrong fingerprint causes startup failure.

## 4. Start privately, not publicly

After the above setup, adapt the paths, selected tag and configuration to the
VPS. The Compose project binds only the frontend to VPS loopback by default
(`127.0.0.1:8089`). Java listens on 8081 inside its isolated Docker network
and has no published host port. This network must have outbound access to
z/OS Connect, hence it is not an egress-blocked internal bridge. See Docker
port publishing: https://docs.docker.com/engine/network/port-publishing/

```bash
cd /srv/monibank-modern
docker compose -f compose.prod.yml config --quiet
docker compose -f compose.prod.yml pull
docker compose -f compose.prod.yml up -d
docker compose -f compose.prod.yml ps
curl --fail http://127.0.0.1:8089/api/modern/status
```

Use `config --quiet`; do not print or share expanded Compose configuration
containing credentials. Build config starts with integration disabled. After
the loopback app works, set MONIBANK_ZOS_ENABLED=true in the VPS config and
recreate the Modern backend. Verify with a private read-only API call while
the host's Nginx remains unchanged.

Compose explicitly overrides MONIBANK_ZOS_WRITES_ENABLED to false. Environment
entries in a Compose service override env_file values (see:
https://docs.docker.com/compose/how-tos/environment-variables/envvars-precedence).
Do not lift this restriction until operator authentication, authorisation and
posting reconciliation/idempotency risks have been reviewed. The current demo
does not have an authenticated web operator identity or durable cross-request
idempotency. Read-only data also must not be exposed anonymously.

## 5. Integrate with the existing Nginx and TLS

Only after a healthy private deployment, decide the separate domain (suggested:
monibank-modern.stormsister.eu) and inspect the existing host Nginx conventions.
Configure DNS and HTTPS, then add a dedicated server block or include rather
than replacing Legacy's configuration. The sample fragment protects UI and API
with host-level authentication, consumes that Authorization header at the
proxy, and proxies to the loopback frontend. TLS should terminate on the host.

Before exposing any endpoint, validate the access restriction from a separate
client (unauthenticated requests must be rejected). Confirm the server has
appropriate firewall enforcement and a supported Docker version; older Docker
versions had a localhost publishing caveat. Use `nginx -t` before a graceful
reload. Validate the existing Legacy site after this change. Do not run these
steps blind: DNS/TLS and host access configuration are host-specific.

After Modern works through its protected HTTPS domain, update Legacy's
switch button independently. The Modern image already receives its Legacy
URL at build time.

## Verification so far

- Compose and GitHub workflow YAML parsed and checked for expected isolation,
  port binding, image naming, CA read-only mount and forced write disable.
- Entrypoint passed POSIX shell syntax check. A local disposable CA test
  verified actual keytool import, rejection of the wrong fingerprint, and
  disabled-integration startup with the Java launch stubbed.
- Docker daemon and host Nginx are unavailable in the preparation workspace;
  actual Docker builds, Nginx config validation and VPS deployment remain to
  be performed. GitHub Actions will exercise both application test suites.
- No changes were made to Legacy or the running VPS in this preparation.
