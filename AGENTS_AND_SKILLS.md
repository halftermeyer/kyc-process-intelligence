# Agents & Skills — KYC Process Intelligence

---

## Vue d'ensemble

L'architecture repose sur deux types de composants actifs :

- **MCP Server** — expose des outils à Claude (interface humaine, foreground)
- **Simulator** — agent de fond qui fait vivre le pipeline sans utilisateur connecté

---

## 1. MCP Server — `src/mcp/server.py`

Serveur FastMCP qui connecte Claude Desktop à Neo4j AuraDB.
Claude appelle ces outils comme un agent appellerait des fonctions.

### `get_process_map`

**Rôle** : Retourne la définition complète du processus KYC — étapes, points de décision, transitions, SLA, propriétaires, posture d'automatisation.

**Quand l'utiliser** : En ouverture de démo, ou quand on veut comprendre le processus déclaré.

**Source** : Nœuds `ProcessStep`, `DecisionPoint`, `Actor`, relations `LEADS_TO`, `BRANCH`, `OWNED_BY`.

**Exemple de prompt** :
> *"Donne-moi une vue complète du processus d'onboarding KYC."*

---

### `list_dossiers`

**Rôle** : Liste les dossiers en cours avec filtres optionnels.

**Paramètres** :
| Paramètre | Type | Description |
|---|---|---|
| `step_id` | string | Filtrer par étape (ex: `step_aml_screening`) |
| `overdue_only` | bool | Uniquement les dossiers en dépassement SLA |
| `risk_level` | string | `low`, `medium` ou `high` |
| `limit` | int | Nombre max de résultats (défaut: 20) |

**Exemple de prompt** :
> *"Quels dossiers sont actuellement en dépassement de SLA ?"*

---

### `get_dossier_status`

**Rôle** : Retourne le statut complet d'un dossier : position dans le processus, historique d'événements, prochaines étapes, flags (PEP, SLA breach, risk level).

**Paramètres** :
| Paramètre | Type | Description |
|---|---|---|
| `dossier_id` | string | Ex: `dos_008` |

**Exemple de prompt** :
> *"Dis-moi tout sur le dossier d'Elena Kozlov."*

---

### `find_bottlenecks`

**Rôle** : Identifie les goulots d'étranglement — étapes avec le plus de dossiers en attente, taux de dépassement SLA, capacité vs volume.

**Retourne** : Classement des étapes par nombre de dossiers en attente + taux de breach.

**Exemple de prompt** :
> *"Quels sont les principaux goulots d'étranglement en ce moment ?"*

---

### `get_step_details`

**Rôle** : Détail complet d'une étape : description, SLA, propriétaire, documents requis (par type de client), règles métier applicables, dossiers actuellement présents.

**Paramètres** :
| Paramètre | Type | Description |
|---|---|---|
| `step_id` | string | Ex: `step_document_collection` |

**Exemple de prompt** :
> *"Pour un nouveau client corporate, quels documents faut-il collecter ?"*

---

### `get_automation_candidates`

**Rôle** : Business case pour la transformation agentique — quelles étapes sont automatisables, comment, et quel impact sur le lead time.

**Retourne** : Liste des étapes automatisables avec notes d'automatisation + calcul du pourcentage de lead time récupérable.

**Exemple de prompt** :
> *"Si on automatisait toutes les étapes éligibles, quel serait l'impact sur le lead time ?"*

---

### `ingest_process_description`

**Rôle** : Transforme une description textuelle libre (notes d'entretien, email, document de procédure) en graphe Neo4j structuré — étapes, points de décision, transitions, SLA, flags d'automatisation.

**Paramètres** :
| Paramètre | Type | Description |
|---|---|---|
| `description` | string | Texte libre décrivant le processus |
| `process_name` | string | Nom du processus dans le graphe |
| `owner_team` | string | Équipe responsable |

**LLM utilisé** : Gemini 2.5 Flash (via `google-genai`) si `GEMINI_API_KEY` est défini, sinon Claude (via `anthropic`) si `ANTHROPIC_API_KEY` est défini.

**Cas d'usage clé** : Répondre au problème de passage à l'échelle de la formalisation — au lieu de semaines d'entretiens, coller un paragraphe et obtenir un graphe en secondes.

**Limitation** : Crée uniquement la définition du processus (nœuds `ProcessStep`, `DecisionPoint`, transitions). Ne crée pas de dossiers. Tous les nœuds créés ont `is_terminal = false` — le dernier nœud n'est pas marqué terminal automatiquement.

**Exemple de prompt** :
> *"Voici la description d'un processus issue d'un entretien. Charge-le dans le graphe. [texte libre]"*

---

## 2. Simulator — `src/simulator/simulator.py`

Agent de fond qui simule un environnement opérationnel vivant. Tourne en continu sans utilisateur connecté. Le graphe Neo4j est son unique source de vérité.

### Comportement à chaque tick (défaut : 30 secondes)

**Étape 1 — Détection des dépassements SLA**
- Requête tous les dossiers en cours dont le temps passé à l'étape courante dépasse le SLA de cette étape
- Pour chaque breach détecté : passe `sla_breach = true` sur le dossier + crée un `Event` de type `sla_breach`

**Étape 2 — Avancement de 1 à 3 dossiers**
- Sélectionne aléatoirement un sous-ensemble de dossiers éligibles (en cours, pas à une étape terminale)
- Pour chaque dossier : interroge Neo4j pour trouver la prochaine étape en suivant les relations `LEADS_TO` et `BRANCH`
- Aux points de décision, évalue la condition (`client_type`, `risk_level`, `pep_flag`)
- Met à jour `current_step_id`, `step_entered_at`, supprime l'ancienne relation `CURRENTLY_AT`, crée la nouvelle
- Crée un `Event` de type `step_started` ou `step_completed`

**Étape 3 — Création d'un nouveau dossier (25% de probabilité)**
- Pioche aléatoirement dans un pool de clients fictifs
- Crée un `Client` + un `Dossier` positionné à `step_intake`

### Point clé architectural

> **Le simulateur ne contient aucune logique de processus.**
> Il suit les relations `LEADS_TO` et `BRANCH` dans Neo4j.
> Si le processus change dans le graphe, le simulateur suit automatiquement.
> Le graphe EST la machine à états.

### Périmètre actuel

- Crée uniquement des nouveaux dossiers sur le processus KYC (`step_intake`)
- N'avance que les dossiers liés à des `ProcessStep` avec `is_terminal = false`
- Ne traite pas les processus ingérés via `ingest_process_description` (pas de dossiers associés)

### Commandes

```bash
# Démarrage standard (tick toutes les 30s)
.venv/bin/python src/simulator/simulator.py

# Tick rapide pour la démo
.venv/bin/python src/simulator/simulator.py --interval 10

# Un seul tick puis stop
.venv/bin/python src/simulator/simulator.py --once
```

---

## Évolutions possibles

| Évolution | Complexité | Impact |
|---|---|---|
| Marquer le dernier nœud des processus ingérés comme `is_terminal = true` | Faible | Corrige le bug de boucle infinie sur processus ingérés |
| Spawner des dossiers sur n'importe quel processus (pas seulement KYC) | Faible | Simulator vraiment process-agnostic |
| Outil MCP `update_process_step` pour modifier le graphe sans casser les dossiers en cours | Moyen | Permet la transformation agentique live sans risque |
| Versioning des processus (`ProcessVersion` avec dates d'effectivité) | Élevé | Permet de comparer processus actuel vs cible agentique dans le même graphe |
| Outil MCP `create_dossier` pour créer des dossiers depuis Claude | Faible | Enrichit les démos interactives |
