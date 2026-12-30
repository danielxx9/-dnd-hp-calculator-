# Deployment Checklist — 5e HP Forge

Three things cannot be fixed in code; they need to be done in the Cloudflare dashboard. Complete them in this order. All three are free on Cloudflare's free tier.

> **Both Workers and Pages are equally valid for this site.** The repo ships with two config files:
> - `wrangler.toml` — for Cloudflare Workers (Static Assets binding)
> - `wrangler.pages.toml` — for Cloudflare Pages
>
> **Pages is now the default deploy target** (`./deploy.sh` with no argument, and the GitHub
> Action, both deploy to Pages). The custom-domain, email-routing, and DNS steps below are
> identical for both.

---

## Switching from Workers to Pages (one-time migration, ~10 minutes)

Yes — the live site can move from the Worker to Pages. The repo already ships everything
Pages needs (`_headers`, `_redirects`, `404.html`), and Pages handles **natively** the two
things that had to be configured on Workers:

| Concern | Workers (what we configured) | Pages (native behaviour) |
|---|---|---|
| `.html` URLs served at 200, no 307 redirect | `html_handling = "none"` in wrangler.toml | automatic |
| Unknown paths → custom 404 page with HTTP 404 | `not_found_handling = "404-page"` | automatic |
| Security headers | `_headers` file | `_headers` file (same) |
| Cache rules | `_headers` file | `_headers` file (same) |

Nothing in the HTML/CSS/JS changes.

### 1. Deploy to Pages and verify

```bash
cd dnd-hp-calculator
npx wrangler login          # once — opens the browser
./deploy.sh pages           # creates the project (if needed) + uploads the whole site
```

- Wrangler will print a warning that it is **ignoring wrangler.toml** — that is expected
  and harmless (that file is only used by `./deploy.sh workers`).
- If `dnd-hp-calculator.pages.dev` turns out to be taken (pages.dev subdomains are global,
  first come first served), use another project name:
  `PAGES_PROJECT_NAME=5e-hp-forge ./deploy.sh pages`
- This deploy ships **all pending fixes** (donate links → `/fat90daniel`, etc.), because it
  uploads the current local files — the live Worker is still running the previous build.

Verify on the pages.dev URL before touching the domain:

```bash
curl -sI https://dnd-hp-calculator.pages.dev/about.html | head -1
# Expected: HTTP/2 200   (.html served directly — Pages does this natively)

curl -s https://dnd-hp-calculator.pages.dev/no-such-page | grep -oE '<title>[^<]+</title>'
# Expected: the custom 404 page title

curl -sI https://dnd-hp-calculator.pages.dev/assets/og-image.png | grep -ci cache-control
# Expected: 1   (single Cache-Control, no duplicates)
```

### 2. Move `5ehpcalculators.online` to the Pages project

A hostname can only point to one project at a time, so **remove it from the Worker first**
(the site is unreachable for roughly a minute — do the two steps back-to-back):

1. **Workers & Pages → dnd-hp-calculator (the Worker) → Settings → Domains & Routes →
   `5ehpcalculators.online` → Remove.**
2. **Workers & Pages → dnd-hp-calculator (the Pages project) → Custom domains → Set up a
   custom domain → `5ehpcalculators.online` → Activate.** Cloudflare recreates the DNS
   record and re-issues the TLS certificate automatically (1–5 minutes — the zone already
   has Universal SSL, so nothing to configure).
3. Once `https://5ehpcalculators.online` serves the site again, delete the old Worker:
   **Workers & Pages → dnd-hp-calculator → Settings → Delete**. (Optional, but keeps the
   dashboard clean and avoids two competing deploy targets.)

### 3. Re-check the zone settings (unchanged by the migration)

These are zone-level settings and are still pending from the last audit:

- **SSL/TLS → Edge Certificates → Always Use HTTPS → ON**
- Same page → **HSTS → Enable** (`max-age=31536000`, includeSubDomains, no preload)
- **Rules → Redirect Rules**: 301 `www.5ehpcalculators.online/*` → `https://5ehpcalculators.online/$1`
- **Email → Email Routing** for `daniel@5ehpcalculators.online` (the address still bounces
  until MX records are added)

### 4. Future deploys

`./deploy.sh` now defaults to Pages. Alternatively, connect the GitHub repo in the Pages
project for auto-deploy on push — if you do that, disable the
`.github/workflows/deploy.yml` Action so the two don't deploy over each other.

---

## Step 1 — Move `5ehpcalculators.online` DNS to Cloudflare

Right now the domain is parked on Hostinger and serves Hostinger's "Parked Domain" page for every URL. Until this is fixed, every canonical URL, every `og:url`, every sitemap entry, every OG image URL, and the `mailto:daniel@5ehpcalculators.online` link point to a parking page — Google will index the parking page instead of the real site.

1. Sign in to the registrar where you bought `5ehpcalculators.online` (Hostinger, Namecheap, GoDaddy, etc.).
2. Replace the current nameservers with the two Cloudflare-assigned nameservers for your zone. You'll find them in **Cloudflare dashboard → Add a Site → 5ehpcalculators.online → Overview → Nameservers**.
3. Wait for DNS propagation (usually 5–30 minutes; can take up to 24 hours on slow registrars). You can check progress with `dig NS 5ehpcalculators.online +short` — when the output lists `*.ns.cloudflare.com`, you're done.

---

## Step 2 — Add `5ehpcalculators.online` as a Custom Domain

This makes `https://5ehpcalculators.online/` serve your site directly (instead of the Hostinger parking page). Cloudflare issues the SSL cert automatically.

### If you deployed on Workers (`wrangler deploy`)

1. Go to **Workers & Pages → dnd-hp-calculator → Settings → Domains & Routes → Add → Custom Domain**.
2. Enter `5ehpcalculators.online`. Cloudflare will create the necessary DNS record and request a TLS certificate.
3. (Optional) Repeat with `www.5ehpcalculators.online`. Cloudflare's "Always Use HTTPS" + "Redirect www to root" page rules can funnel `www` traffic to the root.

### If you deployed on Pages (`wrangler pages deploy`)

1. Go to **Workers & Pages → dnd-hp-calculator (Pages project) → Custom domains → Set up a custom domain**.
2. Enter `5ehpcalculators.online`. Cloudflare will create the necessary DNS record and request a TLS certificate.
3. (Optional) Repeat with `www.5ehpcalculators.online`.

In both cases, wait for the certificate to issue (1–5 minutes; status will change from *Initializing* to *Active*).

Verify with:
```bash
curl -s https://5ehpcalculators.online/ | grep -oE '<title>[^<]+</title>'
# Expected: <title>D&amp;D 5e HP Calculator &amp; Monster Builder — Ultimate Edition</title>
```

Once this works, the canonical/og/sitemap URLs that already point at `5ehpcalculators.online` will resolve correctly with **no further code changes needed**.

---

## Step 3 — Enable Cloudflare Email Routing for `daniel@5ehpcalculators.online`

The About, Privacy and Terms pages advertise `daniel@5ehpcalculators.online` as the contact address. Right now that address bounces because no mail routing is configured.

1. In the Cloudflare dashboard go to **Email → Email Routing → Routes**.
2. Cloudflare will detect that the necessary MX and SPF records are missing and offer to add them automatically. Accept.
3. Under **Routes → Create address**, enter:
   - **Custom address:** `daniel@5ehpcalculators.online`
   - **Send to:** your real inbox (e.g. your Gmail, Outlook, or other personal address).
4. Cloudflare will send a verification email to the destination address. Click the link to confirm.
5. Test by sending mail to `daniel@5ehpcalculators.online` from an external address — it should arrive in your real inbox within a minute.

---

## Step 4 — Register the `fat90daniel` accounts (if you haven't already)

The donate and contact links now point at:

- `https://buymeacoffee.com/fat90daniel`
- `https://ko-fi.com/fat90daniel`
- `https://github.com/sponsors/fat90daniel`
- `https://paypal.me/fat90daniel`
- `https://github.com/fat90daniel/dnd-hp-calculator/issues` (also used on the About page)

For these to work, you need:

1. A **Buy Me a Coffee** account with the username `fat90daniel` (create at buymeacoffee.com — username is set on first signup, hard to change later).
2. A **Ko-fi** account with the same username (create at ko-fi.com — also hard to change later).
3. A **PayPal.me** link with the slug `fat90daniel` (set in PayPal → Settings → PayPal.me).
4. A **GitHub** account `fat90daniel` and a public repo named `dnd-hp-calculator` under it (this is where users will file issues). Push the site source to that repo, then enable GitHub Sponsors on the same account.

If any of these usernames is already taken on the platform, pick a different unique slug, then update `donate.html` and `about.html` accordingly and redeploy.

---

## Step 5 — Redeploy

After cloning the updated repo locally (or pushing to GitHub and letting the GitHub Action run):

```bash
# Pages (default — matches the new deployment)
./deploy.sh pages
# or: npx wrangler pages deploy . --project-name=dnd-hp-calculator --branch=main

# Workers (alternative — still supported)
./deploy.sh workers
# or: npx wrangler deploy
```

You should see output like:
```
Deployed dnd-hp-calculator (X.XX sec)
  https://dnd-hp-calculator.pages.dev                    ← Pages
  # OR
  https://dnd-hp-calculator.fat90daniel.workers.dev      ← Workers
  https://5ehpcalculators.online                         ← after Step 2
```

---

## Verification — what to check after all five steps

```bash
# 1. Canonical domain serves the real site (not Hostinger parking page)
curl -s https://5ehpcalculators.online/ | grep -oE '<title>[^<]+</title>'
# Expected: <title>D&amp;D 5e HP Calculator &amp; Monster Builder — Ultimate Edition</title>

# 2. .html URLs return 200 directly (no 307 redirect on either target)
curl -sI https://5ehpcalculators.online/about.html | head -1
# Expected: HTTP/2 200

# 3. Unknown paths return the custom 404 page (not an empty body)
curl -s https://5ehpcalculators.online/no-such-page | grep -oE '<title>[^<]+</title>'
# Expected: <title>Critical Miss — 404 | 5e HP Forge</title>  (or whatever your 404 title is)

# 4. OG image loads from the canonical domain
curl -sI https://5ehpcalculators.online/assets/og-image.png | head -3
# Expected: HTTP/2 200 + content-type: image/png + single Cache-Control line

# 5. Email works — send a test message to daniel@5ehpcalculators.online from an external address

# 6. Donate links resolve to your real accounts
curl -sI https://github.com/fat90daniel/dnd-hp-calculator/issues | head -1
# Expected: HTTP/2 200  (after you create the repo in Step 4)
```

If all six checks pass, the site is production-ready.


## Build note — Internal linking update (2026-12-30, Phase 7)

Added on top of the 12-29 mobile/CTA package, before deployment:

1. **Visible breadcrumbs** on 29 pages that lacked them (all tool landing pages,
   suite hubs, guide articles, FAQ, changelog, tools/guides hubs). Trails follow
   the site hierarchy: Home > Tools > Suite > Tool, Home > Guides > Guide.
   Intentionally skipped: index, 404, privacy, terms, donate.
2. **BreadcrumbList JSON-LD** on the same 29 pages **plus** 10 pages that had
   visible breadcrumbs but no schema (6 blog posts, blog hub, about, glossary,
   bestiary). Schema coverage is now 82/87 pages = every page with visible
   breadcrumbs. All JSON-LD validated as parseable.
3. **Custom "Related" sections** on 13 pages, with per-page tailored links and
   varied, descriptive anchor text (no repeated "HP Calculator" anchors):
   6 HP-cluster pages (hit-dice, hp-by-class, hp-by-level, constitution-hp,
   tough-feat-hp, multiclass-hp-calculator), 6 blog posts (posts now link to
   tool/guide money pages, not just each other), and FAQ.
4. All links are real `<a href>` elements (no JS-only links), extensionless
   URL form matching canonical + sitemap (no redirect hops).

Post-change QA: 3,742 internal hrefs checked — 0 unresolved; 0 JSON-LD parse
errors; qa_full_sweep passes (3 known false positives on the site's own
mailto contact address); no mobile/desktop layout regressions.
