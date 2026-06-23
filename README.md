# KYC Process Intelligence — Demo

A Neo4j-powered demo showing KYC onboarding as a knowledge graph, with live operational intelligence surfaced through Claude via MCP.

Intentionally generic — reusable for any financial institution.

---

## What was built

### 1. Neo4j Graph — KYC Process + Live Dossiers

The KYC onboarding process is modeled as a graph state machine in Neo4j AuraDB:

**Process definition (declared procedure):**
- 10 `ProcessStep` nodes (Intake → Ready to Trade)
- 2 `DecisionPoint` nodes (client type routing, risk gate)
- 6 `Actor` nodes (teams owning each step)
- 8 `DocumentType` nodes (required per step and client type)
- 6 `Rule` nodes (hard constraints: sanctions block, PEP escalation, UBO threshold, etc.)

**Execution state:**
- 20 `Dossier` nodes pre-seeded at various stages (SLA breaches, PEP case, bottlenecks)
- 15 `Client` nodes
- 15 `Event` nodes (audit trail for key dossiers)

**Key relationships:**
- `LEADS_TO` / `BRANCH` — process flow and decision routing
- `CURRENTLY_AT` — live dossier position in the process
- `HAS_EVENT` — full audit trail per dossier
- `OWNED_BY` / `GOVERNED_BY` / `REQUIRES_DOCUMENT` — process metadata

### 2. MCP Server — Claude gets tools

`src/mcp/server.py` — a FastMCP server exposing 7 tools to Claude Desktop:

| Tool | Description |
|---|---|
| `get_process_map` | Full process definition: steps, SLAs, decision points, automation posture |
| `list_dossiers` | Filter dossiers by step, risk level, SLA breach status |
| `get_dossier_status` | Complete status + event history for one dossier |
| `find_bottlenecks` | Steps with most dossiers waiting + breach rates |
| `get_step_details` | Rules, documents required, current queue at a step |
| `get_automation_candidates` | Business case for agentic transformation |
| `ingest_process_description` | Text → LLM extraction → Neo4j graph (Gemini-powered) |

### 3. Background Simulator

`src/simulator/simulator.py` — runs continuously in the background, simulating a live operations environment:

- Every tick (default 30s): advances 1–3 random dossiers to their next step
- Follows the process graph as the state machine — no hardcoded logic
- Detects and flags SLA breaches
- Occasionally spawns new dossiers
- All changes written to Neo4j as Events

### 4. Seed Loader

`load_seed.py` — loads the 3 Cypher seed files into Neo4j in order. Run before every demo to reset to a clean known state.

### 5. Demo Materials

- `DEMO_SCRIPT.md` — full 30-minute demo script with exact prompts to type into Claude, presenter narration, and backup Q&A
- `kyc-process-intelligence.md` — Marp slide deck (28 slides, Neo4j branded)
- `kyc-process-intelligence.pdf` — built PDF ready to present

---

## File structure

```
demo-context-process/
├── src/
│   ├── seed/
│   │   ├── 01_schema.cypher        # Constraints + indexes
│   │   ├── 02_process.cypher       # KYC process graph definition
│   │   └── 03_dossiers.cypher      # 20 dossiers + clients + events
│   ├── simulator/
│   │   └── simulator.py            # Background event engine
│   └── mcp/
│       └── server.py               # MCP server (7 tools)
├── load_seed.py                    # Seed loader (run before demo)
├── requirements.txt
├── .env                            # Neo4j + API credentials (not committed)
├── .env.example                    # Template
├── DEMO_SCRIPT.md                  # 30-min demo script
├── kyc-process-intelligence.md     # Slide deck source
├── kyc-process-intelligence.pdf    # Slide deck PDF
└── README.md                       # This file
```

---

## Setup

### Prerequisites
- Python 3.11+
- Neo4j AuraDB instance (or local Neo4j)
- Claude Desktop
- Gemini API key (for `ingest_process_description` tool)

### Install

```bash
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
```

### Configure

Copy `.env.example` to `.env` and fill in:

```
NEO4J_URI=neo4j+s://your-instance.databases.neo4j.io
NEO4J_USER=neo4j
NEO4J_PASSWORD=your-password

ANTHROPIC_API_KEY=          # optional — leave empty if using Gemini
GEMINI_API_KEY=your-key     # get free key at aistudio.google.com
```

### Seed the database

```bash
.venv/bin/python load_seed.py
```

### Register MCP server in Claude Desktop

Add to `~/Library/Application Support/Claude/claude_desktop_config.json`:

```json
{
  "mcpServers": {
    "kyc-process-intelligence": {
      "command": "/absolute/path/to/.venv/bin/python",
      "args": ["/absolute/path/to/src/mcp/server.py"],
      "env": {
        "NEO4J_URI": "neo4j+s://...",
        "NEO4J_USER": "neo4j",
        "NEO4J_PASSWORD": "...",
        "GEMINI_API_KEY": "..."
      }
    }
  }
}
```

Restart Claude Desktop. The `kyc-process-intelligence` tools will appear in the hammer menu.

---

## Running a demo

### Reset to clean state

```bash
# Stop simulator if running (Ctrl+C)
.venv/bin/python load_seed.py
# Restart Claude Desktop to clear conversation history
```

### Start the simulator (during demo)

```bash
.venv/bin/python src/simulator/simulator.py --interval 30
# or faster for demo effect:
.venv/bin/python src/simulator/simulator.py --interval 10
```

### Key demo prompts

```
Give me a complete overview of the KYC onboarding process.

Which dossiers are currently breaching their SLA?

Tell me everything about Elena Kozlov's dossier.

Where are the biggest bottlenecks? Which steps should we automate first?

If we automated all eligible steps, what would the lead time look like?

[paste any process description] — load this into the graph.
```

---

## Architecture decisions

**Why MCP instead of a web app?**
The MCP server IS the application — Claude Desktop is the UI. This avoids building a frontend while demonstrating exactly the agentic architecture being sold: a knowledge layer (Neo4j) consumed by an AI agent (Claude).

**Why shared ProcessStep nodes instead of process instances per dossier?**
Dossiers track execution state on the Dossier node (`current_step_id`, `step_entered_at`) and via Event nodes. ProcessStep nodes are the shared process definition. With indexes on `d.current_step_id`, queries by step don't traverse the relationship fan-in. Process instances would add 10x node count with no benefit at demo scale.

**Why is the simulator process-agnostic?**
The simulator queries Neo4j for `LEADS_TO` and `BRANCH` relationships to determine next steps. It has no hardcoded knowledge of the process. If the process graph changes, the simulator follows automatically. This demonstrates that the graph IS the state machine.

**LLM for `ingest_process_description`:**
Uses Gemini 2.5 Flash (via `google-genai` SDK) if `GEMINI_API_KEY` is set, or Anthropic Claude if `ANTHROPIC_API_KEY` is set. Anthropic takes priority if both are set.

---

## Extending the demo

### Add a new workstream (e.g. Credit)

1. Add process steps and decision points to a new Cypher file (same pattern as `02_process.cypher`)
2. Run the loader — the simulator will pick up new steps automatically
3. No MCP server changes needed

### Add new dossiers

```cypher
MERGE (c:Client {id: 'client_new'})
  SET c.name = 'Acme Corp', c.type = 'corporate', c.country = 'FR', c.sector = 'Finance';

MERGE (d:Dossier {id: 'dos_new'})
  SET d.client_id = 'client_new', d.client_name = 'Acme Corp',
      d.client_type = 'corporate', d.product = 'FX',
      d.status = 'in_progress', d.current_step_id = 'step_intake',
      d.step_entered_at = datetime(), d.sla_breach = false,
      d.created_at = datetime(), d.relationship_manager = 'Your Name';

MATCH (d:Dossier {id: 'dos_new'}), (c:Client {id: 'client_new'})
MERGE (d)-[:FOR_CLIENT]->(c);

MATCH (d:Dossier {id: 'dos_new'}), (s:ProcessStep {id: 'step_intake'})
MERGE (d)-[:CURRENTLY_AT]->(s);
```

### Rebuild the slide deck

```bash
cd ~/.cache/neo4j-marp-template
node build.mjs /path/to/kyc-process-intelligence.md --pdf
```

---

## Neo4j instance

- **Instance**: `banking-agentic-process`
- **URI**: `neo4j+s://2be97eda.databases.neo4j.io`
- **Type**: AuraDB Professional — Google Cloud Belgium (europe-west1)
- **Version**: 2026.05
