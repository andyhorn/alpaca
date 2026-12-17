# LM Studio-only iPhone manager

Date: 2026-12-16 (extended 2026-12-17)

## Context

Alpaca began as a cross-platform Ollama chat client for web, iOS and Android. The owner is its only user, and wants one thing from it: managing LM Studio servers from an iPhone. That means listing servers and models, loading a model with a context length, unloading it, browsing the Hugging Face catalog, downloading models, and authenticating with an API token. Chat, Ollama support and the web build get in the way of that goal and add maintenance cost. The brainstorm is `docs/brainstorm/2026-12-16-lm-studio-manager-brainstorm-doc.md`.

## Decision

- D1: LM Studio is the only backend. Ollama is removed.
- D2: Chat is deleted entirely: sessions, tools, slash commands, `/status`, system prompts, and the web search and proxy settings.
- D3: The target is an iPhone, installed from Xcode under the owner's paid developer account. The web build, Firebase Hosting and Android are removed.
- D4: Stored Ollama profiles are dropped, not converted.
- D5: A per-server API token is supported.
- D6: Subnet discovery is removed. New servers default to LM Studio settings.
- D7: The app keeps the name "Alpaca".

## Consequences

- The codebase shrinks to the Servers and Models features, plus the LM Studio and Hugging Face clients.
- The browser CORS workaround (`unreachableHint`) has no purpose and is removed.
- Reaching a server on the local network needs the iOS Local Network permission, so `Info.plist` declares `NSLocalNetworkUsageDescription`. `NSAllowsLocalNetworking` is added as insurance for plain `http://` addresses.
- Web preview deployments and the Firebase workflows are gone. CI keeps analyzing and testing on Ubuntu and does not build iOS, so iOS builds are checked locally.
- Anyone who relied on Ollama or chat has no path back except an earlier release.
- Later steps (a redesign and a host companion) each start with their own plan and, where needed, a new ADR.
