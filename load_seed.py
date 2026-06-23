"""
Loads the KYC seed Cypher files into Neo4j AuraDB in order.
Run once after setting up your .env file.

Usage:
    python load_seed.py
"""

import os
import sys
from pathlib import Path

from dotenv import load_dotenv
from neo4j import GraphDatabase

load_dotenv()

URI = os.getenv("NEO4J_URI")
USER = os.getenv("NEO4J_USER", "neo4j")
PASSWORD = os.getenv("NEO4J_PASSWORD")

SEED_DIR = Path(__file__).parent / "src" / "seed"
SEED_FILES = [
    "01_schema.cypher",
    "02_process.cypher",
    "03_dossiers.cypher",
]


def run_cypher_file(session, path: Path):
    text = path.read_text()

    # Split on semicolons, strip comment lines from each chunk, skip empties
    ok = 0
    for chunk in text.split(";"):
        lines = [l for l in chunk.splitlines() if not l.strip().startswith("//")]
        clean = "\n".join(lines).strip()
        if not clean:
            continue
        try:
            session.run(clean)
            ok += 1
        except Exception as e:
            print(f"  [WARN] Statement failed (may be expected for idempotent MERGEs): {e}")

    return ok


def main():
    print("KYC Demo — Seed Loader")
    print(f"  URI: {URI}")
    print(f"  User: {USER}\n")

    if not URI or not PASSWORD:
        print("ERROR: NEO4J_URI and NEO4J_PASSWORD must be set in .env")
        sys.exit(1)

    driver = GraphDatabase.driver(URI, auth=(USER, PASSWORD))

    try:
        driver.verify_connectivity()
        print("  Neo4j connection: OK\n")
    except Exception as e:
        print(f"  Connection FAILED: {e}")
        sys.exit(1)

    with driver.session() as session:
        for filename in SEED_FILES:
            path = SEED_DIR / filename
            print(f"Loading {filename}...")
            count = run_cypher_file(session, path)
            print(f"  {count} statements executed\n")

    driver.close()
    print("Seed complete. Your KYC graph is ready.")


if __name__ == "__main__":
    main()
