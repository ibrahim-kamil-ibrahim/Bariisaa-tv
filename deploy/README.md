# ============================================================================
# deploy/README.md — Bariisaa TV production Nginx + TLS deployment
# ============================================================================
#
# These files are the production-ready Nginx site + TLS parameters for:
#     https://bariisaa-tv.skoolific.com
#
# They are Dropped-into-Linux-only.  This Windows checkout cannot run nginx;
# the files below are what you paste onto the target Debian/Ubuntu VPS.
#
# ──────────────────────────────────────────────────────────────────────────
# 1. Install prerequisites (one-time, on the VPS)
# ──────────────────────────────────────────────────────────────────────────
#     sudo apt update
#     sudo apt install -y nginx certbot python3-certbot-nginx
#
# 2. Put the files into place (DO NOT overwrite other site configs)
# ──────────────────────────────────────────────────────────────────────────
#     sudo cp deploy/nginx/bariisaa-tv-skoolific.com.conf \
#        /etc/nginx/sites-available/bariisaa-tv-skoolific.com
#     sudo ln -sf /etc/nginx/sites-available/bariisaa-tv-skoolific.com \
#               /etc/nginx/sites-enabled/bariisaa-tv-skoolific.com
#     sudo cp deploy/nginx/snippets/ssl-params.conf \
#        /etc/nginx/snippets/ssl-params.conf
#
# 3. Apply the Let's Encrypt certificate (HTTP->HTTPS, cert + nginx reload)
# ──────────────────────────────────────────────────────────────────────────
#     sudo certbot --nginx -d bariisaa-tv.skoolific.com
#     # -> answer the prompts (email, terms, redirect)
#
# 4. Verify the configuration, then reload nginx ONLY (backend is separate)
# ──────────────────────────────────────────────────────────────────────────
#     sudo nginx -t
#     sudo systemctl reload nginx
#
# 5. Keep the certificate valid (auto-renewal runs in the background)
# ──────────────────────────────────────────────────────────────────────────
#     sudo certbot renew --dry-run
#
# ──────────────────────────────────────────────────────────────────────────
# 6. What this config does
# ──────────────────────────────────────────────────────────────────────────
#   - HTTP (port 80)  -> 301 redirect to HTTPS
#   - /api/           -> backend (Node.js @ 127.0.0.1:3000), original URI kept
#   - /health         -> backend health endpoint
#   - /                 -> Admin SPA entry (index.html); deep-link routing handled
#     client-side by <HashRouter> (see note below)
#   - static assets   -> cached 30 days, access logging off
#
# NOTE on "SPA depth links": admin/src/main.tsx uses react-router `HashRouter`
# (<HashRouter>).  Every admin navigation is encoded in the URL hash
#   /books   ->  /#/books
# so the server ALWAYS receives "/" and never a path like "/books".  The admin
# dashboard therefore routes client-side and works over nginx with no server-side
# rewrite — the nginx `try_files` fallback is a harmless safety net (catches
# non-React links / bookmarked full paths), not what the admin relies on.
# (If the admin is ever switched to BrowserRouter, that fallback becomes the
# load-bearing piece and is already configured.)
#
# ──────────────────────────────────────────────────────────────────────────
# 7. Secure-cookie note (backend)
# ──────────────────────────────────────────────────────────────────────────
# The React admin sends credentials with every call.  If the backend ever sets
# a cookie, it MUST be `Secure` (because traffic is now HTTPS through nginx)
# and nginx must forward `X-Forwarded-Proto: https` (already done above).
# The backend uses JWT in the `Authorization: Bearer` header — no cookies —
# so this is handled automatically for cookie-based auth paths.
#
# 8. Rollback
# ──────────────────────────────────────────────────────────────────────────
#   - Restore the backed-up site:
#       sudo cp /etc/nginx/sites-available/bariisaa-tv-skoolific.com.bak.* \
#              /etc/nginx/sites-available/bariisaa-tv-skoolific.com
#   - Then: sudo nginx -t && sudo systemctl reload nginx
# ============================================================================
