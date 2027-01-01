# cytube-cli (Blood experimental port)

An experimental port of `cytube-cli` to [Blood](https://blood-lang.org) (tested on Blood `0.0.30`), living alongside the existing Python client.

> **Security notice:** Blood is pre-alpha and this port currently wires `tls.Unaudited` (pure-Blood, unaudited TLS 1.3) so it builds with zero C FFI dependencies. **Do not use this port with a password you care about.** It is meant for read-only browsing, experiments, and testing. (Blood also ships an FFI-backed `tls.awslc` package, which is still early.)

## What is ported

- **Channel server resolution** (`server.blood`): validates channel names, fetches `/socketconfig/{channel}.json`, picks the best backend (preferring `secure: true`, then non-`ipv6Only`), and maps it to an Engine.IO v4 WebSocket URL.
- **Engine.IO v4 / Socket.IO v4 over WebSocket** (`protocol.blood`, `client.blood`): built on Blood's `http.WsConn`. Handles `0` (open), `40` (connect), `42["joinChannel", ...]`, `2`/`3` (ping/pong), `chatMsg`, `login`, `usercount`, `addUser`, `userLeave`, `setMotd`, `setUserList`/`userlist`, `kick`, and `needPassword`.
- **Colors & formatting** (`colors.blood`): pure-Blood RFC 1321 MD5 so deterministic username colors match the Python client's `hashlib.md5` colors, ANSI `META_FMT` styles (`action`, `emote`, `announcement`, `server-whisper`, `drink`, `server-message`), local `HH:MM` timestamps, HTML tag/entity stripping, and ANSI/control stripping.
- **Auth & credentials** (`auth.blood`): `.env` and `~/.cytube_creds` parsing, exact credential priority (`CLI > env > .env > ~/.cytube_creds`), and HTTP `/login` CSRF + `Set-Cookie: auth=...` flow.
- **CLI & interactive loop** (`main.blood`, `client.blood`): matching flags (`--server`, `--login`, `--password`, `--hide-joins`, `--hide-usercount`, `--no-motd`, `--log`, `--version`, `--help`), commands (`/help`, `/names`, `/login`, `/quit`, `/exit`), plain-text `--log` output, and exponential-backoff auto-reconnect (1s → 30s max).

## What differs from Python

- **WebSocket-only transport:** connects directly via Engine.IO v4 WebSocket (`transport=websocket`) with no HTTP long-polling fallback. (Live `cytu.be` backends support EIO v4 WebSocket directly.)
- **Line-buffered stdin instead of raw-mode prompt redraw:** reads stdin on a scoped background task (`std.tasks` + `std.sync.Channel`) rather than putting the terminal in raw mode and redrawing partial input over incoming messages.
- **Unaudited TLS:** uses `tls.Unaudited`, as noted above.

## Build & run

Requires [Blood](https://blood-lang.org) (`0.0.30`) and Clang 16+ / `lld`:

```bash
cd blood
blood test
blood build cytube_cli.main --release -o ./cytube-chat

./cytube-chat 420Grindhouse                # guest (read-only)
./cytube-chat 420Grindhouse --hide-joins --no-motd
./cytube-chat --help
```

## Benchmarks vs Python

Measured on Linux x86-64 (Blood `0.0.30` `--release` vs Python 3.13 with `requirements.txt` in a venv):

| Metric | Blood (`--release`) | Python (`cytube-cli`) | Difference |
|---|---:|---:|---|
| Artifact size | **1.81 MiB** (single ELF binary) | 15.31 MiB (venv deps only, excl. Python) | ~8.5× smaller |
| Startup `--version` (20-run avg) | **0.70 ms** (min 0.55 ms) | 159.95 ms (min 150.31 ms) | ~227× faster |
| Startup `--help` (20-run avg) | **0.62 ms** (min 0.44 ms) | 160.86 ms (min 149.53 ms) | ~257× faster |
| Peak RSS (4s live read-only room) | **11.82 MiB** | 39.79 MiB | ~3.4× less RAM |

## Blood 0.0.30 notes & pain points

- **What worked great:** `pkg/http` includes both an HTTP client and a full `WsConn` WebSocket client, `http.Client.Stub` made HTTP unit testing trivial without sockets, and `blood check` / `blood test` error messages were very clear.
- **Friction hit along the way:**
  - `WsConn.next_event(deadline)` expects a monotonic **nanosecond** timestamp (`std.sys.Clock.now() + ...`), while `WsDialConfig.connect_timeout_ms` and `WsConn.close` take milliseconds.
  - `http.Client.Live` rejects RFC 6890 / proxy-routed private IPs by default; switching to `http.ClientFetch(ClientFetchConfig { allow_http: true, allow_private_ips: true })` was needed for proxied and local/LAN servers.
  - No MD5 or regex in `std`, so RFC 1321 MD5 (~100 lines) and manual HTML/ANSI/channel scanners were written in pure Blood.
  - `let mut` was removed in 0.0.30 (locals are mutable until borrowed), `impl` is only for traits (inherent methods use `fn Type.method(...)`), and `try` on multi-error calls like `std.sys.Fs.read_text` requires an explicit `let x: Option<T> = try ...` annotation.
