"""
KYC Process Intelligence Demo — Background Event Simulator

Simulates a live operations environment: dossiers advance through the
KYC process graph, SLA breaches are detected, and new dossiers are created.
The Neo4j graph is the single source of truth for process state.

Usage:
    python simulator.py              # runs with defaults (30s interval)
    python simulator.py --interval 10
    python simulator.py --once       # advance all eligible dossiers once, then exit
"""

import argparse
import os
import random
import time
import uuid
from datetime import datetime, timezone

from dotenv import load_dotenv
from neo4j import GraphDatabase

load_dotenv()

NEO4J_URI = os.getenv("NEO4J_URI", "bolt://localhost:7687")
NEO4J_USER = os.getenv("NEO4J_USER", "neo4j")
NEO4J_PASSWORD = os.getenv("NEO4J_PASSWORD", "password")

# Probability of spawning a new dossier each tick
NEW_DOSSIER_PROBABILITY = 0.25

# Pool of new clients for simulator-generated dossiers
SIMULATED_CLIENTS = [
    {"name": "Arcadia Wealth Partners", "type": "corporate", "country": "Switzerland", "sector": "Asset Management"},
    {"name": "Fatima Al-Rashid", "type": "individual", "country": "UAE", "sector": "Private Wealth"},
    {"name": "Baltic Sea Capital", "type": "institutional", "country": "Finland", "sector": "Pension Fund"},
    {"name": "Rio Verde Commodities", "type": "corporate", "country": "Brazil", "sector": "Commodities"},
    {"name": "Sophia Marchetti", "type": "individual", "country": "Italy", "sector": "Private Wealth"},
    {"name": "Emerald Coast Fund", "type": "institutional", "country": "Ireland", "sector": "Hedge Fund"},
    {"name": "Kyoto Precision Tools", "type": "corporate", "country": "Japan", "sector": "Manufacturing"},
    {"name": "Christoph Baumann", "type": "individual", "country": "Germany", "sector": "Private Wealth"},
]

PRODUCTS = [
    "Equity Derivatives", "Fixed Income", "FX Hedging", "Structured Products",
    "Trade Finance", "Prime Brokerage", "Green Bonds", "Interest Rate Swaps",
]

RELATIONSHIP_MANAGERS = [
    "Sophie Laurent", "Thomas Blanc", "Claire Dubois", "Erik Andersen",
    "Li Wei", "Carlos Mendes", "Giulia Romano", "Ravi Kumar",
]


def get_driver():
    return GraphDatabase.driver(NEO4J_URI, auth=(NEO4J_USER, NEO4J_PASSWORD))


def get_eligible_dossiers(session):
    """Fetch dossiers that can be advanced (in-progress, not at terminal step)."""
    result = session.run("""
        MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep)
        WHERE d.status = 'in_progress'
          AND s.is_terminal = false
        RETURN d.id AS dossier_id, d.client_name AS client_name,
               s.id AS current_step_id, s.name AS current_step_name,
               d.client_type AS client_type, d.pep_flag AS pep_flag,
               d.risk_level AS risk_level, d.risk_score AS risk_score
        ORDER BY d.step_entered_at ASC
    """)
    return result.data()


def get_next_steps(session, current_step_id, client_type, risk_level, pep_flag):
    """
    Follow the process graph to determine next step(s).
    Handles decision points by evaluating branch conditions.
    """
    # Check if current step leads to a decision point or a step directly
    result = session.run("""
        MATCH (s:ProcessStep {id: $step_id})-[:LEADS_TO]->(next)
        RETURN next, labels(next) AS node_labels
    """, step_id=current_step_id)

    records = result.data()
    if not records:
        return None, None

    next_node = records[0]["next"]
    node_labels = records[0]["node_labels"]

    if "DecisionPoint" in node_labels:
        dp_id = next_node["id"]
        return resolve_decision_point(session, dp_id, client_type, risk_level, pep_flag)
    else:
        # Direct step transition
        return next_node["id"], next_node["name"]


def resolve_decision_point(session, dp_id, client_type, risk_level, pep_flag):
    """Evaluate a decision point and return the target step."""
    result = session.run("""
        MATCH (dp:DecisionPoint {id: $dp_id})-[b:BRANCH]->(s:ProcessStep)
        RETURN b.condition AS condition, s.id AS step_id, s.name AS step_name
    """, dp_id=dp_id)

    branches = {r["condition"]: (r["step_id"], r["step_name"]) for r in result.data()}

    if dp_id == "dp_client_type":
        condition = client_type or "individual"
        return branches.get(condition, branches.get("individual"))

    elif dp_id == "dp_risk_level":
        is_high = (risk_level == "high") or (pep_flag is True)
        if is_high:
            return branches.get("high")
        else:
            return branches.get("low_medium")

    return None, None


def compute_risk(dossier):
    """Compute a risk score when the dossier reaches risk_assessment."""
    client_type = dossier.get("client_type", "individual")
    pep_flag = dossier.get("pep_flag", False)

    base_scores = {"individual": 20, "corporate": 40, "institutional": 30}
    score = base_scores.get(client_type, 30)
    score += random.randint(-10, 30)
    if pep_flag:
        score += 40
    score = max(0, min(100, score))

    if score >= 70 or pep_flag:
        level = "high"
    elif score >= 40:
        level = "medium"
    else:
        level = "low"

    return score, level


def advance_dossier(session, dossier):
    """Advance a single dossier to its next process step."""
    dossier_id = dossier["dossier_id"]
    current_step_id = dossier["current_step_id"]
    client_type = dossier.get("client_type", "individual")
    pep_flag = dossier.get("pep_flag", False)
    risk_level = dossier.get("risk_level")

    next_step_id, next_step_name = get_next_steps(
        session, current_step_id, client_type, risk_level, pep_flag
    )

    if not next_step_id:
        print(f"  [SKIP] {dossier['client_name']} — no next step found from {current_step_id}")
        return

    now = datetime.now(timezone.utc).isoformat()
    event_id = f"evt_{uuid.uuid4().hex[:8]}"

    # If entering risk assessment, compute risk score
    risk_score_update = ""
    risk_params = {}
    if next_step_id == "step_risk_assessment" or next_step_id == "step_ready_to_trade":
        if not risk_level:
            score, level = compute_risk(dossier)
            risk_score_update = ", d.risk_score = $risk_score, d.risk_level = $risk_level"
            risk_params = {"risk_score": score, "risk_level": level}
            dossier["risk_level"] = level  # update local copy for terminal check

    # Mark as completed if reaching terminal step
    new_status = "completed" if next_step_id == "step_ready_to_trade" else "in_progress"
    completed_update = ", d.completed_at = $now" if new_status == "completed" else ""

    session.run(f"""
        MATCH (d:Dossier {{id: $dossier_id}})
        MATCH (next_step:ProcessStep {{id: $next_step_id}})
        OPTIONAL MATCH (d)-[r:CURRENTLY_AT]->()
        DELETE r
        MERGE (d)-[:CURRENTLY_AT]->(next_step)
        SET d.current_step_id = $next_step_id,
            d.step_entered_at = datetime(),
            d.sla_breach = false,
            d.status = $new_status
            {risk_score_update}
            {completed_update}
    """, dossier_id=dossier_id, next_step_id=next_step_id,
         new_status=new_status, now=now, **risk_params)

    # Create event
    session.run("""
        MATCH (d:Dossier {id: $dossier_id})
        CREATE (e:Event {
            id: $event_id,
            dossier_id: $dossier_id,
            step_id: $step_id,
            type: $event_type,
            timestamp: datetime(),
            actor: 'System (Simulator)',
            notes: $notes
        })
        CREATE (d)-[:HAS_EVENT]->(e)
    """, dossier_id=dossier_id, event_id=event_id,
         step_id=next_step_id,
         event_type="step_completed" if new_status == "completed" else "step_started",
         notes=f"Advanced to: {next_step_name}")

    status_icon = "DONE" if new_status == "completed" else " --> "
    print(f"  [{status_icon}] {dossier['client_name']}: {dossier['current_step_name']} → {next_step_name}")


def check_sla_breaches(session):
    """Flag dossiers that have exceeded their step SLA."""
    result = session.run("""
        MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep)
        WHERE d.status = 'in_progress'
          AND s.sla_hours > 0
          AND d.sla_breach = false
          AND d.step_entered_at IS NOT NULL
          AND duration.between(d.step_entered_at, datetime()).hours >= s.sla_hours
        RETURN d.id AS dossier_id, d.client_name AS client_name,
               s.name AS step_name, s.sla_hours AS sla_hours
    """)
    breaches = result.data()

    for breach in breaches:
        event_id = f"evt_{uuid.uuid4().hex[:8]}"
        session.run("""
            MATCH (d:Dossier {id: $dossier_id})
            SET d.sla_breach = true
            CREATE (e:Event {
                id: $event_id,
                dossier_id: $dossier_id,
                step_id: $step_id,
                type: 'sla_breach',
                timestamp: datetime(),
                actor: 'System',
                notes: $notes
            })
            CREATE (d)-[:HAS_EVENT]->(e)
        """, dossier_id=breach["dossier_id"], event_id=event_id,
             step_id="step_unknown",
             notes=f"SLA of {breach['sla_hours']}h exceeded at step: {breach['step_name']}. Escalation triggered.")

        print(f"  [SLA!] {breach['client_name']} — SLA breach at {breach['step_name']}")

    return len(breaches)


def create_new_dossier(session):
    """Spawn a new dossier to keep the demo pipeline flowing."""
    client_data = random.choice(SIMULATED_CLIENTS)
    client_id = f"client_sim_{uuid.uuid4().hex[:6]}"
    dossier_id = f"dos_sim_{uuid.uuid4().hex[:6]}"
    product = random.choice(PRODUCTS)
    rm = random.choice(RELATIONSHIP_MANAGERS)

    session.run("""
        CREATE (c:Client {
            id: $client_id, name: $name, type: $type,
            country: $country, sector: $sector
        })
        CREATE (d:Dossier {
            id: $dossier_id,
            client_id: $client_id,
            client_name: $name,
            client_type: $type,
            product: $product,
            status: 'in_progress',
            current_step_id: 'step_intake',
            step_entered_at: datetime(),
            sla_breach: false,
            created_at: datetime(),
            relationship_manager: $rm
        })
        WITH c, d
        MATCH (s:ProcessStep {id: 'step_intake'})
        CREATE (d)-[:FOR_CLIENT]->(c)
        CREATE (d)-[:CURRENTLY_AT]->(s)
        CREATE (e:Event {
            id: $event_id,
            dossier_id: $dossier_id,
            step_id: 'step_intake',
            type: 'dossier_created',
            timestamp: datetime(),
            actor: 'System (Simulator)',
            notes: 'New onboarding request registered'
        })
        CREATE (d)-[:HAS_EVENT]->(e)
    """, client_id=client_id, dossier_id=dossier_id,
         name=client_data["name"], type=client_data["type"],
         country=client_data["country"], sector=client_data["sector"],
         product=product, rm=rm,
         event_id=f"evt_{uuid.uuid4().hex[:8]}")

    print(f"  [NEW ] {client_data['name']} — {product} ({client_data['type']})")


def tick(driver):
    """One simulation tick: check SLAs, advance dossiers, maybe create new ones."""
    print(f"\n[{datetime.now().strftime('%H:%M:%S')}] Simulator tick")

    with driver.session() as session:
        # Check SLA breaches first
        breach_count = check_sla_breaches(session)
        if breach_count == 0:
            print("  [SLA ] All dossiers within SLA")

        # Get eligible dossiers and advance a random subset
        dossiers = get_eligible_dossiers(session)
        if not dossiers:
            print("  [INFO] No eligible dossiers to advance")
        else:
            # Advance 1 to 3 dossiers per tick (keeps it dynamic but not too fast)
            to_advance = random.sample(dossiers, k=min(len(dossiers), random.randint(1, 3)))
            for dossier in to_advance:
                advance_dossier(session, dossier)

        # Maybe spawn a new dossier
        if random.random() < NEW_DOSSIER_PROBABILITY:
            create_new_dossier(session)


def main():
    parser = argparse.ArgumentParser(description="KYC Process Simulator")
    parser.add_argument("--interval", type=int, default=30, help="Seconds between ticks (default: 30)")
    parser.add_argument("--once", action="store_true", help="Run one tick then exit")
    args = parser.parse_args()

    print("KYC Process Simulator starting...")
    print(f"  Neo4j: {NEO4J_URI}")
    print(f"  Interval: {args.interval}s" if not args.once else "  Mode: single tick")

    driver = get_driver()

    try:
        driver.verify_connectivity()
        print("  Neo4j connection: OK\n")
    except Exception as e:
        print(f"  Neo4j connection FAILED: {e}")
        return

    try:
        if args.once:
            tick(driver)
        else:
            while True:
                tick(driver)
                time.sleep(args.interval)
    except KeyboardInterrupt:
        print("\nSimulator stopped.")
    finally:
        driver.close()


if __name__ == "__main__":
    main()
