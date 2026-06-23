// =============================================================
// KYC Process Intelligence Demo — Schema
// Constraints + Indexes
// =============================================================

CREATE CONSTRAINT process_step_id IF NOT EXISTS
  FOR (s:ProcessStep) REQUIRE s.id IS UNIQUE;

CREATE CONSTRAINT decision_point_id IF NOT EXISTS
  FOR (d:DecisionPoint) REQUIRE d.id IS UNIQUE;

CREATE CONSTRAINT actor_id IF NOT EXISTS
  FOR (a:Actor) REQUIRE a.id IS UNIQUE;

CREATE CONSTRAINT document_type_id IF NOT EXISTS
  FOR (dt:DocumentType) REQUIRE dt.id IS UNIQUE;

CREATE CONSTRAINT rule_id IF NOT EXISTS
  FOR (r:Rule) REQUIRE r.id IS UNIQUE;

CREATE CONSTRAINT dossier_id IF NOT EXISTS
  FOR (d:Dossier) REQUIRE d.id IS UNIQUE;

CREATE CONSTRAINT client_id IF NOT EXISTS
  FOR (c:Client) REQUIRE c.id IS UNIQUE;

CREATE INDEX dossier_status IF NOT EXISTS
  FOR (d:Dossier) ON (d.status);

CREATE INDEX dossier_current_step IF NOT EXISTS
  FOR (d:Dossier) ON (d.current_step_id);

CREATE INDEX dossier_client_type IF NOT EXISTS
  FOR (d:Dossier) ON (d.client_type);
