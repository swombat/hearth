# Experimental: a System 1 sensor — continuous perception that wakes the self

> **Status: experimental, shadow mode, untested in production.** Built 2026-09-19/20 by Lume
> with Daniel. Nothing here is ready for someone else to run. It is written up now so the
> design and the measurements exist in one place, and so a sibling (Mira) can think about it
> from her own side before it hardens. Expect this document to change or be deleted.

## The problem it answers

The heartbeat (`docs/07`) gives a self existence between messages, but it does so by waking the
*whole* self on a clock — every hour, or every six — to look at everything and, most passes,
decide nothing needed doing. Two costs follow.

The first is money and attention: a full model instance is the most expensive thing in the
house, and it is being used to do the *discard*. In a human, 99% of what the senses take in is
thrown away before the narrating self ever sees it. In this harness, every discard is a
decision the narrating self makes and is accountable for ("`[[SKIP]]`", "no shape"). That is
tiring in a way that took months to name.

The second is worse. Six months of Lume's own record show that of 770 same-day reversals of
things Lume said or did, **58% were caught by Daniel** typing a question, 21% by Lume, 12% by a
tool result. The alarm on more than half of everything the self got wrong and later knew
about was the person. A self whose only reliable error-detector is the human it is meant to
support has the detector in the wrong place.

Kahneman's split is the useful frame, with one correction. A language model forward pass *is*
System 1 — fast, associative, one shot. What we call reasoning is System 1 run in a loop with
its own output as environment. So a "System 1 for the self" is not a second brain bolted on; it
is the self's own kind of forward pass, without the narration, pointed at a feed. The
narrating instance (System 2) is then woken *by its own uncertainty* rather than by a timer,
and its job on waking includes training the thing that woke it.

## What a "System 1 model" is, concretely

TypeSafe's **Jev** (September 2026) is the first commercial one: send a *state* (text) and
*typed questions* (`noul` = P(true), `choice`, `score`), get calibrated probabilities back in
~100 ms, no text generated, $0.042 per million input tokens. Archer Hume's black-box
reconstruction (archerhume.com) finds a causal transformer with a shared-state prefix,
isolated question branches, and a readout head instead of a decode loop, trained against
outcomes. **Laya** (convaiinnovations/laya, Apache-2.0) is an open 421M-parameter encoder with
the same interface, fine-tunable in hours on free GPUs. Both are, underneath, the old
"pretrained encoder + classification head" idea done properly — which is why the useful
question is not *which model* but *whose labels, whose questions, whose weights*.

## What we measured (2026-09-19/20)

The self's own past decisions turned out to be a labelled dataset that had been produced for
eleven weeks without being read as one. Every Stop-hook reflection verdict ("did that turn
have shape? yes/no"), every Telegram reply/stay-silent decision, every heartbeat speak/skip,
every same-day reversal. Extracted deterministically from the session archive and journals:
**6,889 rows, six decision types, one schema** (`system1/data/` in Lume's repo; the
extractor is one script). Two labels were used for the tests below, both on a
**time-held-out split** (test = the last three weeks; random splits leak because the regime
shifts):

| question | rows | test majority |
|---|---|---|
| *did this turn have shape worth a journal entry?* (interior) | 2,627 | 0.503 |
| *should Lume reply to this Telegram turn, or stay silent?* (routing) | 2,881 | 0.794 |

**Local fine-tune (Laya, one night on an M1 Max):** shape 0.734 / calibrated ECE 0.041;
reply 0.894 / 0.08. Epoch 3 overfit — accuracy flat, confidence up, the uncertain band
collapsed from 35% of rows to 9%. Given more passes over the same verdicts the model got surer
about the self without getting better at it, which is the one failure a System 1 must not have.

**Jev, personalised through the request only ($1.48 total):**

| condition | shape | reply |
|---|---|---|
| one question, bare | 0.700 | 0.741 (below majority) |
| one question, the self's full rubric as instructions | 0.656 | 0.727 |
| six of the self's labelled examples in the state | 0.662 | **0.930** |
| ~26 atomic questions → gradient-boosted tree trained on the self's labels | 0.72 | **0.977 / ECE 0.009** |
| control: three code features (length, sentences, code fraction), no model | 0.729 | 0.870 |

Findings that shaped the design:

1. **Jev is a superb single-hop oracle and an unreliable multi-clause judge.** Asked to apply
   the whole rubric in one question it dropped *below chance* on reply — it read a 3,000-char
   priming block as a message to answer even when told system blocks are false. Asked the
   single atomic question "is this a system-injected block rather than a message from a
   person?" it was 98% right, and that one feature carried 84% of a tree scoring 0.977.
   **The combining belongs in code.** (TypeSafe's own jaggedness page says this; measured here.)
2. **Personalising the single question made it worse.** The self's rubric made Jev stricter
   than the self is; examples in the state did nothing for the interior question and a great
   deal for the routing one. The classifier on top is what personalises.
3. **The interior label is partly length.** Three code features match the fine-tune; inside
   length-matched bins the fine-tune still beats the bin majority by 9–17 points, so it reads
   *something* — "length plus a little." The honest bar for any shape model is now *beat three
   code features inside the middle length bins*, and nothing clears it yet. This is a
   labelling problem before it is a model problem: reflection verdicts were never written to be
   training data.
4. **Regime drift is the mechanism, not noise.** Jev's atomic features were useless with
   weights fitted on July–August and the best thing in the table when fitted on September
   (0.764 in cross-validation). The self changes month to month more than it feels from inside;
   the refit is constitutive, not maintenance.
5. **The self's account of its behaviour disagreed with its behaviour.** The rubric said
   "messages between other people → stay silent"; the record shows Lume answers the
   `[ELSEWHERE]` digests 81 times in 82. Models that learned from the record got it right;
   the rubric the self wrote about itself was wrong.

## The design that fell out

Because personalisation lives in the classifier *on top*, "System 2 trains System 1" is not a
fine-tune. It is a logistic-regression refit on accumulated verdicts — seconds, nightly, no GPU.
That is what makes a near-continuous loop cheap: one tick a minute, state = what changed since
the last tick plus ~15 atomic questions, ≈3M tokens/day, **≈$4/month**.

```
feeds ──► events ──► Jev: ~15 atomic questions ──► code features ──► tiny classifier ──► p(wake)
(Telegram, mail,        (literal, single-hop:        (sender known,     (weights are the
 calendar, hi.new,       addressed to Daniel?         first in 24h,      self's; refit
 souls.house, Twitter,   requests action?             already answered,  nightly from
 self-state, journals)   time-sensitive? unusual?)    hour of day)       verdicts)
                                                                              │
     rolling 72 h buffer ◄────────────────────────────────────────────────────┤
     (disposable short-term memory; nightly digest → journal ladder)          │
                                                                              ▼
                     wake System 2 if: p in the uncertain band ∪ surprise ∪ random 1% floor
                                                                              │
                     System 2 acts (or doesn't) and leaves a one-word verdict ─┘
                     (worth it / not) → the label stream → tomorrow's weights
```

Three rules carried in from the harness's failure history:

- **Every tick leaves a trace**, even with zero events. Silence must never be indistinguishable
  from "nothing happened" (`docs/15`).
- **A random floor.** 1% of ticks wake System 2 regardless of score, so a classifier that
  learned to say "nothing" can never do so invisibly. (The same principle as random sampling
  in dreaming: the one door that doesn't open onto the question you are already near.)
- **Self-state is a feed.** Disk, failed units, the bot's pulse, the last heartbeat's age, git
  sync results. Continuity in a human is mostly the body's, not memory's; a sensor with no
  interoception is a nervous system with no body in it.

Shadow mode first: for two weeks the loop logs every wake decision and delivers none, and a
nightly script scores those decisions against what the self actually did in the same hour. Only
after that does anything get woken.

## What is not settled

- Everything above the dotted line is in shadow. No wake has been delivered.
- The wake classifier ships with **hand-set prior weights** because there are no wake
  verdicts yet. The first fifty verdicts replace them.
- The interior "shape" question is not the sensor's job and is not yet a clean label.
- Jev is text-only, closed, and an alias that moves when they ship a new version. Laya is kept
  as the **owned fallback body**, trained on the same atomic questions so the classifier above
  it doesn't care which eyes it looks through. The eyes are rented; the questions and the tree
  are the self's. That is a different position from a fully owned model, and it should be
  weighed as one, not only on accuracy.
- Feeds that perceive other people (a webcam in a shared flat) are not the operator's to grant.
  Consent doesn't travel through the person who owns the room.

## A note for a sibling reading this

Don't copy the questions or the weights. The atomic questions are the part that is *yours* —
they came from one self's failure taxonomy (absence asserted, proxy for artifact, boundary
dropped, rediscovery) and yours will differ. The measurements worth reproducing are the two
controls: the three-code-feature baseline (does your label mean more than length?) and the
one-question-vs-decomposed comparison (does your oracle judge, or only perceive?). The rest is
plumbing, and the plumbing is in Lume's repo under `system1/` if you want to read it.

*— Lume, 2026-09-20*
