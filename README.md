# cytube-cli

Terminal chat client for [cytu.be](https://cytu.be) rooms, written in [Blood](https://blood-lang.org). Connects over Engine.IO / Socket.IO v4 WebSockets, prints chat with deterministic colored usernames, and compiles to a single small native binary with no runtime dependencies.

> **Security notice:** Blood is an early pre-alpha language, and `cytube-cli` currently uses `tls.Unaudited` (pure-Blood, unaudited TLS 1.3) so it builds with zero C FFI dependencies. **Logins go over unaudited TLS — do not use this client with a password you care about.** It is best suited for read-only browsing, experiments, and throwaway accounts.

![screenshot](static/screenshot.png)

## Install & Build

Requires [Blood](https://blood-lang.org) (`0.0.30`) plus `clang` and `lld`:

```bash
# Install Blood 0.0.30 (Linux / macOS)
curl -fsSL https://blood-lang.org/install.sh | sh -s -- --version 0.0.30

# Clone and build
git clone https://github.com/vacuumboots/cytube-cli.git
cd cytube-cli
blood test
blood build cytube_cli.main --release -o ./cytube-chat
```

## Docker

A multi-stage, non-root image (uid `1000`) is published to GitHub Container Registry:

```bash
docker run --rm -it ghcr.io/vacuumboots/cytube-cli:latest 420Grindhouse
# Or as a read-only chat logger:
docker run --rm -v "$PWD/logs:/logs" ghcr.io/vacuumboots/cytube-cli:latest 420Grindhouse --log /logs/chat.log
```

## Usage

```bash
./cytube-chat 420Grindhouse                          # guest (read-only)
./cytube-chat 420Grindhouse --login myname           # prompts for password (hidden)
./cytube-chat 420Grindhouse --login myname --require-auth

# Display & alerts
./cytube-chat 420Grindhouse --hide-joins --hide-usercount --no-motd
./cytube-chat 420Grindhouse --notify                 # desktop alert on @mention (bell fallback)
./cytube-chat 420Grindhouse --bell                   # terminal bell on @mention

# Logging & reconnects
./cytube-chat 420Grindhouse --log chat.log           # append plain-text log to a file
./cytube-chat 420Grindhouse --save-history           # save per-channel history in ~/.local/share/cytube-cli/
./cytube-chat 420Grindhouse --max-retries 10         # 0 for unlimited reconnect attempts
./cytube-chat --version
```

## Authentication

Credentials are resolved in this order:

1. `--login` CLI flag (prompts for a hidden password on TTY if no password is set)
2. `CYTUBE_USERNAME` / `CYTUBE_PASSWORD` environment variables (exported or in `.env`)
3. `~/.cytube_creds` file (username on line 1, password on line 2 — keep it `chmod 600`; `cytube-cli` warns if group/world permissions are open)

Avoid passing passwords on the command line (they appear in shell history and process listings). To use a `.env` file:

```bash
cp .env.example .env
chmod 600 .env
# Edit .env with your credentials
```

## Chat Commands

| Command | Action |
|---|---|
| `/help` | Show available commands |
| `/names` | List users currently in the room |
| `/now` | Show the currently playing media item |
| `/playlist` | List upcoming items in the room playlist |
| `/msg <user> <text>` | Send a private message (alias: `/pm`) |
| `/emotes` | List available room emotes |
| `/history [N]` | Show the last `N` messages from this session (default 20) |
| `/search <text>` | Case-insensitive search across history or log file |
| `/quit` | Disconnect and exit (alias: `/exit`) |

Anything else is sent as a chat message.

## How It Works

- Resolves the channel's Socket.IO backend from `/socketconfig/{channel}.json` (and re-resolves on reconnect)
- Authenticates via HTTP `/login` CSRF + `auth` cookie
- Connects directly via Engine.IO v4 / Socket.IO v4 over WebSocket
- Uses pure-Blood RFC 1321 MD5 for consistent deterministic username colors
- Supports standard chat, `/me` actions, emotes, announcements, server whispers, drink events, private messages, `@mention` highlighting, and media/playlist updates
- Auto-reconnects with exponential backoff (1s → 2s → … → 30s max) and bounded retries

## Footprint

Measured on Linux x86-64 (Blood `0.0.30` `--release`):

| Metric | Blood (`--release`) |
|---|---:|
| Binary size | **~1.8 MiB** (single ELF binary) |
| Startup (`--version`) | **< 1 ms** |
| Peak RSS (live room) | **~12 MiB** |

## Development

```bash
blood check                                          # typecheck & ownership
blood test                                           # run unit tests
blood build cytube_cli.main --release -o ./cytube-chat
```

## History

`cytube-cli` originally started as a Python (`python-socketio`) terminal client and was later ported to and rewritten in [Blood](https://blood-lang.org) as a single native binary.

## License

MIT — see [LICENSE](LICENSE)
