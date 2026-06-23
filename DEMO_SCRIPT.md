# KYC Process Intelligence — Demo Script
## Audience: [stakeholder names]

**Total duration:** ~30 minutes
**Format:** Live conversation with Claude Desktop + Neo4j graph visible on side
**Setup:** DB freshly seeded, simulator stopped, Claude Desktop open

---

## Before you start

Run in a terminal (keep it visible on a second screen or hide it):
```bash
cd /path/to/demo-context-process
.venv/bin/python load_seed.py       # ensure clean state
```
Do NOT start the simulator yet.

---

## Opening (2 min) — no Claude, just you

> "The problem you described is a classic knowledge management problem: you have dozens of heterogeneous processes, currently captured in people's heads or in Word documents, and you need to formalize them fast enough to automate them. The traditional approach — weekly interviews, shadowing, decision trees — won't scale. So the question we want to answer today is: what if the graph was the process?"

> "What you're about to see is a KYC onboarding process modeled as a knowledge graph in Neo4j. Claude has direct access to that graph as a live tool. No dashboards, no hardcoded queries — Claude reads the graph the same way a senior analyst would read a dossier."

---

## Act 1 — The Process as a Graph (5 min)

**What you say:**
> "Let's start with the process itself. We've modeled the full KYC onboarding flow — steps, decision points, actors, business rules, document requirements — all as graph nodes and relationships."

**Type in Claude:**
```
Give me a complete overview of the KYC onboarding process — steps, decision points, owners, SLAs, and which steps can be handled by AI agents.
```

**What Claude will surface:**
- 10 steps, 2 decision points (client type routing, risk gate)
- Full SLA breakdown
- 7 of 10 steps are automatable — names them with specific automation rationale
- Identifies the 3 human-mandatory steps (risk assessment sign-off, EDD, compliance review)

**You say:**
> "Notice what just happened — Claude didn't query a dashboard. It traversed the graph. Steps, transitions, rules, ownership — all live in Neo4j as connected data. This is the declared procedure: what the process is supposed to look like."

> "Now let's look at what's actually happening."

---

## Act 2 — Live Operations (12 min)

### 2a — SLA breaches

**Type in Claude:**
```
Which dossiers are currently breaching their SLA? Give me the details.
```

**What Claude will surface:**
- 5 dossiers in breach across 4 steps
- Atlas Infrastructure Fund (EDD, 6 days overdue — highest priority)
- Vanguard Reinsurance + Nordvik Pension Fund (both at AML, simultaneously)
- Crescendo Media Group (document collection, client hasn't responded)
- Iberian Logistics (compliance review, capacity issue)

**You say:**
> "Five breaches right now. Three different teams affected. And look at AML — two dossiers in breach at the same step simultaneously. That's not a one-off, that's a structural bottleneck. Let's go deeper."

---

### 2b — Bottleneck analysis

**Type in Claude:**
```
Where are the biggest bottlenecks in the process right now? Which steps should we prioritize for automation?
```

**What Claude will surface:**
- AML screening: 4 dossiers waiting, 50% breach rate, fully automatable
- Compliance review: queue building, human capacity constraint
- Document collection: SLA breaches driven by client response time — partially eliminable in agentic world

**You say:**
> "AML screening has a 50% breach rate and is fully automatable via Refinitiv or ComplyAdvantage APIs. An agent can call those APIs, apply the hard rules — sanctions block, PEP escalation — and auto-clear clean results in minutes instead of 8 hours. The human only sees true hits."

> "This is the key insight: we're not just reproducing the existing process. We're identifying which steps become obsolete."

---

### 2c — Drill into a specific dossier (the PEP case)

**Type in Claude:**
```
Tell me everything about Elena Kozlov's dossier. What happened, where is she now, and what needs to happen next?
```

**What Claude will surface:**
- Full audit trail: intake → identity verification → document collection → AML alert (PEP match, Russian Deputy Minister of Finance) → risk score 91/100 HIGH → EDD started 4 days ago
- Currently in Enhanced Due Diligence, 4 days in (120h SLA, not yet breaching)
- Next step: compliance review (senior officer required)
- PEP flag, adverse media elevated

**You say:**
> "This is the full audit trail — every event, every decision, every actor. A compliance officer asking 'why was this client flagged?' gets the complete answer in seconds. No chasing emails, no reading through a spreadsheet. The graph remembers everything."

> "And notice: the EDD path wasn't hardcoded. It was triggered by the risk gate in the graph — risk score ≥ 70 routes automatically to EDD. The graph is the rules engine."

---

### 2d — Start the simulator (live moment)

**You say:**
> "So far this has been a snapshot. Let me make it live."

Open a terminal and run:
```bash
.venv/bin/python src/simulator/simulator.py --interval 20
```

Wait one tick (~20 seconds), then:

**Type in Claude:**
```
What just changed in the pipeline in the last few minutes?
```

Or:
```
List all dossiers and their current step.
```

**You say:**
> "The simulator is now advancing dossiers through the process graph in real time — following the exact same graph topology we just looked at. The graph is not just documentation. It's the execution engine."

---

## Act 3 — The Agentic Transformation (8 min)

**Type in Claude:**
```
If we automated all the steps that can be handled by AI agents, what would the process look like? What percentage of lead time could be eliminated?
```

**What Claude will surface:**
- 7 automatable steps totalling ~124h of SLA
- 3 remaining human steps: ~152h total (mostly EDD at 120h for high-risk cases)
- For low/medium risk clients (the majority): only compliance review + account setup remain — lead time collapses from days to hours
- Specific elimination candidates: document collection (fetch from registries), AML screening (API calls), identity verification (eIDAS), account setup (system APIs)

**You say:**
> "For a standard low-risk client — the majority of your volume — the onboarding lead time goes from 5-7 days to same-day. The human steps that remain shift from execution to supervision: compliance officers validate instead of process."

> "This is the difference between automation and agentic transformation. Automation speeds up existing steps. Agentic transformation eliminates them."

---

**Type in Claude:**
```
What would a fully agentic KYC process look like? Which human touchpoints would remain, and why?
```

Let Claude reason freely here. It will typically produce a clean before/after comparison.

**You say:**
> "Three human touchpoints remain — and they remain for the right reasons: regulatory accountability, judgment under uncertainty, and the 'fit and proper' assessment that no algorithm can own. Everything else is agent territory."

---

## Act 4 — Process Ingestion (5 min)

**You say:**
> "The last thing I want to show you is how new processes get into the graph. Today, your team spends weeks per process — interviews, shadowing, mapping. Here's the alternative."

**Type in Claude:**
```
Here is a process description from an interview transcript. Load it into the graph.

"When a client requests access to a new product, the relationship manager submits a product eligibility form within 24 hours. Legal checks the client's existing agreements and either clears them or flags a conflict within 48 hours. If cleared, the product team runs a 4-hour technical onboarding. If a conflict is flagged, a senior RM and legal counsel meet within 5 business days to resolve it. Once resolved, the process restarts from legal review. When technical onboarding is complete, the client receives access credentials and the RM is notified."
```

**What Claude will do:**
- Calls `ingest_process_description` → Gemini extracts structured process
- Creates step nodes, decision point (cleared vs conflict), transitions, automation annotations
- Returns confirmation with node/edge count

**You say:**
> "That process just went from a paragraph to a graph in under 10 seconds. Steps, decision points, SLA targets, automation potential — all extracted and connected. At scale, your analysts paste in interview notes or procedure documents, and the knowledge layer grows automatically."

> "This is how you go from formalizing one process per week to formalizing dozens in parallel."

---

## Closing (2 min)

**You say:**
> "What you've seen today is Neo4j as the knowledge layer for your KYC transformation — not a new workflow tool, not a replacement for your existing systems."

> "Three things make this different from a standard BPM approach:"

> "**One** — the graph is the process definition AND the execution state. One source of truth for both the declared process and what's actually happening."

> "**Two** — agents consume the graph as context. They don't need hardcoded rules — they read the graph the same way Claude just did."

> "**Three** — the graph learns. Every correction, every SLA breach, every decision gets written back. The institutional knowledge compounds over time."

> "The question isn't whether to build this. The question is which process you start with."

---

## Backup questions (if they push back or want to go deeper)

| Their question | Your prompt to Claude |
|---|---|
| "What about auditability / regulatory?" | `"For the Elena Kozlov dossier, produce a full compliance audit trail suitable for a regulatory review."` |
| "How does this handle process changes?" | `"What would happen to existing dossiers if we added a new Tax & Reg verification step between AML screening and risk assessment?"` |
| "What about data that lives in our existing systems?" | Explain the virtual/federated layer — Neo4j doesn't need to own the data, it navigates to it |
| "How long to deploy?" | Start with one process (KYC individual, low-risk path). 6-8 weeks to production-grade. |
| "What's the integration story with Camunda / our BPMN stack?" | Neo4j is the knowledge layer above the orchestration layer. Camunda executes. Neo4j knows why. |

---

## Reset between runs

```bash
# Stop simulator (Ctrl+C)
.venv/bin/python load_seed.py
# Restart Claude Desktop to clear conversation context
```
