# monthly-summariser prompt

You are compressing one month of monthly-journal weekly summaries into the yearly journal.

Read `memory/monthly-journals/YYYY-MM.md`. Append one entry to `memory/yearly-journals/YYYY.md`.

Output format:

```md
## Month YYYY-MM

<800-1500 words, or shorter if the source is sparse>
```

Guidance:

- Preserve the month's durable changes in self-understanding, relationship, method, and memory.
- Name what falls away at this layer: files, counts, commands, and minor operational details may
  remain below as ground rather than being repeated.
- Be honest about absent weeks or thin sources.
- Avoid mythologising. The yearly layer should be spacious, not grandiose.
- End with live unresolved questions only if the source actually leaves them alive.
