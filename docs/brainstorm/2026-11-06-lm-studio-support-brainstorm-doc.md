---
date: 2026-11-06
topic: lm-studio-support
---

# LM Studio Backend Support

## What We're Building

Add LM Studio as a second backend alongside Ollama. Each `ServerProfile` gets a `backendType` (`ollama` or `lmStudio`); existing stored profiles default to `ollama`. Chat, model listing and connection testing work against either backend. Model management (download, load/unload, context size) works on LM Studio through its native REST API. The UI hides actions a backend cannot do.

Motivation: Ollama has been painful in two areas: setup/install and model loading/memory (including context-size surprises). LM Studio's native API exposes loaded instances, max context length, explicit load/unload with configuration, and bearer-token auth, which Alpaca does not support today.

## Why This Approach

**Hybrid protocol (chosen).** Chat goes through the OpenAI-compatible `POST /v1/chat/completions` (SSE). Model listing and management go through the native `/api/v1/models`, `/models/load`, `/models/unload` and `/models/download`.

- Rejected: pure native chat (`POST /api/v1/chat`). The docs read so far show only a single `input` plus server-side continuation via `previous_response_id`. Sending a full client-side message array is not documented, and Alpaca stores sessions client-side. Tools go through `integrations` (plugins/MCP), not client-defined functions. It would likely force chat sessions to be rebuilt around server state.
- Rejected: OpenAI-compatible only. Smallest client, but it drops load/unload/download and context control, which are what the Ollama pain points call for.

**Architecture (chosen).** New `shared/lm_studio_client` package next to `shared/ollama_client`. The domain layers gain backend-neutral errors and a capabilities set; each `*_data` package selects a client by `ServerProfile.backendType`.

- Rejected: a common `LlmClient` interface. The capability sets differ enough that it would be lowest-common-denominator or full of unsupported-operation throws.
- Rejected: LM Studio adapters inside each `*_data` package. Breaks the "all HTTP goes through `shared/`" rule and duplicates transport code.

## Key Decisions

- Both backends, selectable per server profile: the app already has multi-server profiles, and Ollama keeps working.
- `backendType` on `ServerProfile` with a JSON default of `ollama` so stored data migrates without a prompt.
- Hybrid LM Studio protocol, as above.
- Capabilities (for example `canPullModels`, `canLoadModels`, `usesAuthToken`) live in the domain and drive which UI actions are shown. The UI never branches on the backend type directly.
- Backend-neutral error types replace `OllamaException` leakage into presentation (`describe_ollama_error.dart`, `models_bloc.dart`). `OllamaModel` domain naming needs a neutral name.
- Add an optional API token to `ServerProfile` for LM Studio (`Authorization: Bearer`). Storage location (SharedPreferences vs secure storage) is not decided.
- Keep the existing system-prompt design: a leading `system` message, resolved on every send. It works unchanged with `/v1/chat/completions`.

## Findings From Research

From the codebase review:

- Blocs depend only on `ChatRepository`, `ModelRepository` and `ServerRepository`, so the UI is already isolated from the HTTP client.
- `OllamaClient` is a concrete class with no interface. Tests subclass it (`FakeOllamaClient`).
- Ollama specifics in `servers_data`: port `11434`, a `/api/version` connection test and discovery probe, the `ollama_*` SharedPreferences keys, and `DiscoveredServer.isOllama`.
- Ollama-branded strings appear in the server dialogs, cards and discovery screen.
- `ChatRepositoryImpl.sendMessage` synthesizes tool-call ids and reads a separate `thinking` field. Both are Ollama-shaped mappings.

From the LM Studio docs (lmstudio.ai/docs/developer, fetched 2026-11-06):

- Native endpoints: `GET /api/v1/models` (reports `loaded_instances` with `context_length`, `max_context_length`, `format`, `capabilities`), `POST /api/v1/models/load`, `/unload`, `/download`, and `GET /api/v1/models/download/status`.
- Native chat streams named SSE events (`message.delta`, `reasoning.delta`, `model_load.progress`, `prompt_processing.progress`, `chat.end`, `error`).
- Auth is a bearer token; token creation is on a page I did not read.
- Per-request `context_length` exists on native chat only, not on the OpenAI-compatible endpoints.
- The OpenAI-compatible page lists `/v1/models`, `/v1/chat/completions`, `/v1/responses`, `/v1/embeddings` and `/v1/completions` but not their streaming format or parameter list.

## Open Questions

Items marked "spike" should be settled with a few curl requests against a real LM Studio instance, early in the plan.

- Spike: request and response shapes of `/models/load`, `/models/unload`, `/models/download` and its status endpoint. The pages read did not document them.
- Spike: does `/v1/chat/completions` stream usable `reasoning` content, and how are tool calls and their ids shaped?
- Spike: what does `/v1/chat/completions` do when the requested model is not loaded (auto-load via JIT, or an error)?
- Does loading a model with a chosen `context_length` adequately replace per-request context? The model-context plan (`docs/alignment/2026-11-06-feat-model-context.md`) assumes Ollama's `num_ctx` and needs a backend-aware revision.
- LM Studio default port (examples use `1234`, but the docs do not state it as the default): should subnet discovery probe it? What is the equivalent of the `/api/version` connection check?
- Whether setup/install pain is solved at all if the server runs headless or remote. LM Studio is a desktop app, and headless use needs its separate CLI/daemon.
- API token storage: plain SharedPreferences like the rest of the profile, or secure storage.
- Package split: how the data-layer clients are picked (factory keyed on `backendType`) without `chat_domain` depending on `servers_domain`, consistent with the existing prompt callback wiring.
- Naming: neutral replacement for `OllamaModel`, `OllamaClientFactory` and the `ollama_*` preference keys, and whether renaming is in scope or deferred.
- Scope cut: does phase one include model download/load UI, or only chat and model listing, with management as a follow-up?
