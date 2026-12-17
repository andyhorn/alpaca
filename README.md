# Alpaca

A manager for [LM Studio](https://lmstudio.ai) servers, built with Flutter for iOS. It lists, loads and unloads models and downloads new ones from Hugging Face.

## Status

- **Models** — list, load with a context length, unload, browse the Hugging Face catalog, and download
- **Servers** — add, edit, delete, switch the active server, and test the connection

Plans live in [`docs/alignment/`](docs/alignment) and [`docs/plan/`](docs/plan), and architecture decisions in [`docs/adr/`](docs/adr). See [`CONTRIBUTING.md`](CONTRIBUTING.md) for PR title and release conventions.

## Structure

Feature-First Clean Architecture (FFCA):

```
alpaca/
├── apps/alpaca_app/      # Flutter app: entrypoint, routing, DI, iOS shell
├── features/
│   ├── models/           # models_domain, models_data, models_presentation
│   └── servers/          # servers_domain, servers_data, servers_presentation
├── shared/
│   ├── lm_studio_client/ # LM Studio HTTP client (DTOs, errors)
│   ├── hugging_face_client/ # Hugging Face Hub search client
│   ├── ui_kit/           # Shared UI components
│   └── utils/            # Utility functions
└── scripts/verify.sh     # Analyze + test every package
```

Dependencies point one way: `apps → features → shared`.

## Run

```bash
cd apps/alpaca_app
flutter pub get
flutter run               # on a connected iPhone
```

Start the LM Studio server on a Mac or PC on the same network as the iPhone,
then open **Servers** in the app and add its address. A bare host such as
`bigmac.local` or `192.168.1.20` works: the app assumes `http://` and port
1234, so it saves `http://bigmac.local:1234`. Use the host's LAN name or IP,
because a `localhost` address points at the iPhone itself. If LM Studio's
Require Authentication is on, add its API token on the server (Add or Edit).

## Verify

```bash
./scripts/verify.sh
```

This runs `flutter analyze` and `flutter test` in the workspace root and in
every package.
