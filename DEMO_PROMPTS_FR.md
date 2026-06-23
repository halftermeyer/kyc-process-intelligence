# Prompts Demo — Claude Desktop (Français)

Prêts à copier-coller. Suivre l'ordre ci-dessous.

---

## Acte 1 — Vue d'ensemble du processus

```
Donne-moi une vue complète du processus d'onboarding KYC — les étapes, les points de décision, les responsables, les SLA, et quelles étapes peuvent être prises en charge par des agents IA.
```

---

## Acte 2 — Opérations en temps réel

```
Quels dossiers sont actuellement en dépassement de SLA ? Donne-moi les détails.
```

```
Quels sont les principaux goulots d'étranglement dans le processus en ce moment ? Quelles étapes devrions-nous prioriser pour l'automatisation ?
```

```
Dis-moi tout sur le dossier d'Elena Kozlov. Que s'est-il passé, où en est-elle aujourd'hui, et que doit-il se passer ensuite ?
```

*(lancer le simulateur ici)*

```
Liste tous les dossiers et leur étape actuelle.
```

```
Pour un nouveau client corporate dans le secteur financier, donne-moi la liste exacte des documents requis à chaque étape du processus KYC — lesquels sont obligatoires, lesquels dépendent du niveau de risque, et lesquels devraient être re-collectés si le client est identifié comme PEP.
```

---

## Acte 3 — La transformation agentique

```
Si on automatisait toutes les étapes qui peuvent être gérées par des agents IA, à quoi ressemblerait le processus ? Quel pourcentage du lead time pourrait être éliminé ?
```

```
À quoi ressemblerait un processus KYC entièrement agentique ? Quels points de contact humains resteraient, et pourquoi ?
```

```
Voici la description de notre processus KYC cible agentique. Charge-le dans le graphe sous le nom "KYC Agentique - Cible".

"L'intake est automatisé : un agent collecte le formulaire client et déclenche immédiatement la collecte des documents via un portail sécurisé. Un agent de vérification documentaire contrôle la complétude et l'authenticité en moins de 2 heures. Le screening AML est entièrement automatisé via API en moins de 30 minutes. L'évaluation des risques est réalisée par un modèle IA sur la base de l'ensemble des données collectées. Si le risque est faible, le dossier est automatiquement approuvé et le client notifié. En cas de risque moyen ou élevé, un analyste conformité instruit le dossier sous 24 heures et prend la décision finale. Un officier humain conserve le pouvoir de signature sur tous les cas à risque élevé. L'ensemble du parcours bas risque prend moins de 4 heures de bout en bout."
```

---

## Acte 4 — Ingestion de processus

```
Voici la description d'un processus issue d'un entretien. Charge-le dans le graphe et décris-en les étapes, les points de décision, les responsables, les SLA, et quelles étapes peuvent être prises en charge par des agents IA.

"Lorsqu'un client demande accès à un nouveau produit, le chargé de relation soumet un formulaire d'éligibilité produit sous 24 heures. Le département juridique vérifie les accords existants du client et valide ou signale un conflit sous 48 heures. Si validé, l'équipe produit effectue un onboarding technique en 4 heures. Si un conflit est signalé, un chargé de relation senior et un juriste se réunissent sous 5 jours ouvrés pour le résoudre. Une fois résolu, le processus reprend depuis la vérification juridique. Lorsque l'onboarding technique est terminé, le client reçoit ses accès et le chargé de relation est notifié."
```

---

## Questions de secours — si la salle pousse

```
Pour le dossier d'Elena Kozlov, génère une piste d'audit conformité complète, telle qu'elle pourrait être présentée lors d'un contrôle réglementaire.
```

```
Que se passerait-il pour les dossiers en cours si on ajoutait une nouvelle étape de vérification Tax & Reg entre le screening AML et l'évaluation des risques ?
```

---

## Requêtes Neo4j Bloom (avant de passer à Claude)

```cypher
// DAG du processus
MATCH (a)-[r:LEADS_TO|BRANCH]->(b)
RETURN a, r, b
```

```cypher
// Pipeline en cours
MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep)
RETURN d, s
```

```cypher
// Dépassements de SLA
MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep)
WHERE d.sla_breach = true
RETURN d, s
```

```cypher
// Sous-graphe complet Elena Kozlov
MATCH path = (d:Dossier {id: 'dos_008'})--{1,2}()
RETURN path
```

```cypher
// Goulot d'étranglement AML
MATCH (d:Dossier)-[:CURRENTLY_AT]->(s:ProcessStep {id: 'step_aml_screening'})
RETURN d, s
```
