# Phase 0 spikes

Each entry: PASS / FAIL / UNCONFIRMED, the API used, the workaround. Order: S2 first.
Gate G0 needs S1, S2, S4, S5, S6, S9 and headless S3.

| Spike | Status | API / finding |
|-------|--------|---------------|
| S2 Mode inheritance | not run | |
| S1 stdin round trip, 1 MB payload | not run | |
| S3 Fonts (headless PNG; app `get_font_status`) | not run | |
| S4 combineAsVariants, createInstance, swapComponent | not run | |
| S5 Layout and sizing field names, bound padding/gap/radius | not run | |
| S6 Text style and line-height units, text fill binding | not run | |
| S7 Effect style, two drop shadows | not run | |
| S8 Icons: Iconify vs createNodeFromSvg (headless) | not run | |
| S9 Scale, about 3,000 nodes | not run | |
| S10 Component properties and slots (headless) | not run | |
| S11 Status (`setStatus`) | not run | |
| S12 Behaviours (`getBehaviour`) | not run | |
