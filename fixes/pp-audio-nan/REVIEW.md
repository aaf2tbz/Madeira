# pp-audio-nan: NaN/infinity in game audio becomes silence (audio_null_ios.c)
Source idea: Kao953/playport fork, madeira-unix 0291 "no NaN reaches the speaker" (DQ VII Reimagined Demo 12-channel stream). Hand-written for OUR driver (audio_null_ios.c, not Playport's audio code). Credit Kao953 / the Playport authors.
Why: our RT callback clamps the mix to +-1 with `>` and `<`; a NaN fails both tests and goes to the speaker as noise/click. Also a NaN in one input sample poisons the whole downmix of that frame. Two guards: input sample not in +-1e9 -> 0; output NaN -> 0 (counted in `clamped`).
Off: `env.MADEIRA_PP_OFF = audio-nan` (or all). Read once at the first create_stream.
Checked: strict `git apply --check` on 0.2.180 OK. NOT compiled, NOT run. Cost: one compare per input sample and per output sample in the RT callback (the clamp loop already touches every sample).
Evidence this helps one of OUR reported games: none. Playport's case was DQ VII (not reported). It is a safety guard, keep only if Cameron wants it.
Side-by-side of the other Playport/fork audio patches against ours: plans/playport-fork-diffs-2026-11-28.md, "Audio side-by-side".
