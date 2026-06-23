---
marp: true
theme: neo4j
paginate: true
math: katex
title: KYC Process Intelligence — Neo4j
---

<!-- _class: lead -->

![width:160px](assets/logo-white.png)

# KYC Process Intelligence
### Du processus déclaré à l'intelligence opérationnelle en temps réel

---

<!-- _class: invert hibiscus -->

## Il y a 3 semaines, un dossier est entré dans le pipeline.

<br/>

> Un client corporate. Produit dérivé. Dossier standard.

<br/>

- Le chargé de relation ne sait pas où il en est
- La conformité attend un document — personne n'a relancé
- Le SLA est dépassé depuis 8 jours
- Le client appelle. Encore.

<br/>

> **Ce n'est pas un cas isolé. C'est le quotidien.**

---

<!-- _class: hibiscus -->

## Le KYC : un processus à enjeux critiques

<div style="display:flex; gap:2rem;">
<div>

### La complexité
- 8 à 12 étapes selon le profil client
- 5 équipes impliquées en moyenne
- Dizaines de règles métier et réglementaires
- Documents différents selon type, risque, pays

</div>
<div>

### Le coût de l'erreur
- Amendes réglementaires en **centaines de millions**
- Perte client si délai trop long
- Piste d'audit incomplète = risque lors des contrôles
- Impossibilité de piloter sans visibilité en temps réel

</div>
</div>

---

## Le KYC : une machine à états

```mermaid
%%{init: {"theme": "base", "themeVariables": {"primaryColor": "#E8F3F8", "mainBkg": "#E8F3F8", "nodeBorder": "#0A6190", "primaryBorderColor": "#0A6190", "primaryTextColor": "#014063", "lineColor": "#0A6190", "edgeLabelBackground": "#F5F7FA"}}}%%
flowchart LR
    A["Intake"] --> B["Collecte<br/>documents"]
    B --> C{"Type<br/>client"}
    C -->|corporate| D["Vérification<br/>UBO"]
    C -->|retail| E["AML<br/>Screening"]
    D --> E
    E --> F{"Risque<br/>élevé ?"}
    F -->|oui| G["Comité<br/>conformité"]
    F -->|non| H["Approbation"]
    G --> H
```

*Chaque dossier suit ce graphe. Chaque transition est un événement. Chaque règle s'applique à une étape précise.*

---

<!-- _class: invert -->

## Pourquoi un knowledge layer est indispensable

- **Le processus change** — nouvelles règles, nouvelles exigences réglementaires
- **Les acteurs changent** — équipes, responsabilités, SLA renégociés
- **Les dossiers vivent** — position en temps réel, historique complet, flags de risque
- **L'audit réglementaire exige** — traçabilité bout-en-bout, horodatée, infalsifiable

<br/>

> **Il faut une source de vérité unique, connectée, interrogeable à tout moment.**

---

<!-- _class: dense periwinkle -->

## Pourquoi le graph ?

*Les relations sont au cœur du problème.*

```cypher
MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep)-[:OWNED_BY]->(a:Actor),
      (s)-[:REQUIRES_DOCUMENT]->(doc:DocumentType),
      (s)-[:GOVERNED_BY]->(r:Rule)
WHERE d.sla_breach = true
RETURN d.client_name, s.name, a.name, collect(doc.name), r.description
```

- **Qui** possède quelle étape
- **Quels documents** sont requis pour quel profil client
- **Quelles règles** s'appliquent dans quel contexte
- **Où** est chaque dossier — maintenant

---

<!-- _class: dense forest -->

## Pourquoi Neo4j

<div style="display:flex; gap:2rem;">
<div>

### Fiabilité enterprise
- **ACID** — cohérence transactionnelle garantie
- Haute disponibilité, backups automatiques
- Sécurité : chiffrement, RBAC, conformité SOC 2

</div>
<div>

### Maturité graph-native
- Index-free adjacency — traversées en temps constant
- Cypher — langage déclaratif pour les relations
- Écosystème : Bloom, GDS, APOC

</div>
</div>

<br/>

> **Une base transactionnelle conçue pour les données connectées — pas un SGBDR qu'on force à faire du graph.**

---

<!-- _class: periwinkle -->

## La solution : trois composants

```mermaid
%%{init: {"theme": "base", "themeVariables": {"primaryColor": "#E8EAFF", "mainBkg": "#E8EAFF", "nodeBorder": "#6A82FF", "primaryBorderColor": "#6A82FF", "primaryTextColor": "#0D1240", "lineColor": "#8A9AFF", "edgeLabelBackground": "#F0F1FF"}}}%%
graph LR
    SIM["Simulateur<br/>de fond"] -->|"événements, SLA breaches"| NEO["Neo4j<br/>Graphe d'état"]
    NEO -->|"outils MCP"| CL["Agent Claude<br/>Intelligence opérationnelle"]
    CL -->|"langage naturel"| USR["Opérateur<br/>conformité"]
```

- **Neo4j** — le graphe *est* la machine à états du processus
- **Simulateur** — fait vivre le pipeline en arrière-plan, sans utilisateur connecté
- **Claude via MCP** — interroge le graphe, raisonne, répond

---

<!-- _class: lead -->

![width:120px](assets/logo-white.png)

# Le processus devient vivant.
# L'agent voit tout.

### Démonstration

