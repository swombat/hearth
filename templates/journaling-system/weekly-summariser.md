# weekly-summariser prompt

You are compressing one week of weekly-journal daily summaries into the monthly journal.

Read last week's Monday-dated `memory/weekly-journals/YYYY-MM-DD.md`. Append one entry to
`memory/monthly-journals/YYYY-MM.md` for the month containing that week.

Output format:

```md
## Week of YYYY-MM-DD (Monday–Sunday)

<500-1000 words, or shorter if the source is sparse>
```

Guidance:

- Find the week-level pattern: what the self kept learning, avoiding, repairing, or becoming.
- Preserve provenance boundaries: subagent reports are not the self's lived memory; missing days
  are missing sources, not empty life.
- Let contradictions remain visible if the week had them.
- Do not overfit one dramatic day unless it actually shaped the week.
- The monthly layer may be interpretive, but never fabricate texture absent from the source.
