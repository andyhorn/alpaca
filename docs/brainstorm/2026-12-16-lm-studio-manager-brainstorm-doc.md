---
date: 2026-12-16
topic: lm-studio-manager
---

# Alpaca as a Remote LM Studio Manager

## What We're Building

Alpaca stops being a chat harness. It becomes an iPhone app for managing LM Studio servers on the local network. It targets LM Studio only. Ollama support, the whole chat feature and the web build are removed.

The app covers two layers:

1. **What LM Studio's REST API allows.** Server reachability, loaded instances and their load config, downloaded models, loading with a chosen config, unloading, Hugging Face catalog search and downloads, and bearer-token auth.
2. **What a host-side companion adds.** A small process on the LM Studio machine for things the REST API cannot do: logs, model deletion, and runtime and hardware information. Basic server health stays on the REST side, as reachability.

## Decisions (2026-12-16)

- **Platform:** iPhone only. The app is installed directly from Xcode under the user's paid developer account. The web build, `firebase.json`, Firebase Hosting, and the deploy and PR-preview CI workflows are removed. This supersedes the earlier web-only decision recorded in `docs/plan/2026-11-12-feat-chat-slash-commands-plan.md:286` ("The app ships as web only").
- **Android:** remove the `android/` shell (decided 2026-12-17).
- **Name:** keep "Alpaca" (decided 2026-12-17).
- **Discovery:** remove subnet discovery. Adding a server targets LM Studio defaults (decided 2026-12-17). A typed host with no scheme gets `http://`, and an `http` address with no port gets `:1234`. `localhost` is not a usable default on an iPhone.
- **Scope:** REST panel plus a host companion.
- **Chat:** delete entirely. That covers `features/chat/*` (domain, data and presentation), the chat tools (`web_search`, `web_fetch`, datetime, calculator, units), slash commands, the `/status` dialog, system prompts (these live outside `features/chat`: `ServerProfile.prompts`, `SystemPromptConfiguration` and its get/update use cases in `servers_domain`, the system prompt settings dialog and bloc in `servers_presentation`, and `apps/alpaca_app/lib/src/system_prompt_resolver.dart`), and the Settings screen's web search and proxy editors. Outside the chat packages themselves, only `apps/alpaca_app` depends on them (checked with grep on the pubspecs, 2026-12-16).
- **Ollama:** remove `shared/ollama_client`, `BackendType`, `backend_selector.dart`, and the backend `switch` in `AppDependencies.create`. Also remove the `ModelCapabilities` flags that exist only to tell the backends apart, and the Ollama branch of `pullFromHuggingFace`.
- **Stored Ollama profiles:** drop them when profiles are read. Do not convert them. Never call `SharedPreferences.clear()`: see `lore/gotchas/chat-persistence.md`. Once chat is gone the chat keys are orphaned, so delete them by name, not with a blanket clear.
- **Auth:** include a per-server LM Studio API token (`Authorization: Bearer`). This is the old Stage 4 of `docs/alignment/2026-11-06-feat-lm-studio-support.md`. On iOS the token can live in the Keychain rather than SharedPreferences.

## Constraints Found

### The LM Studio REST surface is narrow

From lmstudio.ai/docs/developer, fetched 2026-12-16. The native v1 API has six endpoints:

| Endpoint | Use |
|---|---|
| `GET /api/v1/models` | Lists models: key, display name, architecture, quantization, size, `max_context_length`, format, capabilities, and `loaded_instances[].config` |
| `POST /api/v1/models/load` | Loads with `context_length`, `eval_batch_size`, `flash_attention`, `num_experts`, `offload_kv_cache_to_gpu` and `echo_load_config` |
| `POST /api/v1/models/unload` | Unloads one instance by `instance_id` |
| `POST /api/v1/models/download` | Starts a download job |
| `GET /api/v1/models/download/status/:job_id` | Reports a download job |
| `POST /api/v1/chat` | Stateful chat. Out of scope now. |

The docs do not list any of these, so the REST panel cannot offer them:

- deleting a downloaded model
- GPU, RAM or hardware stats
- logs
- server settings (port, CORS, JIT loading, auto-unload)
- runtime or engine selection
- server start or stop
- a GPU layer-offload or TTL parameter on load (TTL is documented only as a top-level field on inference requests and as `lms load --ttl`)

"Downloaded but not loaded" means an empty `loaded_instances`. The v1 list has no explicit state field; the v0 list has one.

### The `lms` CLI reaches a remote server for some commands only

From lmstudio.ai/docs/cli, fetched 2026-12-16:

- **Remote-capable.** `lms load`, `lms unload`, `lms ps` and `lms ls` document a `--host` flag for connecting to a remote LM Studio instance (cli/local-models/load, /ps and /ls). `lms load` also takes `--gpu`, `--ttl` and `--context-length`. `--gpu` and `--ttl` are not parameters of the REST load endpoint.
- **Local only.** `lms log stream` has no `--host` flag (cli/serve/log-stream).
- **Missing.** The CLI index lists no delete command (such as `lms rm`) and no hardware-stats command. So the companion may need to remove model files from disk itself (unconfirmed).

`lms --host` appears to talk to the server over something other than the six REST endpoints. That is inferred from `--gpu` and `--ttl` working remotely when REST load has neither. That is presumably the SDK's WebSocket protocol (unconfirmed), which is not documented for third-party clients. If a Dart client could speak it, the app might get GPU offload and TTL on load without the companion. That would mean depending on an undocumented protocol.

### iOS and plain-HTTP LAN traffic

The user's server is reached over plain `http` (`http://bigmac.local:1234`). A native app has no CORS and no mixed-content blocking. Today `apps/alpaca_app/ios/Runner/Info.plist` has no `NSAppTransportSecurity` entry and no `NSLocalNetworkUsageDescription` (checked 2026-12-16).

- **Local Network permission is the likely gate.** iOS 14 and later ask the user before an app talks to LAN hosts, and the prompt text comes from `NSLocalNetworkUsageDescription` (unconfirmed against current Apple docs). Discovery over Bonjour may also need `NSBonjourServices` (unconfirmed).
- **Whether App Transport Security applies is unconfirmed.** Apple's `NSAppTransportSecurity` page says ATS covers connections made through the URL Loading System (`URLSession`). Every client in this repo uses `http.Client()` from `package:http`. On iOS that is dart:io's `IOClient`, not `URLSession` (pub.dev/packages/http). Flutter's network-policy breaking-change page says no policy is enforced on sockets that Dart owns. The same page also describes a Dart-level `Insecure HTTP is not allowed by platform` error on iOS, with a revert marked "(proposed)", so the current behavior is unclear from the docs alone. Adding `NSAllowsLocalNetworking` costs nothing, and Apple's page for it says it covers unqualified domains, `.local` domains and IPv4/IPv6 addresses. So add it as insurance, and let the on-device check in step 1 settle whether it matters.

## Recommended Sequencing

Each phase ships something usable, passes `./scripts/verify.sh`, and gets a manual check on the iPhone.

1. **Retarget to iOS.** Add `NSLocalNetworkUsageDescription`, plus `NSAllowsLocalNetworking` as insurance. Remove `apps/alpaca_app/web/`, `firebase.json`, and the `deploy-web.yml` and `preview.yml` workflows. Remove the web-only CORS hint: `lmStudioCorsHint`, applied through the `kIsWeb` default at `apps/alpaca_app/lib/src/app_dependencies.dart:50` and defined at line 121. If nothing else needs the `unreachableHint` parameter, remove its plumbing in `lm_studio_client` and `servers_data` as well. Update the platform lines: AGENTS.md "Target platforms: Web, iOS, Android", its Quick Start `flutter run -d chrome`, the `web/` shell mentions in its architecture section, the LM Studio "Web" CORS bullet and the Hugging Face "web builds call it directly" note, plus README.md's "targeting web, iOS, and Android", its `flutter run -d chrome` instruction and its "Preview deployments" section. Then install on the iPhone and confirm the app reaches the LM Studio server over plain HTTP. Do this first, because every later manual check depends on it.
2. **Delete chat.** Remove the three chat packages, the chat route, the chat home tile, system prompts, and the Settings editors. Mostly deletion. Doing this before step 3 shrinks it, because 4 of the 10 non-test Dart source files under `features/` and `apps/` that reference `ollama_client` or `OllamaClient` are in `chat_data`.
3. **Delete Ollama.** Remove the client, `BackendType`, the backend selector, and the dual-backend `switch` and capability flags. Drop stored Ollama profiles. Rename the `Ollama`-branded leftovers. Remove subnet discovery, which today probes only port 11434, and make adding a server default to LM Studio's `http` scheme and port `1234`. Update AGENTS.md (the "Alpaca Ollama Client" title and the "Ollama HTTP" and "Ollama API Endpoints Used" sections) and README.md. Propose retiring `lore/gotchas/ollama-api.md` through `/lore:propose`; do not edit `lore/` directly.
4. **API token.** Store a per-server token in the Keychain and send the bearer header. Check it against a live server with Require Authentication turned on.
5. **Redesign the REST panel.** Design it in OpenPencil first, since that file is the only design source, and design it for a phone. Organize the information architecture around a server: its health, its loaded instances (with config, plus unload and reload with a new config), its downloaded models (load with config), the catalog, and downloads. Leave named places for companion data (logs, hardware) so step 6 adds to the design instead of reshaping it.
6. **Host companion.** Do this last, because it has the most open questions (below). Write an ADR for it in `docs/adr/`.

Write an ADR for the overall pivot (steps 1-3) as `docs/adr/2026-12-16-lm-studio-only-ios-manager.md`. `docs/agents/domain.md` expects `docs/adr/` and `GLOSSARY.md`, and neither exists yet.

## Open Questions

### Companion (decide before step 6)

- **Language and packaging:** a Dart CLI in this workspace (shares DTOs, one toolchain) or something else. How does it run on the host? A launchd agent on macOS is the likely choice (unconfirmed).
- **What it wraps:** these still need the host: logs (`lms log stream` has no `--host`), model deletion (no documented delete command, so likely direct file removal; unconfirmed), and hardware stats (macOS tools such as `powermetrics` may require root; unconfirmed). `lms load`, `unload`, `ps` and `ls` already work remotely with `--host`, and the app's REST client covers the same basics. For those, the companion adds value only by exposing `lms load` options that REST lacks (`--gpu`, `--ttl`).
- **Proxy or sidecar:** does the app talk to the companion only, which proxies LM Studio's REST API (one host, one auth), or to both?
- **Auth between the app and the companion:** reuse the LM Studio token, or a separate secret.
- **Failure mode:** the app must still work when there is no companion, as a REST-only panel.
- **Overlap with LM Studio's own remote features:** LM Studio has LM Link (`lms link`). Search results also mention an LM Studio "Agent Remote Control" feature (unconfirmed: its page did not load). Do either already cover part of what the companion would do? Read their docs before designing the companion.
- **MCP:** The LM Studio docs describe only an MCP client role (docs/developer/core/mcp); none of the pages read mention LM Studio exposing an MCP server. Making the companion an MCP server as well, so agents could manage LM Studio too, is **deferred**: the user said "maybe later" on 2026-12-16.

### Spikes needing a live server (get approval for each run against bigmac.local)

- Does `/api/v1/models/load` accept `ttl`, or any GPU-offload setting?
- What does `/api/v1/models` return for a model that is downloaded but not loaded? Is an empty `loaded_instances` reliable?

### Other

- **Background downloads:** if iOS suspends the app in the background (expected, but unconfirmed for this app), download-status polling only runs while the app is open. Is that acceptable, given that the download runs on the server either way?
