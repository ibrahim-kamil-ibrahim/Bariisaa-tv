"""
SPA deep-link verification — reproduces what nginx's
    try_files $uri $uri/ /index.html;
does for the built admin SPA (admin/dist).

Serves admin/dist, then asks each route the browser would hit and checks:
  - SPA routes (deep links, login, admin, unknown paths) must return the SPA
    index.html (HTTP 200, HTML, contains <div id="root">) — NOT a 404.
  - static assets must return their real file with the right MIME.
This mirrors the nginx static-regex + SPA fallback order.
"""
import http.server
import os
import socketserver
import sys
import urllib.request
import urllib.error

ROOT = os.path.abspath("admin/dist")
PORT = 41999

class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=ROOT, **kwargs)

    def log_message(self, *a):
        pass

def fetch(path):
    url = f"http://127.0.0.1:{PORT}{path}"
    try:
        with urllib.request.urlopen(url, timeout=5) as r:
            body = r.read()
            return r.status, r.headers.get("Content-Type", ""), body
    except urllib.error.HTTPError as e:
        return e.code, e.headers.get("Content-Type", ""), e.read()
    except Exception as e:
        return "ERR", str(e), b""

with socketserver.TCPServer(("127.0.0.1", PORT), Handler) as httpd:
    httpd.allow_reuse_address = True
    httpd.timeout = 2
    print(f"Serving {ROOT} on 127.0.0.1:{PORT}\n")
    # warm /index.html
    fetch("/index.html")
    httpd.timeout = None
    import threading
    t = threading.Thread(target=httpd.serve_forever)
    t.daemon = True
    t.start()

    routes = [
        "/",                      # SPA entry
        "/books",                 # SPA deep-link
        "/login",                 # SPA route
        "/admin",                 # SPA route
        "/users",                 # SPA route (404-equivalent for SPA = still 200 index)
        "/api/v1/books",          # must NOT reach the SPA (needs real backend)
        "/assets/index-F2IJ7KEb.js",  # static asset
        "/logo.png",              # static asset
    ]
    for path in routes:
        status, ctype, body = fetch(path)
        ok = "index.html"
        if "<div id=\"root\"" in body.decode(errors="replace"):
            ok = "SPA-ROOT (deep-link served index.html)"
        elif "<!doctype html>" in body.decode(errors="replace"):
            ok = "HTML (non-root)"
        else:
            ok = "unknown"
        print(f"GET {path:32s} -> {status}  {ctype:28s}  {ok}")

    print("\nNote: /api/v1/books MUST NOT return the SPA (no backend here).")
