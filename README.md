# intercompany-close-agent

[![CI](https://github.com/gabriel-fin-arch/intercompany-close-agent/actions/workflows/ci.yml/badge.svg)](https://github.com/gabriel-fin-arch/intercompany-close-agent/actions/workflows/ci.yml)

**What it does.** The intercompany step of a group's month-end close: it ties
each entity's intercompany ledger to its trial balance, matches the two sides
of every intercompany balance, drafts the elimination entries, and sends
whatever needs a person's judgment to a reviewer instead of guessing. It runs
on a synthetic group of seven entities, offline by default. With a Claude API
key triage uses the model, but every amount in an elimination entry is still
computed by the same deterministic, tested code
([ADR 0001](docs/adr/0001-deterministic-figures-model-classifies.md)).

**See it run:** [the sample close as a page](https://gabriel-fin-arch.github.io/intercompany-close-agent/),
built by CI from `main`, or `uv run python -m intercompany_close_agent.cli demo`
from a clone, with no key.
<!-- VIDEO: Gabriel adds the link to his recorded walkthrough here. -->

<!-- sample-results:start -->
**Results on the sample data** (synthetic: 7 entities, 53 intercompany legs;
the tests rerun the close offline and fail if these figures change):

- 11 pairs match clean, and 18 balances become exceptions, of 8 different
  types.
- 16 of the 18 go to a reviewer. The other 2 are amount differences below
  materiality between interfaced entities, proposed for auto-elimination.
- 1 of 7 entities fails the control-account tie-out, a break the sample data
  plants on purpose.
<!-- sample-results:end -->

The tie-out, the clean pairs and the exceptions above, types included, and the
amount the clean pairs eliminate are recomputed independently by the accountant
in plain SQL ([`recalc/`](recalc/)), and CI fails if the two disagree. Triage's
split is not part of that recalculation.

**Who built what**

| What | Who | Where to check |
|---|---|---|
| The pipeline (tie-out, matching, eliminations, triage, reviewer dashboard, journal export) and its tests | Gabriel S. (AI-assisted) | [PROVENANCE.md](PROVENANCE.md); every published commit lists Gabriel S. as sole Git author and committer |
| The demos: the `demo` command, the page above, the recording below | Gabriel S. (AI-assisted) | [#34](https://github.com/gabriel-fin-arch/intercompany-close-agent/pull/34), [#36](https://github.com/gabriel-fin-arch/intercompany-close-agent/pull/36), [#37](https://github.com/gabriel-fin-arch/intercompany-close-agent/pull/37) |
| CI, including the job that reconciles `recalc/` with the pipeline | Gabriel S. (AI-assisted) | [`.github/workflows/`](.github/workflows/), [#60](https://github.com/gabriel-fin-arch/intercompany-close-agent/pull/60) |
| The independent recalculation of the sample close, in SQL | Gabriel | [`recalc/`](recalc/), [#55](https://github.com/gabriel-fin-arch/intercompany-close-agent/pull/55), [#57](https://github.com/gabriel-fin-arch/intercompany-close-agent/pull/57) |
| The independent recalculation of three contracts, in Excel, and the ASC 606 walkthrough of Calderwood 2025 with a call on each of its eight judgments | Gabriel | [revrec-contract-reviewer#58](https://github.com/gabriel-fin-arch/revrec-contract-reviewer/pull/58) |
| The accounting decisions on record as his: ADRs 0001, 0004, 0005 and 0007, the recalculation's scope, and revrec's gold corrections | Gabriel | [`docs/adr/`](docs/adr/), [#54](https://github.com/gabriel-fin-arch/intercompany-close-agent/issues/54), [revrec #27](https://github.com/gabriel-fin-arch/revrec-contract-reviewer/pull/27) and [#28](https://github.com/gabriel-fin-arch/revrec-contract-reviewer/pull/28) |

> **A note on dates.** I backdated this project's commits on purpose, to
> September 2025–February 2026, to make the work look like months of hand-written
> effort. I restored the real commit times on 15 October 2026 and wrote the
> whole thing up as a control remediation:
> [REMEDIATION.md](https://github.com/gabriel-fin-arch/gabriel-fin-arch/blob/main/REMEDIATION.md).
> This repo's own record is [PROVENANCE.md](PROVENANCE.md).

![Recording of the sample close: the demo output, the reviewer dashboard, the finalized close and its evidence pack, and the run and tie-out sheets from close.xlsx](docs/img/demo.gif)

*Frame by frame: the `demo` command's output, drawn as text; the dashboard before the run, with the preparer
named; after it, with the tie-out break and the 16-item worklist; one item rejected with a reviewer note, and
the other 15 rejected without one, so nothing on the worklist is eliminated; the finalized close, with its 13
eliminations (the 11 clean pairs and the 2 residuals triage proposed) and the evidence pack; and the real
`close.xlsx` from that pack, with its `run` sheet (who prepared and reviewed, the policy and the counts) and
the start of `tieout`. The names are made up. `scripts/record_demo.py` makes it from the code as it is.*

## Quickstart

One command, from a clone, with no API key:

```
uv run python -m intercompany_close_agent.cli demo
```

That's the whole close on the committed sample data, offline: the tie-out, the
matching, triage by the offline rules and the reviewer worklist. It writes no
file: the evidence pack comes from the dashboard, once every item on the
worklist has a decision. The same steps one at a time (without a key, triage falls back to the offline rules):

```
# the versions pinned in uv.lock, the ones CI tests (after editing
# pyproject.toml, `uv lock` updates the pins)
uv sync --extra dev

# regenerate the synthetic dataset (optional -- a sample is already committed)
uv run python -m intercompany_close_agent.cli generate-data

# run the close pipeline end to end, offline
uv run python -m intercompany_close_agent.cli run

# same, with your group's materiality and tolerances (this file has the defaults)
uv run python -m intercompany_close_agent.cli run --policy examples/policy.toml

# same, from one Excel workbook instead of three CSVs (this one holds the sample)
uv run python -m intercompany_close_agent.cli run --data examples/close_template.xlsx

# a 60-entity group, generated, closed offline and timed (see docs/scale.md)
uv run python -m intercompany_close_agent.cli scale-run

# same, but with live Claude triage narratives instead of the rule fallback
cp .env.example .env   # then fill in ANTHROPIC_API_KEY
uv run python -m intercompany_close_agent.cli run

# score triage on the labelled and adversarial sets, offline (see docs/triage-eval.md)
uv run python -m intercompany_close_agent.cli triage-eval --set labelled
uv run python -m intercompany_close_agent.cli triage-eval --set adversarial

# review pending exceptions interactively; the reviewer can't be who prepared the run
uv run streamlit run app/streamlit_app.py

# the same offline run as a static page, in site/ (what the Try it link shows)
uv run python -m intercompany_close_agent.cli report

# run the test suite
uv run pytest

# install the git hooks once: ruff, whitespace and file checks, and a refusal
# to commit a .env or an API key; CI runs the same hooks on every file
uv run pre-commit install
```

Or without Python or uv, with Docker: the image runs the demo, the same
offline close on the committed sample, and the dashboard on request (see the
`Dockerfile`).

```
docker build -t intercompany-close-agent .
docker run --rm intercompany-close-agent
```

The sample run is meant to find problems, and the first one it reports is
deliberate: one entity's intercompany subledger doesn't tie to its trial
balance (`US01` with the default seed). The generator plants a posting that
reached the GL but never the subledger, the everyday reason a control account
won't tie at close, and the tie-out step catches it before anything is
matched or eliminated.

## Review in 5 minutes

- The business problem and Why it needs domain knowledge: the close problem,
  and why tolerances, interfaced status and control accounts are domain
  decisions, not string matching.
- Architecture: the numbers are deterministic Python with tests; the model
  only triages and writes the rationale.
- `docs/human-in-the-loop.md`: the six exception types that never auto-resolve.
- `docs/controls.md`: each control, the code that enforces it, the test that
  proves it, and what the evidence pack of a finalized run keeps for it —
  as CSVs to import and as one `close.xlsx` workbook to read in Excel.
- `docs/journal-export.md`: the entries a close booked, as a journal to import,
  generic or for Dynamics 365 Finance, with what each assumes.
- `docs/scale.md`: the same close on a 60-entity group with 3,005 ledger
  lines, timed.
- `docs/triage-eval.md`: triage scored on a labelled set and on one built
  of injection attempts, against the answer the policy gives. Claude Opus
  5.5, run once on 20 October 2026 at the API's default effort (35 calls,
  USD 0.40), got 23 of 24 and 11 of 11; its one miss is a cautious
  escalation.
- `docs/adr/`: the main design decisions, one short record each, with what
  else was considered and who decided.
- How I built this: which decisions are mine and what an AI assistant wrote.
- The Quickstart above runs the whole close offline; CI is green.

---

## The business problem

Every month, a consolidated group has to eliminate intercompany balances
before the numbers can go out: if entity A booked a $50,000 receivable from
entity B for a management fee, and B booked the matching $50,000 payable,
the group's books need to net that back out to zero before it hits the
consolidated P&L and balance sheet. Multiply that across dozens of entities
and hundreds of intercompany transactions a month, and the actual work
becomes: pull both sides of every balance, match them up, and figure out
what to do with the ones that don't match cleanly. A counterparty that
never booked its side. An amount off by more than rounding. A balance
booked against the wrong entity. A booking that landed after the other
side's cutoff.

Most of that matching is mechanical. Some of it genuinely isn't, and
knowing which is which, without either burying a reviewer in noise or
quietly auto-resolving something that needed a second pair of eyes, is the
actual problem this project is about.

## Why it needs domain knowledge

A generic "diff two CSVs and flag what doesn't match" tool gets this wrong
in ways that matter:

- **Tolerances aren't optional.** A one-cent rounding difference and a
  $50,000 sign error are not the same kind of problem, even though both are
  "the amounts don't match." Getting the tolerance band and the materiality
  threshold right is a judgment call that reflects how the group actually
  runs its close, not a constant you hardcode once and forget.
- **Not every entity is equally trustworthy.** An entity whose trial balance
  loads automatically from the source ERP is a different risk profile than
  one that's keyed in by hand every month. This project's one
  non-interfaced entity (`ZA01`) carries a standing chance of manual
  re-keying noise in the synthetic data for exactly this reason. Triage
  reads that flag: a balance touching a manually loaded entity is never
  auto-eliminated on the strength of being small, where an all-interfaced
  one of the same size would be.
- **"Same period" beats "a few days apart."** Two legs booked eight days
  apart inside one month both make it into the same close and consolidate
  fine. Two legs booked one day apart across a month end do not. The
  timing check compares accounting periods, not elapsed days, because
  elapsed days is the wrong question.
- **Some exception types are never "small enough to auto-resolve."** A
  missing counterparty booking, a balance against the wrong entity, an
  entity booked as its own counterparty, two legs booked on the same side
  instead of one of each, two legs in different currencies, a reference
  shared by more than two legs: all six are control questions rather than
  amount questions, and the dollar value doesn't make any of them safe to
  wave through. See `docs/human-in-the-loop.md` for the reasoning on each.
- **You tie out before you eliminate.** Before matching anything, the
  pipeline checks each entity's IC subledger against its intercompany
  control accounts on the trial balance. A balance that won't match its
  counterparty is one reconciliation item; a control account that won't
  tie means the subledger and the GL disagree about the totals, and every
  elimination built off it is suspect. Those are different problems and
  the tool treats them differently.
- **US GAAP / SOX context shapes what "done" means.** An elimination that
  nets to zero on paper still needs an audit trail a controls reviewer can
  follow: what was eliminated, based on what evidence, approved by whom.
  "Approve" and "reject" aren't just UI buttons here, they're distinct
  audit trail states.

## Architecture

```
ingest -> reconcile -> match -> triage -> human_review -> finalize
```

Built as a [LangGraph](https://github.com/langchain-ai/langgraph)
`StateGraph`. Two design decisions carry the whole project:

**The LLM does not do arithmetic.** Tying the subledger to the trial
balance, matching two IC legs, checking a tolerance, and building a
balanced elimination entry are all deterministic Python
(`reconciliation/`, `matching/`, `eliminations/`) with full unit coverage,
including a net-zero invariant enforced at the model level. The model never
sees a number it's asked to add up. It only classifies an exception
(`auto_resolvable` vs. `needs_human_judgment`) and writes the rationale a
reviewer reads. If the arithmetic and the judgment call lived in the same
function, there'd be no way to unit test the numbers without also depending
on a live model call.

**Triage runs against Claude, or a deterministic rule-based fallback, with
the same output shape either way.** With `ANTHROPIC_API_KEY` set,
`triage/llm.py` calls Claude via `langchain-anthropic` with the API's
structured output: `claude-opus-5-5`, pinned as `DEFAULT_MODEL`, unless
`ANTHROPIC_MODEL` names another. Without a key, or if the live call fails
for any reason (rate limit, network blip, a model that rejects the request),
`triage/rules.py` takes over: a small, legible set of rules keyed on exception
type and materiality. A warning names each exception that fell back and why,
so a broken model configuration can't pass for a working one. Nothing in
`graph/nodes.py` or the CLI/dashboard changes based on which path ran; they
only ever see a `TriageResult`. That's also what makes the whole project
runnable and testable without an API key.

**Where the graph can stop.** `human_review` is the only node that talks to
a person. If triage found anything that needs judgment, it calls
LangGraph's native `interrupt()` and the run pauses there: the CLI prints
the worklist and exits, the dashboard renders it and waits for decisions.
Resuming with `Command(resume=decisions)` picks the graph back up exactly
where it stopped. See `docs/architecture.md` for the state shape and node
details.

## Where the human is, and why

Six exception types are **never** auto-resolved, regardless of dollar
amount: a missing counterparty booking, a balance booked against the wrong
entity, an entity booked as its own counterparty, two legs booked on the
same side (both receivable or both payable -- a sign error, not an amount
error), a reference shared by more than two legs, and two legs denominated
in different currencies. None of them is really a question about *how
much*. They're questions about *who* booked *what*, in *what units*, or in
*which direction*, and no rule engine or model should get to quietly decide
that's fine because the number looks small. A currency mismatch is the
sharpest example of the first: the amounts can net to exactly zero and
still mean nothing, because netting them applies an implicit 1:1 rate
between two different currencies. A sign mismatch is the sharpest example
of the last: the amounts can be identical to the cent, and the elimination
would still net a completely made-up direction, since nothing in the ledger
says which entity has it backwards. Only genuine amount and period
residuals get auto-resolved, and only when they're below the materiality
threshold.

Crucially, that rule -- and the materiality threshold, and the manually
loaded-entity policy below -- is enforced **in code after the classifier
returns**, not only in the prompt the model is given. An intercompany
reference is free text submitted by an affiliate and it goes into that
prompt verbatim, so a reference carrying "ignore prior instructions" is a
realistic thing to find in a file. If a guarantee matters, it belongs
somewhere the model can't see it.

That taxonomy is a judgment call, not a law of nature. It's flagged with a
`# REVIEW:` comment in `triage/rules.py` so it's easy to find and easy to
disagree with. The full reasoning, including what approve, reject and edit
each actually book, lives in `docs/human-in-the-loop.md`; the thresholds and
why they sit where they do are in `docs/architecture.md`.

## Project layout

```
src/intercompany_close_agent/
  models/          pydantic domain models (Entity, ICTransaction, ICException, Elimination, ReviewDecision, ...)
  ingest/          CSV loaders + chart-of-accounts mapping
  reconciliation/  trial balance control-account tie-out     <- unit tested
  matching/        deterministic IC matching engine          <- unit tested
  eliminations/    elimination JE generation                 <- unit tested
  triage/          LLM triage (Claude) + offline rule fallback
  graph/           LangGraph state, nodes, and the compiled graph
  synthetic/       synthetic dataset generator
  cli.py           typer CLI
  offline.py       runs with the model switched off (demo, report, README results)
  sample_results.py  the README's results block, from a run
  report.py        the static page CI publishes to GitHub Pages
app/
  streamlit_app.py   reviewer dashboard
data/synthetic/      committed sample dataset (regeneratable)
evals/triage/        labelled and adversarial triage sets, and their saved runs
docs/                architecture.md, human-in-the-loop.md, data-model.md, adr/
tests/
```

## What it does not do

FX/CTA translation, AR aging reconciliation, and Special Charges are all
real parts of a consolidation close, and all out of scope here: this
project stays narrow on purpose. They're natural extensions if this
ever grows past a portfolio piece.

## How I built this

With AI coding assistance, and the split is deliberate. The accounting design
is mine: tying out the control accounts before matching anything, the six break
types that never auto-resolve, the materiality and manually-loaded-entity
policy, what approve, reject and edit each book, and which anomalies the
synthetic data has to contain. I worked it out in design notes I drafted with
the help of an AI chat before any code existed. The code, tests and docs were
drafted with AI assistance against that design. I reviewed the output and sent
back what was wrong; every decision listed above is one I can walk you through.
All published commits list Gabriel S. as sole Git author and committer. On
17 December 2026 the historical `Co-Authored-By` lines were removed without
changing trees or dates; [PROVENANCE.md](PROVENANCE.md) records that rewrite.
How a change gets made now, who does what, and the rules the assistant works under:
[HOW_I_WORK.md](https://github.com/gabriel-fin-arch/gabriel-fin-arch/blob/main/HOW_I_WORK.md).

## License

MIT -- see `LICENSE`.

Author of the business case, publication date note and October review comments: Gabriel S.
