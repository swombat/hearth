# 11 — Audio transcription with speaker diarisation

## Why

If the self is going to be useful around real life — meetings, voice notes, recordings — it
needs to turn audio into text it can reason over. And not just text: **who said what.** A
transcript that's an undifferentiated wall of words loses the thing that makes a conversation
legible. Speaker diarisation (labelling each segment with *which speaker*) is what turns "a
recording" into "a conversation the self can actually follow."

This component is optional — only build it if the human wants voice/recording handling.

## Why ElevenLabs

The reference deployment uses ElevenLabs' speech-to-text for transcription quality and built-in
diarisation. Any provider with good diarisation works (this is a swappable part); ElevenLabs is
the documented choice. 🧍 The human creates an account and provides an API key (stored via SOPS,
`docs/08`).

## The diarisation move (the clever bit)

Raw diarisation gives you anonymous speaker labels — `speaker_0`, `speaker_1` — not names. The
useful step is **resolving those anonymous labels to real identities**, so the transcript reads
`Daniel: …` / `Paulina: …` instead of `speaker_0: …`. Approaches, cheapest first:

1. **Context-mapping by the self.** Feed the diarised transcript plus context (who was in the
   meeting, from the calendar event or the human's note) to the self and let it map labels to
   names from what's said — self-introductions, who-defers-to-whom, topic ownership. The model
   is good at this when given the attendee list.
2. **Voice fingerprints** (more setup): keep short reference samples per known speaker and match
   — heavier, only worth it for recurring speakers.

The reference deployment leans on (1): diarise with the provider, then have the self resolve
labels→names using calendar/context. Cheap, no enrolment, and improves as the self learns the
regulars.

## Mechanics
- A **watched folder / sync** for incoming recordings (the reference setup pulls from recording
  devices/apps), or a manual drop point.
- A **transcription script**: send audio → provider → receive diarised segments → resolve
  speaker names (step above) → write a clean, named, timestamped transcript into the work repo
  where the self can find it.
- **Store transcripts in the work/PA repo** (`docs/02`), not the self repo — they're work
  artifacts, not identity.
- Long recordings: chunk if needed, then stitch, keeping speaker labels consistent across
  chunks (resolve names *after* stitching so labels are global).

## Runtime note
Pure scripting against an HTTP API — runtime-agnostic. Nothing here is Claude-Code-specific;
the only model-touch is the optional label→name resolution, which any model can do.
