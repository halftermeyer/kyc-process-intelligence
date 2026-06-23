# Demo Prompts — Claude Desktop

Copy-paste ready. Follow the order below.

---

## Act 1 — Process Overview

```
Give me a complete overview of the KYC onboarding process — steps, decision points, owners, SLAs, and which steps can be handled by AI agents.
```

---

## Act 2 — Live Operations

```
Which dossiers are currently breaching their SLA? Give me the details.
```

```
Where are the biggest bottlenecks in the process right now? Which steps should we prioritize for automation?
```

```
Tell me everything about Elena Kozlov's dossier. What happened, where is she now, and what needs to happen next?
```

*(start simulator here)*

```
List all dossiers and their current step.
```

```
For a new corporate client in the financial sector, give me the exact list of documents required at each step of the KYC process — which are mandatory, which depend on risk level, and which would need to be re-collected if the client is flagged as PEP.
```

---

## Act 3 — Agentic Transformation

```
If we automated all the steps that can be handled by AI agents, what would the process look like? What percentage of lead time could be eliminated?
```

```
What would a fully agentic KYC process look like? Which human touchpoints would remain, and why?
```

```
Here is a description of our target agentic KYC process. Load it into the graph as a new process called "KYC Agentique - Cible".

"The intake is automated: an agent collects the client form and immediately triggers document collection via a secure portal. A document verification agent checks completeness and authenticity within 2 hours. AML screening is fully automated via API in under 30 minutes. Risk assessment is handled by an AI model based on all collected data. If the risk is low, the file is automatically approved and the client is notified. If medium or high risk, a compliance analyst reviews within 24 hours and makes the final decision. A human officer retains sign-off for all high-risk cases. The entire low-risk track takes less than 4 hours end-to-end."
```

---

## Act 4 — Process Ingestion

```
Here is a process description from an interview transcript. Load it into the graph.

"When a client requests access to a new product, the relationship manager submits a product eligibility form within 24 hours. Legal checks the client's existing agreements and either clears them or flags a conflict within 48 hours. If cleared, the product team runs a 4-hour technical onboarding. If a conflict is flagged, a senior RM and legal counsel meet within 5 business days to resolve it. Once resolved, the process restarts from legal review. When technical onboarding is complete, the client receives access credentials and the RM is notified."
```

---

## Backup — if they push back

```
For the Elena Kozlov dossier, produce a full compliance audit trail suitable for a regulatory review.
```

```
What would happen to existing dossiers if we added a new Tax & Reg verification step between AML screening and risk assessment?
```

---

## Neo4j Bloom queries (run before switching to Claude)

```cypher
// Process DAG
MATCH (a)-[r:LEADS_TO|BRANCH]->(b)
RETURN a, r, b
```

```cypher
// Live pipeline
MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep)
RETURN d, s
```

```cypher
// SLA breaches
MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep)
WHERE d.sla_breach = true
RETURN d, s
```

```cypher
// Elena Kozlov full subgraph
MATCH path = (d:Dossier {id: 'dos_008'})--{1,2}()
RETURN path
```

```cypher
// AML bottleneck
MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep {id: 'step_aml_screening'})
RETURN d, s
```
