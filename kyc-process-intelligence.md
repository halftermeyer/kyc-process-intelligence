---
marp: true
theme: neo4j
paginate: true
math: katex
title: KYC Process Intelligence — Neo4j Knowledge Layer
---

<!-- _class: lead -->

![width:160px](assets/logo-white.png)

# KYC Process Intelligence
### Neo4j as the Knowledge Layer for Agentic Onboarding

Neo4j

---

## Agenda

1. **The Problem** — process formalization at scale
2. **The Solution** — Neo4j as knowledge layer
3. **The Graph Model** — process, dossiers, events
4. **The KYC Process Flow** — DAG with decision gates
5. **Live Operational Intelligence** — SLA, bottlenecks, audit trail
6. **The Agentic Transformation** — before & after
7. **Process Ingestion Pipeline** — text → graph
8. **Beyond KYC** — Credit, ESG, Legal, Tax & Reg

---

<!-- _class: lead hibiscus -->

# The Problem
### Formalizing processes fast enough to automate them

---

<!-- _class: hibiscus -->

## The Challenge: Process Formalization at Scale

<div style="display: flex; gap: 2rem;">
<div>

### Today's approach
- Weekly interviews with domain experts
- Shadowing sessions & note-taking
- Manual decision tree mapping
- One process every **several weeks**

</div>
<div>

### The reality
- Dozens of **heterogeneous processes**
- KYC, Credit, ESG, Legal, Tax & Reg
- Knowledge lives in **people's heads**
- Can't automate what isn't formalized

</div>
</div>

> **The bottleneck is not automation. It's formalization.**

---

<!-- _class: dense hibiscus -->

## The Stakes: Lead Time to Ready-to-Trade

```
Client request
      │
      ▼  ←── KYC (5–15 days)
      │  ←── Credit assessment
      │  ←── Legal review
      │  ←── Tax & Reg checks
      ▼
Ready to Trade
```

- Each workstream involves **multiple teams**, **multiple systems**
- Decision points are informal, undocumented, inconsistent
- **Agentic AI cannot act on what it cannot see**

> **Goal: drastically reduce lead time through structured, automatable process knowledge.**

---

<!-- _class: lead -->

# The Solution
### Neo4j as the Knowledge Layer

---

## Neo4j as the Knowledge Layer

```mermaid
%%{init: {"theme": "base", "themeVariables": {"primaryColor": "#E8F3F8", "mainBkg": "#E8F3F8", "nodeBorder": "#0A6190", "primaryBorderColor": "#0A6190", "primaryTextColor": "#014063", "lineColor": "#0A6190", "edgeLabelBackground": "#F5F7FA"}}}%%
graph TD
    PD["Process Definition<br/>Steps · Rules · Decisions"]
    OD["Operational Data<br/>Dossiers · Events · SLAs"]
    KL["Neo4j<br/>Knowledge Layer"]
    AG["AI Agents<br/>Background Processing"]
    CL["Claude / LLM<br/>Human Interface"]

    PD --> KL
    OD --> KL
    KL --> AG
    KL --> CL
    AG -->|writes back| KL
    CL -->|queries| KL
```

> **One graph. Declared process + live execution state + agent memory.**

---


<!-- _class: dense -->
## Three Planes Working Together

<div style="display: flex; gap: 2rem;">
<div>

### Process Plane
- Steps, transitions, rules
- Document requirements
- Actor ownership & SLAs
- Decision point logic

</div>
<div>

### Operational Plane
- Live dossier positions
- Event audit trail
- SLA breach detection
- Risk scores & flags

</div>
</div>

<div style="display: flex; gap: 2rem; margin-top: 1rem;">
<div>

### Intelligence Plane
- Claude reasons over both planes
- Agents advance dossiers following the graph
- No hardcoded logic — the **graph is the state machine**

</div>
</div>

---

<!-- _class: lead periwinkle -->

# The Graph Model
### Nodes, relationships, and what they encode

---

<!-- _class: periwinkle -->

## Core Node Types

<div style="display: flex; gap: 2rem;">
<div>

### Process definition
- `ProcessStep` — a step in the flow
- `DecisionPoint` — a branching gate
- `Actor` — team responsible for a step
- `Rule` — a business rule or constraint
- `DocumentType` — required document

</div>
<div>

### Execution state
- `Dossier` — one client onboarding case
- `Client` — the entity being onboarded
- `Event` — something that happened

</div>
</div>

---

<!-- _class: periwinkle -->

## Key Relationships

```mermaid
%%{init: {"theme": "base", "themeVariables": {"primaryColor": "#E8EAFF", "mainBkg": "#E8EAFF", "nodeBorder": "#6A82FF", "primaryBorderColor": "#6A82FF", "primaryTextColor": "#0D1240", "lineColor": "#8A9AFF", "edgeLabelBackground": "#F0F1FF"}}}%%
graph LR
    S1["ProcessStep"] -->|"LEADS_TO"| S2["ProcessStep"]
    DP["DecisionPoint"] -->|"BRANCH {condition}"| S3["ProcessStep"]
    S1 -->|"OWNED_BY"| A["Actor"]
    S1 -->|"GOVERNED_BY"| R["Rule"]
    S1 -->|"REQUIRES_DOCUMENT"| D["DocumentType"]
    DOS["Dossier"] -->|"CURRENTLY_AT"| S1
    DOS -->|"FOR_CLIENT"| C["Client"]
    DOS -->|"HAS_EVENT"| E["Event"]
```

---

<!-- _class: dense periwinkle -->

## Querying Process State in Cypher

```cypher
// Where is a dossier right now, and who owns that step?
MATCH (d:Dossier {id: 'dos_008'})
      -[:CURRENTLY_AT]->(s:ProcessStep)
      -[:OWNED_BY]->(a:Actor)
RETURN d.client_name, s.name AS step,
       a.name AS owner, d.sla_breach

// Find all bottlenecks: steps with SLA breaches
MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep)
WHERE d.status = 'in_progress'
  AND d.sla_breach = true
WITH s.name AS step, count(d) AS breaches
RETURN step, breaches ORDER BY breaches DESC
```

---

<!-- _class: lead -->

# The KYC Process Flow
### A DAG with two decision gates

---

## KYC Onboarding — End to End

```mermaid
%%{init: {"theme": "base", "themeVariables": {"primaryColor": "#E8F3F8", "mainBkg": "#E8F3F8", "nodeBorder": "#0A6190", "primaryBorderColor": "#0A6190", "primaryTextColor": "#014063", "lineColor": "#0A6190", "edgeLabelBackground": "#F5F7FA"}}}%%
graph LR
    I["Intake"] --> CC["Client<br/>Classification"]
    CC -->|"Individual / Corporate<br/>/ Institutional"| IV["Identity<br/>Verification"]
    IV --> DC["Document<br/>Collection"]
    DC --> AML["AML &<br/>Sanctions"]
    AML --> RA["Risk<br/>Assessment"]
    RA -->|"Low / Medium"| CR["Compliance<br/>Review"]
    RA -->|"High / PEP"| EDD["Enhanced<br/>Due Diligence"]
    EDD --> CR
    CR --> AS["Account<br/>Setup"]
    AS --> RTT["Ready<br/>to Trade ✓"]
```

---

## Two Decision Gates

<div style="display: flex; gap: 2rem;">
<div>

### Gate 1 — Client Type
Routes to the correct document checklist and regulatory track

- `individual` → passport + proof of address
- `corporate` → articles, UBO declaration, financials
- `institutional` → license, regulatory authorization

</div>
<div>

### Gate 2 — Risk Level
Determined by composite risk score (0–100)

- **Score < 40** → Low → direct to Compliance Review
- **Score 40–70** → Medium → direct to Compliance Review
- **Score > 70 or PEP** → High → **Enhanced Due Diligence required**

</div>
</div>

---


<!-- _class: dense -->
## SLA Budget per Step

| Step | SLA | Owner | Automatable |
|---|---|---|---|
| Intake | 4h | Front Office | ✅ |
| Identity Verification | 24h | KYC Ops | ✅ |
| Document Collection | 72h | KYC Ops | ✅ |
| AML & Sanctions | 8h | AML Team | ✅ |
| Risk Assessment | 8h | Risk Mgmt | ⚠️ partial |
| Enhanced Due Diligence | 120h | Compliance | ⚠️ partial |
| Compliance Review | 24h | Compliance | ❌ human |
| Account Setup | 8h | IT Ops | ✅ |

*Total standard path (low risk): **~148h → compressible to same-day***

---

<!-- _class: lead marigold -->

# Live Operational Intelligence
### SLA tracking · Bottleneck detection · Audit trail

---

<!-- _class: marigold -->

## What Claude Sees — Live Pipeline

Claude has MCP tools giving it direct read/write access to the graph:

| Tool | What it does |
|---|---|
| `get_process_map` | Full process definition, SLAs, automation posture |
| `list_dossiers` | Filter by step, risk level, SLA breach |
| `get_dossier_status` | Full history + next steps for one dossier |
| `find_bottlenecks` | Steps with most dossiers + breach rates |
| `get_step_details` | Rules, doc requirements, current queue |
| `get_automation_candidates` | Business case for agentic transformation |
| `ingest_process_description` | Text → structured graph (LLM-powered) |

---

<!-- _class: dense marigold -->

## Bottleneck Detection — Live Example

> *"Which dossiers are breaching their SLA right now?"*

Claude calls `find_bottlenecks` → traverses the graph → returns:

- **AML Screening**: 4 dossiers waiting, **50% breach rate**
  → Vanguard Reinsurance (48h overdue), Nordvik Pension Fund (36h overdue)
- **EDD**: Atlas Infrastructure Fund stuck for **6 days**
- **Compliance Review**: Iberian Logistics — capacity constraint
- **Document Collection**: Crescendo Media — client not responding

> **Two dossiers breaching simultaneously at AML = structural bottleneck, not a one-off.**

---

<!-- _class: dense marigold -->

## Dossier Audit Trail — The PEP Case

> *"Tell me everything about Elena Kozlov's dossier."*

```
18 days ago  Intake registered — Private Banking onboarding
16 days ago  Identity verified — passport valid until 2028
14 days ago  All documents received and validated
12 days ago  AML ALERT — PEP match: former Deputy Minister
             of Finance (Russia). Sanctions: clear.
             Adverse media: elevated.
10 days ago  Risk score: 91/100 — HIGH
             PEP + Russian political exposure → EDD mandatory
 4 days ago  EDD initiated. Senior compliance officer assigned.
             Source of wealth investigation in progress.
```

> **Complete audit trail. Every decision, every actor, every timestamp — in the graph.**

---

<!-- _class: lead periwinkle -->

# The Agentic Transformation
### Which steps survive in an agentic world?

---

<!-- _class: dense periwinkle -->

## Before & After: Standard Low-Risk Client

<div style="display: flex; gap: 2rem;">
<div>

### Today (human-driven)
- Intake: analyst registers dossier manually
- Identity: analyst queries registries
- Documents: analyst emails client, waits
- AML: analyst runs screening tool, reads report
- Risk: analyst scores, manager approves
- Compliance: officer reviews full dossier
- Account setup: IT tickets across systems

**5–7 business days**

</div>
<div>

### Agentic world
- Intake: agent parses inbound request ✅
- Identity: agent queries eIDAS / registries ✅
- Documents: agent fetches from public sources ✅
- AML: agent calls Refinitiv / ComplyAdvantage ✅
- Risk: automated scoring, human sign-off ⚠️
- Compliance: agent pre-populates checklist, human decides ⚠️
- Account setup: agent calls system APIs ✅

**Same day**

</div>
</div>

---

<!-- _class: dense periwinkle -->

## What Survives — And Why

Three steps remain human-mandatory:

<div style="display: flex; gap: 2rem;">
<div>

### Risk Assessment sign-off
Automated scoring is ready — but regulatory accountability requires a named individual to own the classification decision.

</div>
<div>

### Compliance Review
Final onboarding decision (approve / reject) carries legal weight. Humans validate; agents prepare.

</div>
</div>

### Enhanced Due Diligence
Agent can compile the report from open sources. Senior analyst adds qualitative judgment on source of wealth credibility.

> **The shift: from execution to supervision. Humans stop doing; they start deciding.**

---

<!-- _class: invert periwinkle -->

## The Lead Time Equation

Total SLA across automatable steps: **~116h**
Total SLA across human-mandatory steps: **~152h** *(dominated by EDD at 120h for high-risk)*

For **low/medium risk clients** (majority of volume):
- EDD not triggered
- Human steps = Risk sign-off (8h) + Compliance review (24h) + Account setup (8h)

$$\text{Lead time reduction} \approx \frac{116}{116 + 32} \approx 78\%$$

> **For standard clients: 5-day process becomes same-day.**

---

<!-- _class: lead forest -->

# Process Ingestion Pipeline
### From interview notes to graph in seconds

---

<!-- _class: forest -->

## The Scaling Problem

Today's formalization approach:

1. Schedule weekly interview with domain expert
2. Analyst takes notes, draws decision tree
3. Review session, corrections, back-and-forth
4. Manual entry into workflow tool
5. Repeat for **every process variant**

**Result: weeks per process. Dozens of processes. Years of backlog.**

> **What if you could paste in interview notes and get a graph?**

---

<!-- _class: forest -->

## Text → Graph Pipeline

```mermaid
%%{init: {"theme": "base", "themeVariables": {"primaryColor": "#D6ECD8", "mainBkg": "#D6ECD8", "nodeBorder": "#145439", "primaryBorderColor": "#145439", "primaryTextColor": "#0C2B1E", "lineColor": "#6FA646", "edgeLabelBackground": "#F0F6F1"}}}%%
sequenceDiagram
    Analyst->>Claude: Paste interview transcript
    Claude->>Gemini: Extract structured process
    Gemini-->>Claude: Steps + decisions + transitions (JSON)
    Claude->>Neo4j: MERGE process nodes & relationships
    Neo4j-->>Claude: Process loaded (n nodes, m edges)
    Claude-->>Analyst: Graph confirmed + automation analysis
```

---

<!-- _class: dense forest -->

## Live Demo — Trade Review Process

Input (pasted free text):
> *"When a trade is flagged for review, a junior analyst checks the counterparty within 4 hours. If known, it goes to trade validation. If unknown, a senior analyst runs a 24-hour due diligence check. Once cleared, the trade desk validates economics within 2 hours and books the trade."*

Output (in Neo4j, seconds later):
- 4 `ProcessStep` nodes with SLA annotations
- 1 `DecisionPoint` (known vs unknown counterparty)
- Transitions with conditions
- Automation flags auto-annotated by the LLM

> **One paragraph. One graph. Ready to query, track, and automate.**

---

<!-- _class: lead -->

# Beyond KYC
### The same model scales across all onboarding workstreams

---

## Five Workstreams — One Knowledge Layer

| Workstream | Key decision points | Automation potential |
|---|---|---|
| **KYC** | Client type, risk level, PEP | High — registries, AML APIs |
| **Credit** | Credit rating, exposure limits, collateral | Medium — scoring models |
| **ESG** | Carbon footprint, supply chain risk, exclusion lists | High — data providers |
| **Legal** | Jurisdiction, governing law, ISDA/CSA terms | Medium — contract parsing |
| **Tax & Reg** | FATCA/CRS classification, withholding rates | High — rule engines |

> **Each workstream is a process graph. The model is identical. The knowledge compounds.**

---

## The Compounding Knowledge Flywheel

```mermaid
%%{init: {"theme": "base", "themeVariables": {"primaryColor": "#E8F3F8", "mainBkg": "#E8F3F8", "nodeBorder": "#0A6190", "primaryBorderColor": "#0A6190", "primaryTextColor": "#014063", "lineColor": "#0A6190", "edgeLabelBackground": "#F5F7FA"}}}%%
graph LR
    G["Neo4j<br/>Knowledge Layer"]
    A["Agents execute<br/>process steps"]
    H["Humans correct<br/>& approve"]
    T["Decision traces<br/>written back"]
    R["Rules & patterns<br/>emerge"]

    G --> A
    A --> H
    H --> T
    T --> G
    G --> R
    R --> A
```

> **Every correction makes the graph smarter. Institutional knowledge stops living in email threads.**

---

<!-- _class: invert -->

## What You Get — Summary

- **Process as graph** — declared procedure lives in Neo4j, not in Word documents
- **Live operational state** — every dossier position, every SLA breach, in real time
- **Agent-ready** — agents follow the graph as the state machine, no hardcoded logic
- **Human-accessible** — Claude reads the graph the same way a senior analyst would
- **Self-improving** — corrections and decisions write back, compounding intelligence over time

> **Neo4j is not a new workflow tool. It is the knowledge layer that makes your existing processes visible, executable, and improvable.**

---

<!-- _class: lead -->

![width:160px](assets/logo-white.png)

# The question isn't whether to build this.
### It's which process you start with.

**neo4j.com**
