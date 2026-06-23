"""
KYC Process Intelligence Demo — MCP Server

Exposes the Neo4j KYC graph as tools for Claude.
Claude can reason over live process state, identify bottlenecks,
explain decisions, and ingest new process descriptions.

Install in Claude Desktop:
    See README or ask Claude Code to run the install script.
"""

import json
import os
import uuid

from dotenv import load_dotenv
from mcp.server.fastmcp import FastMCP
from neo4j import GraphDatabase

load_dotenv()

NEO4J_URI = os.getenv("NEO4J_URI", "bolt://localhost:7687")
NEO4J_USER = os.getenv("NEO4J_USER", "neo4j")
NEO4J_PASSWORD = os.getenv("NEO4J_PASSWORD", "password")
ANTHROPIC_API_KEY = os.getenv("ANTHROPIC_API_KEY", "")
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY", "")

mcp = FastMCP("KYC Process Intelligence")

_driver = None


def get_driver():
    global _driver
    if _driver is None:
        _driver = GraphDatabase.driver(NEO4J_URI, auth=(NEO4J_USER, NEO4J_PASSWORD))
    return _driver


def run_query(query: str, params: dict = None):
    with get_driver().session() as session:
        result = session.run(query, params or {})
        return result.data()


# =============================================================
# TOOL 1 — Process map
# =============================================================
@mcp.tool()
def get_process_map() -> str:
    """
    Returns the full KYC onboarding process as a structured map:
    all steps, decision points, transitions, owners, SLAs, and
    which steps can be automated by AI agents.
    Use this to understand the end-to-end process before diving into specifics.
    """
    steps = run_query("""
        MATCH (s:ProcessStep)
        OPTIONAL MATCH (s)-[:OWNED_BY]->(a:Actor)
        RETURN s.id AS id, s.name AS name, s.description AS description,
               s.sla_hours AS sla_hours, s.is_terminal AS is_terminal,
               s.can_be_automated AS can_be_automated,
               s.automation_note AS automation_note,
               a.name AS owner
        ORDER BY s.id
    """)

    transitions = run_query("""
        MATCH (s:ProcessStep)-[r:LEADS_TO]->(next)
        RETURN s.id AS from_step, s.name AS from_name,
               next.id AS to_id, next.name AS to_name, labels(next) AS to_type
    """)

    branches = run_query("""
        MATCH (dp:DecisionPoint)-[b:BRANCH]->(s:ProcessStep)
        RETURN dp.id AS decision_point, dp.name AS dp_name,
               b.condition AS condition, b.label AS label,
               s.id AS target_step, s.name AS target_name
    """)

    automatable = [s for s in steps if s.get("can_be_automated")]

    output = {
        "process_name": "KYC Client Onboarding",
        "total_steps": len(steps),
        "automatable_steps": len(automatable),
        "steps": steps,
        "transitions": transitions,
        "decision_branches": branches,
    }
    return json.dumps(output, indent=2, default=str)


# =============================================================
# TOOL 2 — List dossiers
# =============================================================
@mcp.tool()
def list_dossiers(
    step_id: str = None,
    overdue_only: bool = False,
    risk_level: str = None,
    limit: int = 20
) -> str:
    """
    List client onboarding dossiers with optional filters.

    Args:
        step_id: Filter by current process step (e.g. 'step_aml_screening').
                 Leave empty to get all in-progress dossiers.
        overdue_only: If True, return only dossiers with SLA breaches.
        risk_level: Filter by risk level: 'low', 'medium', or 'high'.
        limit: Maximum number of dossiers to return (default 20).
    """
    filters = ["d.status = 'in_progress'"]
    params = {"limit": limit}

    if step_id:
        filters.append("d.current_step_id = $step_id")
        params["step_id"] = step_id

    if overdue_only:
        filters.append("d.sla_breach = true")

    if risk_level:
        filters.append("d.risk_level = $risk_level")
        params["risk_level"] = risk_level

    where_clause = " AND ".join(filters)

    results = run_query(f"""
        MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep)
        WHERE {where_clause}
        RETURN d.id AS dossier_id, d.client_name AS client,
               d.client_type AS client_type, d.product AS product,
               s.name AS current_step, d.current_step_id AS step_id,
               d.risk_level AS risk_level, d.risk_score AS risk_score,
               d.sla_breach AS sla_breach, d.pep_flag AS pep_flag,
               d.relationship_manager AS rm,
               d.step_entered_at AS step_entered_at,
               d.created_at AS created_at
        ORDER BY d.sla_breach DESC, d.step_entered_at ASC
        LIMIT $limit
    """, params)

    summary = {
        "total_returned": len(results),
        "filters_applied": {
            "step_id": step_id,
            "overdue_only": overdue_only,
            "risk_level": risk_level,
        },
        "dossiers": results,
    }
    return json.dumps(summary, indent=2, default=str)


# =============================================================
# TOOL 3 — Dossier status
# =============================================================
@mcp.tool()
def get_dossier_status(dossier_id: str) -> str:
    """
    Get the complete status and event history of a specific dossier.
    Shows where the client is in the process, how long they've been there,
    whether they're overdue, and the full audit trail of events.

    Args:
        dossier_id: The dossier ID (e.g. 'dos_008').
    """
    dossier = run_query("""
        MATCH (d:Dossier {id: $id})-[:CURRENTLY_AT]->(s:ProcessStep)
        OPTIONAL MATCH (d)-[:FOR_CLIENT]->(c:Client)
        OPTIONAL MATCH (s)-[:OWNED_BY]->(a:Actor)
        RETURN d.id AS dossier_id, d.client_name AS client,
               d.client_type AS client_type, d.product AS product,
               d.status AS status, s.id AS step_id, s.name AS current_step,
               s.sla_hours AS step_sla_hours, d.sla_breach AS sla_breach,
               d.risk_level AS risk_level, d.risk_score AS risk_score,
               d.pep_flag AS pep_flag,
               d.relationship_manager AS rm,
               a.name AS step_owner,
               s.can_be_automated AS step_automatable,
               s.automation_note AS automation_note,
               d.step_entered_at AS step_entered_at,
               d.created_at AS created_at,
               d.completed_at AS completed_at,
               c.country AS client_country, c.sector AS client_sector
    """, {"id": dossier_id})

    if not dossier:
        return json.dumps({"error": f"Dossier '{dossier_id}' not found."})

    events = run_query("""
        MATCH (d:Dossier {id: $id})-[:HAS_EVENT]->(e:Event)
        RETURN e.type AS event_type, e.step_id AS step_id,
               e.actor AS actor, e.notes AS notes,
               e.timestamp AS timestamp
        ORDER BY e.timestamp ASC
    """, {"id": dossier_id})

    # Get next possible steps
    next_steps = run_query("""
        MATCH (s:ProcessStep {id: $step_id})-[:LEADS_TO]->(next)
        RETURN next.id AS id, next.name AS name, labels(next) AS type
    """, {"step_id": dossier[0].get("step_id", "")})

    result = {
        **dossier[0],
        "event_history": events,
        "next_steps": next_steps,
    }
    return json.dumps(result, indent=2, default=str)


# =============================================================
# TOOL 4 — Bottleneck analysis
# =============================================================
@mcp.tool()
def find_bottlenecks() -> str:
    """
    Identify bottlenecks in the KYC process: which steps have the most
    dossiers waiting, which have the most SLA breaches, and how long
    dossiers are spending at each step on average.
    Use this to prioritize where automation or extra resources would have the most impact.
    """
    by_step = run_query("""
        MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep)
        WHERE d.status = 'in_progress'
        WITH s, count(d) AS total,
             sum(CASE WHEN d.sla_breach = true THEN 1 ELSE 0 END) AS breaches
        OPTIONAL MATCH (s)-[:OWNED_BY]->(a:Actor)
        RETURN s.id AS step_id, s.name AS step_name,
               s.sla_hours AS sla_hours, s.can_be_automated AS automatable,
               a.name AS owner, total AS dossiers_waiting,
               breaches AS sla_breaches,
               round(toFloat(breaches) / total * 100) AS breach_rate_pct
        ORDER BY total DESC
    """)

    totals = run_query("""
        MATCH (d:Dossier)
        RETURN count(CASE WHEN d.status = 'in_progress' THEN 1 END) AS in_progress,
               count(CASE WHEN d.status = 'completed' THEN 1 END) AS completed,
               count(CASE WHEN d.sla_breach = true THEN 1 END) AS total_breaches
    """)

    result = {
        "pipeline_summary": totals[0] if totals else {},
        "bottlenecks_by_step": by_step,
        "insight": (
            "Steps with high dossier counts AND high breach rates are the critical bottlenecks. "
            "Steps marked automatable=true are prime candidates for agentic intervention."
        ),
    }
    return json.dumps(result, indent=2, default=str)


# =============================================================
# TOOL 5 — Step details
# =============================================================
@mcp.tool()
def get_step_details(step_id: str) -> str:
    """
    Get detailed information about a specific process step:
    description, SLA, owner, required documents, governing rules,
    and automation potential.

    Args:
        step_id: The step ID (e.g. 'step_aml_screening', 'step_document_collection').
    """
    step = run_query("""
        MATCH (s:ProcessStep {id: $id})
        OPTIONAL MATCH (s)-[:OWNED_BY]->(a:Actor)
        RETURN s.id AS id, s.name AS name, s.description AS description,
               s.sla_hours AS sla_hours, s.is_terminal AS is_terminal,
               s.can_be_automated AS can_be_automated,
               s.automation_note AS automation_note,
               a.name AS owner, a.description AS owner_description
    """, {"id": step_id})

    if not step:
        return json.dumps({"error": f"Step '{step_id}' not found."})

    docs = run_query("""
        MATCH (s:ProcessStep {id: $id})-[r:REQUIRES_DOCUMENT]->(dt:DocumentType)
        RETURN dt.name AS document, r.client_type AS for_client_type,
               dt.mandatory AS mandatory, dt.triggered_by AS triggered_by
    """, {"id": step_id})

    rules = run_query("""
        MATCH (s:ProcessStep {id: $id})-[:GOVERNED_BY]->(r:Rule)
        RETURN r.name AS rule, r.description AS description,
               r.type AS rule_type, r.can_be_automated AS automatable
    """, {"id": step_id})

    current_dossiers = run_query("""
        MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep {id: $id})
        WHERE d.status = 'in_progress'
        RETURN d.id AS dossier_id, d.client_name AS client,
               d.sla_breach AS sla_breach, d.risk_level AS risk_level
    """, {"id": step_id})

    result = {
        **step[0],
        "required_documents": docs,
        "governing_rules": rules,
        "dossiers_currently_here": current_dossiers,
    }
    return json.dumps(result, indent=2, default=str)


# =============================================================
# TOOL 6 — Automation candidates
# =============================================================
@mcp.tool()
def get_automation_candidates() -> str:
    """
    Returns all process steps that can be partially or fully automated
    by AI agents, with the current volume of dossiers passing through each
    and the estimated automation impact.
    Use this to build the business case for agentic transformation.
    """
    candidates = run_query("""
        MATCH (s:ProcessStep)
        WHERE s.can_be_automated = true AND s.is_terminal = false
        OPTIONAL MATCH (s)-[:OWNED_BY]->(a:Actor)
        WITH s, a
        OPTIONAL MATCH (d:Dossier)-[:CURRENTLY_AT]->(s)
        WHERE d.status = 'in_progress'
        WITH s, a, count(d) AS dossiers_waiting
        OPTIONAL MATCH ()-[:CURRENTLY_AT]->(s2:ProcessStep {id: s.id})
        RETURN s.id AS step_id, s.name AS step_name,
               s.sla_hours AS sla_hours,
               s.automation_note AS how_to_automate,
               a.name AS current_owner,
               dossiers_waiting
        ORDER BY s.sla_hours DESC
    """)

    manual_steps = run_query("""
        MATCH (s:ProcessStep)
        WHERE s.can_be_automated = false AND s.is_terminal = false
        RETURN s.id AS step_id, s.name AS step_name,
               s.sla_hours AS sla_hours,
               s.automation_note AS partial_automation_note
    """)

    total_automatable_sla = sum(s.get("sla_hours", 0) or 0 for s in candidates)
    total_manual_sla = sum(s.get("sla_hours", 0) or 0 for s in manual_steps)

    result = {
        "automatable_steps": candidates,
        "manual_steps_remaining": manual_steps,
        "total_sla_hours_automatable": total_automatable_sla,
        "total_sla_hours_manual": total_manual_sla,
        "potential_lead_time_reduction_pct": round(
            total_automatable_sla / (total_automatable_sla + total_manual_sla) * 100
            if (total_automatable_sla + total_manual_sla) > 0 else 0
        ),
        "narrative": (
            "The steps marked as automatable represent the immediate opportunity. "
            "In a fully agentic pipeline, these steps require zero human intervention for standard cases. "
            "The remaining manual steps (risk assessment sign-off, compliance review, EDD) "
            "shift from execution to supervision — humans validate rather than perform."
        ),
    }
    return json.dumps(result, indent=2, default=str)


# =============================================================
# TOOL 7 — Ingest process from text (LLM-powered)
# =============================================================
@mcp.tool()
def ingest_process_description(
    description: str,
    process_name: str = "New Process",
    owner_team: str = "Operations"
) -> str:
    """
    Extract a structured process graph from a free-text description
    (interview notes, emails, procedure documents) and load it into Neo4j.

    This directly addresses the challenge of scaling process formalization:
    instead of manual mapping sessions, paste in any text and the graph is built automatically.

    Args:
        description: Free-text description of the process (interview notes, emails, etc.).
        process_name: Name for this process variant in the graph.
        owner_team: Team responsible for this process.
    """
    if not ANTHROPIC_API_KEY and not GEMINI_API_KEY:
        return json.dumps({
            "error": "No LLM API key configured.",
            "hint": "Set ANTHROPIC_API_KEY or GEMINI_API_KEY in your .env file."
        })

    extraction_prompt = f"""You are a process analyst. Extract a structured process definition from the following text.

Return a JSON object with this exact structure:
{{
  "steps": [
    {{
      "id": "unique_snake_case_id",
      "name": "Step Name",
      "description": "What happens in this step",
      "actor": "Team or person responsible",
      "sla_hours": <integer or null>,
      "can_be_automated": <true or false>,
      "automation_note": "How an AI agent could handle this (or null)"
    }}
  ],
  "transitions": [
    {{
      "from": "step_id",
      "to": "step_id",
      "condition": "optional condition (e.g. 'if approved') or null"
    }}
  ],
  "decision_points": [
    {{
      "id": "dp_unique_id",
      "name": "Decision name",
      "after_step": "step_id that leads to this decision",
      "branches": [
        {{"condition": "branch_condition", "label": "Human-readable label", "leads_to": "step_id"}}
      ]
    }}
  ]
}}

Rules:
- Extract ALL steps mentioned, even implicitly
- Infer SLA hours from any time mentions (e.g. "within 24 hours" → 24)
- Mark can_be_automated=true for any step that is repetitive, rule-based, or involves fetching external data
- Return only valid JSON, no markdown

Text to analyze:
\"\"\"
{description}
\"\"\"
"""

    if ANTHROPIC_API_KEY:
        import anthropic as _anthropic
        ac = _anthropic.Anthropic(api_key=ANTHROPIC_API_KEY)
        message = ac.messages.create(
            model="claude-opus-4-6",
            max_tokens=4096,
            messages=[{"role": "user", "content": extraction_prompt}]
        )
        raw = message.content[0].text.strip()
    else:
        from google import genai
        gc = genai.Client(api_key=GEMINI_API_KEY)
        response = gc.models.generate_content(
            model="gemini-2.5-flash",
            contents=extraction_prompt
        )
        raw = response.text.strip()

    # Strip markdown code fences if present
    if raw.startswith("```"):
        raw = raw.split("```")[1]
        if raw.startswith("json"):
            raw = raw[4:]
    raw = raw.strip()

    try:
        process_def = json.loads(raw)
    except json.JSONDecodeError as e:
        return json.dumps({"error": f"LLM returned invalid JSON: {e}", "raw_output": raw})

    # Validate transition IDs against extracted step IDs
    known_step_ids = {s["id"] for s in process_def.get("steps", [])}
    warnings = []
    valid_transitions = []
    for t in process_def.get("transitions", []):
        missing = [sid for sid in [t.get("from"), t.get("to")] if sid not in known_step_ids]
        if missing:
            warnings.append(f"Transition skipped — unknown step ID(s): {missing}")
        else:
            valid_transitions.append(t)

    valid_dp_branches = []
    for dp in process_def.get("decision_points", []):
        after_step = dp.get("after_step")
        if after_step and after_step not in known_step_ids:
            warnings.append(f"Decision point '{dp['id']}' skipped — after_step '{after_step}' not found")
            continue
        valid_branches = []
        for branch in dp.get("branches", []):
            if branch.get("leads_to") not in known_step_ids:
                warnings.append(f"Branch '{branch.get('condition')}' of '{dp['id']}' skipped — target '{branch.get('leads_to')}' not found")
            else:
                valid_branches.append(branch)
        valid_dp_branches.append({**dp, "branches": valid_branches})

    # Write to Neo4j
    process_id = f"proc_{uuid.uuid4().hex[:8]}"
    nodes_created = 0
    edges_created = 0

    try:
        with get_driver().session() as session:
            # Create process root node
            session.run("""
                MERGE (p:ProcessVariant {id: $id})
                SET p.name = $name, p.owner_team = $owner_team,
                    p.created_at = datetime(), p.source = 'ingested_from_text'
            """, id=process_id, name=process_name, owner_team=owner_team)

            # Create steps
            for step in process_def.get("steps", []):
                session.run("""
                    MERGE (s:ProcessStep {id: $id})
                    SET s.name = $name, s.description = $description,
                        s.sla_hours = $sla_hours,
                        s.can_be_automated = $automated,
                        s.automation_note = $note,
                        s.is_terminal = false,
                        s.source_process = $process_id
                    MERGE (actor:Actor {id: $actor_id})
                    SET actor.name = $actor_name
                    MERGE (s)-[:OWNED_BY]->(actor)
                """, id=step["id"], name=step["name"],
                     description=step.get("description", ""),
                     sla_hours=step.get("sla_hours"),
                     automated=step.get("can_be_automated", False),
                     note=step.get("automation_note"),
                     process_id=process_id,
                     actor_id=f"actor_{step.get('actor', owner_team).lower().replace(' ', '_')}",
                     actor_name=step.get("actor", owner_team))
                nodes_created += 1

            # Create transitions
            for t in valid_transitions:
                session.run("""
                    MATCH (a:ProcessStep {id: $from_id})
                    MATCH (b:ProcessStep {id: $to_id})
                    MERGE (a)-[:LEADS_TO {condition: $condition}]->(b)
                """, from_id=t["from"], to_id=t["to"],
                     condition=t.get("condition") or "")
                edges_created += 1

            # Create decision points
            for dp in valid_dp_branches:
                session.run("""
                    MERGE (d:DecisionPoint {id: $id})
                    SET d.name = $name
                """, id=dp["id"], name=dp["name"])

                after_step = dp.get("after_step")
                if after_step:
                    session.run("""
                        MATCH (s:ProcessStep {id: $step_id})
                        MATCH (dp:DecisionPoint {id: $dp_id})
                        MERGE (s)-[:LEADS_TO]->(dp)
                    """, step_id=after_step, dp_id=dp["id"])

                for branch in dp.get("branches", []):
                    session.run("""
                        MATCH (dp:DecisionPoint {id: $dp_id})
                        MATCH (s:ProcessStep {id: $step_id})
                        MERGE (dp)-[:BRANCH {condition: $condition, label: $label}]->(s)
                    """, dp_id=dp["id"], step_id=branch["leads_to"],
                         condition=branch["condition"], label=branch.get("label", ""))
                    edges_created += 1

    except Exception as e:
        return json.dumps({
            "error": f"Neo4j write failed: {str(e)}",
            "extracted_structure": process_def,
            "hint": "The process was extracted successfully but could not be written to the graph."
        }, indent=2)

    result = {
        "status": "success" if not warnings else "partial",
        "process_id": process_id,
        "process_name": process_name,
        "nodes_created": nodes_created,
        "edges_created": edges_created,
        "extracted_structure": process_def,
        "message": f"Process '{process_name}' loaded into the graph with {nodes_created} steps and {edges_created} transitions."
    }
    if warnings:
        result["warnings"] = warnings
        result["message"] += f" {len(warnings)} transition(s) could not be created due to ID mismatches — see warnings."
    return json.dumps(result, indent=2)


# =============================================================
# Entry point
# =============================================================
if __name__ == "__main__":
    mcp.run(transport="stdio")
