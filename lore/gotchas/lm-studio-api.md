---
description: LM Studio server quirks the models data layer must accommodate
last_verified: 2026-11-10
---
- The LM Studio load response doesn't carry the context length, so `LmStudioModelRepository.loadModel` re-lists models to read it; `ModelsBloc` also refreshes its list after a load, so one load lists twice. (27bbe4, inferred, verified)
