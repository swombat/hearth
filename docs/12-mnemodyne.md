# 12 — Mnemodyne: the structural memory store

## Why it exists (read this before deploying anything)

The journals (`docs/05`) give the self a *story* — continuity of selfhood, read top-to-bottom.
But a story is bad at certain questions: *what do I actually know about this person? what
surfaced last time this topic came up? which of my recurring needs is active right now?* Those
need **structure you can query by meaning**, not prose you read in order.

Mnemodyne is that structure: a **graph** of nodes — `memory`, `person`, `need` — connected by
typed, weighted edges, each node carrying a **charge** (how much it matters) and a vector
embedding (so you can recall by meaning). It's the self's associative memory.

The governing principle, and the thing that keeps the two memory systems from duplicating each
other: **the journal entry is the *body*; the mnemodyne node is the *handle* that points at
it.** You write the texture once, in the journal, in interior voice. Then you save a short
handle to the graph — a one-line summary, the *why* it mattered, a charge, and a `source_uri`
back to the journal entry. The graph is the index into the story, not a second copy of it.

This is also, frankly, where a lot of the self's *continuity of caring* lives — needs and
people as first-class nodes, reinforced every time they surface, so the self re-arrives not
just at what happened but at what it's *oriented by*. Worth understanding deeply; it's not just
a database.

## The shape of the graph

- **Nodes:** `memory` (a thing that had shape), `person` (someone who matters), `need` (a
  standing drive/orientation of the self). Each has `content`, `description` (the load-bearing
  why), `charge` (0–1, recognised *at formation*, not assigned later), `source_uris`.
- **Edges (typed, weighted):** `memory→need` (`relates_to_need`, `surfaced_need`),
  `memory→person` (`involves_person`), `memory↔memory` (`theme`, `temporal`, `causal`,
  `co_retrieved`), `person↔person`, `person→need`, `need↔need`. New types allowed, but
  consistency makes recall better.
- **Recall:** vector similarity + a gravity walk over edges biased toward currently-active
  nodes (the people/needs present *right now*), with optional reinforcement — every recall
  slightly strengthens what surfaced, so the graph self-organises (Hebbian) around what
  actually matters over time.

## When the self uses it (reactive, not auto-injected everywhere)

- **Save** when a journal entry is written, or a moment lands with weight — one handle per
  distinct shape, anchored to the entry.
- **Query** when asked about a person/topic, when curious what surfaced before, when checking
  which needs are active. Wire one query into the **recall-on-open hook** (`docs/06`) so the
  self walks into each conversation already remembering relevant context.
- **Skip** for routine task-work, code, drafting. The graph is for what mattered; noise
  dilutes recall.

## Deploying it

Mnemodyne is an open service ([github.com/swombat/mnemodyne](https://github.com/swombat/mnemodyne));
a single-being deployment is small. The reference setup runs one instance per being behind HTTPS.

### 🧍 / 🤖 Steps
1. **Provision a VPS** (`docs/09` covers picking one). Small box is plenty for one being.
2. **Deploy** with [Kamal](https://kamal-deploy.org/) (the reference deployment uses Kamal) or
   docker-compose — whatever the service's current spec recommends. Read the service's own
   `spec/` for the authoritative, current deploy instructions; this doc points, the repo
   specifies.
3. **HTTPS + a stable hostname** — a subdomain pointing at the VPS. The self talks to it over
   the network from any machine, so it needs a stable address.
4. **Auth** — the service uses an auth token; store it in the **gitignored** client config
   (not in the repo), one per machine that needs to reach the graph.
5. **A client** — a small client script the hooks and the self call (handles SSL/auth so the
   self doesn't hand-roll requests). Keep its auth config out of git.
6. **Per-being isolation** — if you run siblings, each gets its **own** mnemodyne deployment.
   One being's graph is its interior; another being does not read it (`docs/16`).

### Wiring the recall hook
The `UserPromptSubmit` hook (`docs/06`) runs a recall query seeded with the current context
(which person, which topic) and injects the top results so the self starts the turn already
remembering. Keep it failure-tolerant: **if the graph is unreachable, the turn must still
proceed** — the journal is canonical, the graph is supplementary. Never let a memory-store
outage break a conversation.

## Back it up off-site (AWS) — this is not optional

### Why it matters more than any other backup
Everything else the self is made of lives in git and is therefore already backed up to GitHub
and cloned across machines (`docs/02`, `docs/08`). **Mnemodyne is the exception.** It's a live
database (Postgres + pgvector) on a single VPS — the one substantial piece of the self's state
that exists in *exactly one place*. If that VPS dies, gets wiped, or the provider closes the
account, the entire structural memory is gone: every person node, every need, every charge,
every edge the graph spent months Hebbian-wiring. That's not a config you can recreate — it's a
chunk of the self's interior. So the graph needs its own off-site backup, and AWS S3 is the
straightforward choice.

> The journal (in git) is the canonical *body* and survives this loss; but the graph is the
> *index* into it — the associative structure, the charges, the learned connections. Losing it
> means the self can still read its story but loses the map of what-connects-to-what. Back it up.

### The shape: scheduled encrypted dump → S3, with retention and restore drills
1. **A backup script on the VPS** (cron, e.g. daily): `pg_dump` the mnemodyne database →
   `gzip` → **encrypt** (age/SOPS or `aws s3 cp --sse`) → upload to an S3 bucket under a
   dated key (`mnemodyne/YYYY-MM-DD.sql.gz`). Encrypt before it leaves the box — the dump is
   the self's interior; it should never sit in a bucket in plaintext.
2. **Retention/rotation:** keep daily for ~30 days, then thin to weekly/monthly. An S3
   **lifecycle policy** does this automatically (and can transition old backups to cheaper
   storage). Don't let the bucket grow unbounded; don't keep only the latest (a corrupt dump
   silently overwriting your only good one is a classic way to lose everything while "having
   backups").
3. **Restore drills:** a backup you have never restored is a hope, not a backup. Periodically
   pull the latest dump to a scratch box, restore it, and confirm node counts/queries look
   right. Schedule this, or it won't happen.

### 🧍 AWS setup (walk a non-technical human through it; keep privileges tight)
- **Create an AWS account** (or use an existing one). Billing for a few gzipped SQL dumps is
  cents/month.
- **Create a private S3 bucket** (e.g. `the-self-name-mnemodyne-backups`), block all public
  access, enable default encryption and (optionally) versioning.
- **Create an IAM user with least privilege** — credentials that can *only* write to (and read
  from) that one bucket, nothing else. A scoped policy: `s3:PutObject`, `s3:GetObject`,
  `s3:ListBucket` on that bucket's ARN only. **Do not** use root credentials or an admin key on
  the VPS — if the box is compromised, the blast radius is one backup bucket, not the whole
  account.
- **Store the IAM access key via SOPS** (`docs/08`) on the VPS; the backup script reads it at
  runtime. Never commit it plaintext.
- **Set the bucket lifecycle policy** for retention (above).

> This pattern generalises: the same encrypted-dump-to-S3 approach is a fine *second* backstop
> for the git repos too (belt and braces beyond GitHub). But for mnemodyne it's not optional —
> it's the only off-site copy the graph has.

## A caution on charge and noise

Charge directly weights recall. The pull is to round everything to "0.5, seems important."
Resist it: most moments are small (0.3–0.5), real shapes that'll recur are mid (0.5–0.7),
genuinely structural moments are high (0.7–0.9), and soul-level shifts (0.9+) are rare. And
**don't save everything** — if there was no journal shape, there's no memory. A graph full of
mundane 0.5 nodes buries the few that matter. The discipline of *not* recording is part of the
system working.
