#!/usr/bin/env bash
#
# Deploy 5e HP Forge to Cloudflare.
#
# Two deployment targets are supported — Pages is now the DEFAULT:
#
#   * Pages (default)   — native .html serving at 200, automatic 404.html,
#                         honours _headers / _redirects out of the box.
#                         wrangler auto-ignores the Workers-only wrangler.toml
#                         during pages deploys (it prints a warning; verified
#                         on wrangler 4.171.0 — do NOT add --config, Pages
#                         does not support custom config paths).
#   * Workers           — uses wrangler.toml with the [assets] block.
#
# If dnd-hp-calculator.pages.dev is already taken (pages.dev subdomains are
# global, first come first served), pick another project name:
#
#   PAGES_PROJECT_NAME=5e-hp-forge ./deploy.sh pages
#
# To switch the default target, edit DEFAULT_TARGET below.

set -euo pipefail

DEFAULT_TARGET="pages"
TARGET="${1:-$DEFAULT_TARGET}"
PAGES_PROJECT_NAME="${PAGES_PROJECT_NAME:-dnd-hp-calculator}"

case "$TARGET" in
  pages|page)
    echo "→ Deploying to Cloudflare Pages..."
    # Create the Pages project if it doesn't exist yet (harmless if it does).
    npx wrangler pages project create "$PAGES_PROJECT_NAME" --production-branch=main >/dev/null 2>&1 || true
    npx wrangler pages deploy . --project-name="$PAGES_PROJECT_NAME" --branch=main
    echo ""
    echo "✓ Deployed. Verify at:"
    echo "  https://$PAGES_PROJECT_NAME.pages.dev"
    echo "  https://5ehpcalculators.online        (after domain migration — see DEPLOYMENT_CHECKLIST.md)"
    ;;
  workers|worker)
    echo "→ Deploying to Cloudflare Workers (wrangler.toml)..."
    npx wrangler deploy
    echo ""
    echo "✓ Deployed. Verify at:"
    echo "  https://dnd-hp-calculator.fat90daniel.workers.dev"
    echo "  https://5ehpcalculators.online        (after DEPLOYMENT_CHECKLIST.md)"
    ;;
  *)
    echo "Usage: ./deploy.sh [pages|workers]"
    echo "  pages (default)   — deploy via wrangler pages deploy"
    echo "  workers           — deploy via wrangler deploy (uses wrangler.toml)"
    exit 1
    ;;
esac
