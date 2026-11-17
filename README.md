# Alpaca

A cross-platform [Ollama](https://ollama.com) client built with Flutter, targeting web, iOS, and Android.

## Status

- **Model management** — in progress (domain and data layers done; UI pending)
- **Chat** — in progress (chat screen with streaming replies and a model picker)

Plans and decisions live in [`docs/alignment/`](docs/alignment). See [`CONTRIBUTING.md`](CONTRIBUTING.md) for PR title and release conventions.

## Structure

Feature-First Clean Architecture (FFCA):

```
alpaca/
├── apps/alpaca_app/      # Flutter app: entrypoint, routing, DI, platform shells
├── features/
│   ├── chat/             # chat_domain, chat_data, chat_presentation
│   ├── models/           # models_domain, models_data
│   └── servers/          # planned
├── shared/
│   ├── ollama_client/    # Ollama HTTP client (DTOs, streaming, errors)
│   ├── ui_kit/           # Shared UI components
│   └── utils/            # Utility functions
└── scripts/verify.sh     # Analyze + test every package
```

Dependencies point one way: `apps → features → shared`.

## Run

```bash
cd apps/alpaca_app
flutter pub get
flutter run -d chrome    # or an iOS/Android device
```

The app talks to `http://localhost:11434` by default (stored under the
`ollama_server_url` preference). Start Ollama with `ollama serve` first. Web
builds work against a local server because Ollama allows cross-origin requests
by default; for other origins set `OLLAMA_ORIGINS`.

Known limitation: there is no server settings screen yet, and on a physical
device `localhost` points at the device itself. Running on mobile currently
requires pre-populating `ollama_server_url` with the server's LAN address.

## Preview deployments

Every PR opened from a branch in this repo gets a Firebase Hosting preview
(the URL is posted as a PR comment and expires after 7 days). Previews are
served over `https`, and browsers block `https` pages from calling plain
`http://` servers, so a preview may be unable to reach a model server unless
that server is on `localhost` or behind https (for example a tunnel).

## Verify

```bash
./scripts/verify.sh
```

This runs `flutter analyze` and `flutter test` in the workspace root and in
every package.
