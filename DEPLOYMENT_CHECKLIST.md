# Deployment Checklist — 5e HP Forge

Three things cannot be fixed in code; they need to be done in the Cloudflare dashboard. Complete them in this order. All three are free on Cloudflare's free tier.

> **Both Workers and Pages are equally valid for this site.** The repo ships with two config files:
> - `wrangler.toml` — for Cloudflare Workers (Static Assets binding)
> - `wrangler.pages.toml` — for Cloudflare Pages
>
> Pick whichever you already have set up. The custom-domain, email-routing, and DNS steps below are identical for both.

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
# Workers (default — matches current deployment)
./deploy.sh workers
# or: npx wrangler deploy

# Pages (alternative — equally valid)
./deploy.sh pages
# or: npx wrangler pages deploy . --project-name=dnd-hp-calculator --branch=main
```

You should see output like:
```
Deployed dnd-hp-calculator (X.XX sec)
  https://dnd-hp-calculator.fat90daniel.workers.dev      ← Workers
  # OR
  https://dnd-hp-calculator.pages.dev                    ← Pages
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

