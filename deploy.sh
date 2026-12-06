#!/usr/bin/env bash
#
# Deploy 5e HP Forge to Cloudflare.
#
# Both deployment targets are equally valid for this static site:
#
#   * Workers (default) — uses wrangler.toml with [assets] binding
#   * Pages              — uses wrangler.pages.toml with pages_build_output_dir
#
# Pick the one that matches your Cloudflare project. To switch the default,
# either pass the target as an argument or edit the DEFAULT_TARGET line below.

set -euo pipefail

DEFAULT_TARGET="workers"
TARGET="${1:-$DEFAULT_TARGET}"

case "$TARGET" in
  workers|worker)
    echo "→ Deploying to Cloudflare Workers (wrangler.toml)..."
    npx wrangler deploy
    echo ""
    echo "✓ Deployed. Verify at:"
    echo "  https://dnd-hp-calculator.fat90daniel.workers.dev"
    echo "  https://5ehpcalculators.online        (after DEPLOYMENT_CHECKLIST.md)"
    ;;
  pages|page)
    echo "→ Deploying to Cloudflare Pages (wrangler.pages.toml)..."
    npx wrangler pages deploy . --project-name=dnd-hp-calculator --branch=main
    echo ""
    echo "✓ Deployed. Verify at:"
    echo "  https://dnd-hp-calculator.pages.dev   (project-name based)"
    echo "  https://5ehpcalculators.online        (after DEPLOYMENT_CHECKLIST.md)"
    ;;
  *)
    echo "Usage: ./deploy.sh [workers|pages]"
    echo "  workers (default) — deploy via wrangler deploy  (uses wrangler.toml)"
    echo "  pages             — deploy via wrangler pages deploy  (uses wrangler.pages.toml)"
    exit 1
    ;;
esac
