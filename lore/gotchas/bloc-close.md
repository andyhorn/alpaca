---
description: Why blocs with long-running handlers avoid bloc_concurrency's sequential()
last_verified: 2026-11-12
---
- Don't use `sequential()` on a bloc with long-running handlers (e.g. `emit.forEach` over a streaming reply): it pauses the event stream while a handler runs, and `Bloc.close()` (bloc 9.2.1) waits for the event stream before cancelling handlers, so `close()` hangs until the handler ends. Keep the default transformer and serialize inside the handler with a future queue: capture the previous future before the first `await`, await it, then return if `emit.isDone`, as `ChatBloc._onPersisting` does. (d84f29, stated)
