# CapRover deployment

**Live:** https://strongtowns-nf-radar-tracker.behind7proxies.com (CapRover machine `captain-01`, app `strongtowns-nf-radar-tracker`). The site is public and the password gate is off.

CapRover builds the Docker image (from `captain-definition` + `Dockerfile`) on the server from a tarball of the repo. No container registry is involved.

This static site uses **nginx** to serve HTML, CSS, JS, and the `data/` folder for published results. There is no build step.

## Deploy now (CLI, the path used today)

From a machine where the CapRover CLI is logged in as `captain-01`, on an up-to-date `main`:

```bash
git switch main && git pull
git archive --format=tar -o deploy.tar HEAD
caprover deploy -n captain-01 -a strongtowns-nf-radar-tracker -t deploy.tar
rm deploy.tar
```

`git archive` sends only committed files, so stray local files (logs, drafts) never reach the server.

Check it: open the live URL and `/results.html`. Both should load with the logo.

### App settings that must stay this way

| Setting | Value | Why |
|---------|-------|-----|
| Container HTTP port | `80` | nginx listens on 80. Any other port gives a 502. |
| HTTPS | on, force HTTPS | Let's Encrypt on the default subdomain. |

## Deploy on every push (GitHub Actions, manual-only for now)

`.github/workflows/deploy.yml` runs only from **Actions → Build and Deploy to CapRover → Run workflow**, because the repo has no `CAPROVER_*` secrets yet (every push in July 2026 failed on that). To turn push deploys back on, the owner adds the secrets below, then restores the `push: branches: [main]` trigger shown in the comment at the top of the workflow.

### Secrets (recommended: password auto-create)

You do **not** need to create the CapRover app manually. Set these three GitHub secrets and push to `main` — CI logs in with your captain password, **creates the app** if it does not exist, then deploys:

| Secret | Example | Notes |
|--------|---------|-------|
| `CAPROVER_SERVER` | `https://captain.apps.example.com` | CapRover **dashboard** URL (not the app URL) |
| `CAPROVER_APP_NAME` | `stnf-radar` | Short lowercase name — CI creates this app on first run |
| `CAPROVER_PASSWORD` | (your captain password) | Dashboard login password |

**Find `CAPROVER_SERVER`:** open the CapRover dashboard in your browser and copy that URL.

After the first successful deploy:

1. Open the new app in CapRover → enable **HTTPS** (Let's Encrypt)
2. Optional: App → Deployment → **Enable App Token**, add `CAPROVER_APP_TOKEN` secret, then remove `CAPROVER_PASSWORD` from GitHub if you prefer token-only deploys

No CapRover environment variables are required — configure `SCRIPT_URL` and `SECRET` in [`app.js`](../app.js) before pushing.

### Alternative: app token only

If the app already exists in CapRover:

| Secret | Required | Notes |
|--------|----------|-------|
| `CAPROVER_SERVER` | Yes | Dashboard URL |
| `CAPROVER_APP_NAME` | Yes | Must match existing app name exactly |
| `CAPROVER_APP_TOKEN` | Yes | App → Deployment → Enable App Token |

### Optional secrets

| Secret | When needed |
|--------|-------------|
| `CAPROVER_OTP_TOKEN` | CapRover dashboard has two-factor auth enabled (use current 2FA code as secret, or disable 2FA for CI) |

## How the build works

The workflow tars the repo (excluding `.git`, `.github`, `.cursor`) and POSTs it to CapRover's `appData` endpoint. CapRover reads `captain-definition`, builds the nginx image on the server, then deploys it.

Because this is a static site, the Docker build is fast and needs very little RAM (~256 MB).

## Deploy checklist

1. Set `CONFIG.SCRIPT_URL` and `CONFIG.SECRET` in [`app.js`](../app.js)
2. Merge to `main`, then run the CLI deploy in [Deploy now](#deploy-now-cli-the-path-used-today) (or, once the secrets exist, run the workflow from **Actions**)
3. Open the app URL and submit a test reading (the gate is off; if `PASSWORD_REQUIRED` is turned on, the password is `Eddie`)

After each event, commit the new CSV + manifest updates to `main` and deploy again. Until push deploys are back on, a push alone does not update the live site.

## Troubleshooting

### 502 Bad Gateway on the app URL

The app has no deployed image yet, or its **Container HTTP port** is not `80`. Deploy with the CLI above, then check the port under App → HTTP Settings.

### Default "Welcome to nginx!" page

The image was built from a Dockerfile that copies the site somewhere other than `/usr/share/nginx/html`. The current `Dockerfile` sets `WORKDIR /usr/share/nginx/html` before copying; keep it.

### 404 "Nothing here yet" on deploy

The app name in `CAPROVER_APP_NAME` **does not exist** on your CapRover server.

**Fix (pick one):**

1. **Manual:** CapRover dashboard → Apps → Create New App → name it exactly like `CAPROVER_APP_NAME` → Deployment → Enable App Token → update GitHub secrets.
2. **Automatic:** Add GitHub secret `CAPROVER_PASSWORD`. The workflow will create the app on first run, then deploy.

### Self-signed HTTPS

The workflow calls the CapRover API with `curl -k`, so self-signed captain certificates are accepted. Enable Let's Encrypt in CapRover for production.

### Wrong server URL

| Wrong (`CAPROVER_SERVER`) | Right |
|---------------------------|-------|
| `https://stnf-radar.apps.example.com` | `https://captain.apps.example.com` |
| Your app's public URL | CapRover dashboard URL |

Your volunteers use the **app** URL; GitHub Actions uses the **captain** URL.

### Site loads but submissions fail

CapRover hosting only serves static files. Google Sheet submission still depends on Apps Script — see [README.md](../README.md) troubleshooting.

## Local Docker smoke test

```bash
docker build -t stnf-radar .
docker run --rm -p 8080:80 stnf-radar
# Open http://localhost:8080
```
