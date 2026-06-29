# machin-hook

A self-hostable **webhook relay + live inspector** in a single ~80 kB binary.
Capture any HTTP request, watch it land **live** in your browser, inspect the
headers and body, **replay** it to any URL, or **forward** it to your local app —
like [webhook.site](https://webhook.site) + [smee.io](https://smee.io), minus the
Node, the Docker stack, and the hosted third party you have to trust with your
payloads.

![machin-hook inspector](screenshot.png)

Built in [machin](https://github.com/javimosch/machin) (MFL) — ~330 lines, pure
MFL, no Node, no framework, no ORM. `machweb` for HTTP + Server-Sent Events,
SQLite for storage, the native HTTP client for replay/forward.

## What it does

- **Capture** — point any webhook at `https://your-host/hook/<id>`. Every request
  (any method, any path under it) is stored: method, full path, query, headers,
  body, source IP, timestamp.
- **Inspect, live** — open the bin in your browser and watch requests stream in
  the instant they arrive (Server-Sent Events). Color-coded methods, a headers
  table, pretty-printed JSON bodies.
- **Replay** — re-send any captured request to a URL of your choice (debug a
  handler without waiting for the provider to fire again).
- **Forward** — set a forward target and every incoming hook is relayed to it,
  e.g. `http://localhost:3000` — develop against real webhooks on your laptop
  (the smee.io use case), self-hosted.

No accounts, no sign-up: a bin is an **unguessable URL** (a capability), the same
model as webhook.site.

## Quickstart

```bash
# build (needs machin + a C compiler)
git clone https://github.com/javimosch/machin-hook && cd machin-hook
./build.sh
PORT=8080 ./machin-hook
# open http://localhost:8080 -> "Create a webhook URL" -> send requests to it
```

Try it:

```bash
curl -X POST http://localhost:8080/hook/<id> \
  -H 'Content-Type: application/json' \
  -d '{"event":"payment.succeeded","amount":4200}'
# watch it appear in the browser instantly
```

## Deploy (the whole point)

It's one small binary that links only standard libraries (`libssl`, `libsqlite3`,
`libc`) present on any Linux box — so deploying is `scp` + a service file, no
runtime to install, no `node_modules`, no image to pull:

```bash
scp machin-hook user@your-vps:/usr/local/bin/
```

```ini
# /etc/systemd/system/machin-hook.service
[Unit]
Description=machin-hook
After=network.target
[Service]
ExecStart=/usr/local/bin/machin-hook
Environment=PORT=8080
WorkingDirectory=/var/lib/machin-hook
Restart=always
[Install]
WantedBy=multi-user.target
```

```bash
sudo mkdir -p /var/lib/machin-hook
sudo systemctl enable --now machin-hook
```

Put it behind nginx/Caddy/Cloudflare for TLS (see the
[machin deploy guide](https://github.com/javimosch/machin/blob/main/skills/machin-deploy/SKILL.md)).
Prefer a container? `./build.sh && docker build -t machin-hook .` — a slim image
(the binary on `debian:stable-slim` with the two runtime libs), a fraction of a
Node/Express webhook tool's footprint.

## Configuration

| env | default | meaning |
|---|---|---|
| `PORT` | `8080` | listen port |

State lives in `hook.db` (SQLite, in the working directory).

## How it's built

machin-hook is a dogfood of [machin](https://github.com/javimosch/machin) — proof
the language composes into a real, deployable web app:

- **`framework/machweb.src`** — the HTTP server + router, and crucially `sse(fn)`
  for the live inspector stream.
- **`app.src`** — capture, the JSON API, replay/forward (`http_request`), routing.
- **`ui.src`** — the landing + inspector pages: plain HTML + vanilla JS served as
  strings, no build step. Captured payloads render via `textContent` (no XSS).
- **SQLite builtins** for storage; `to_hex(rand_bytes(...))` for bin ids.

The live stream uses no extra machinery: the SSE handler polls SQLite and pushes
new rows, and stops the instant the browser disconnects.

## Limitations (honest)

- Bodies are stored as **text** — a payload containing a NUL byte truncates there.
  Fine for the JSON/form webhooks that are ~everything; binary uploads aren't the
  target.
- One shared SQLite connection (WAL + busy-timeout) — ample for a personal/team
  inspector; for heavy ingest, pool it.
- No retention policy yet (use **Clear**, or `rm hook.db`); no per-bin auth beyond
  the unguessable URL — front it with your proxy's auth if you need more.

## License

MIT — Javier Leandro Arancibia. Built with [machin](https://github.com/javimosch/machin).
