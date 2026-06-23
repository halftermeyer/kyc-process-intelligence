// =============================================================
// KYC Process Intelligence Demo — Process Definition
// Models the KYC onboarding process as a graph state machine
// =============================================================

// -------------------------------------------------------------
// ACTORS (teams responsible for each step)
// -------------------------------------------------------------
MERGE (a1:Actor {id: 'actor_front_office'})
  SET a1.name = 'Front Office',
      a1.description = 'Client-facing team that initiates and coordinates onboarding';

MERGE (a2:Actor {id: 'actor_kyc_ops'})
  SET a2.name = 'KYC Operations',
      a2.description = 'Specialist team handling identity verification and document review';

MERGE (a3:Actor {id: 'actor_aml_team'})
  SET a3.name = 'AML & Financial Crime',
      a3.description = 'Screens clients against sanctions lists, PEP databases, adverse media';

MERGE (a4:Actor {id: 'actor_risk'})
  SET a4.name = 'Risk Management',
      a4.description = 'Assesses client risk profile and determines due diligence level';

MERGE (a5:Actor {id: 'actor_compliance'})
  SET a5.name = 'Compliance',
      a5.description = 'Signs off on onboarding decisions — escalates to senior level for high-risk';

MERGE (a6:Actor {id: 'actor_it_ops'})
  SET a6.name = 'IT Operations',
      a6.description = 'Provisions accounts and access rights in core systems';

// -------------------------------------------------------------
// DOCUMENT TYPES
// -------------------------------------------------------------
MERGE (dt1:DocumentType {id: 'doc_national_id'})
  SET dt1.name = 'National ID / Passport',
      dt1.applies_to = ['individual'],
      dt1.mandatory = true;

MERGE (dt2:DocumentType {id: 'doc_proof_address'})
  SET dt2.name = 'Proof of Address',
      dt2.applies_to = ['individual', 'corporate'],
      dt2.mandatory = true;

MERGE (dt3:DocumentType {id: 'doc_articles_incorporation'})
  SET dt3.name = 'Articles of Incorporation',
      dt3.applies_to = ['corporate', 'institutional'],
      dt3.mandatory = true;

MERGE (dt4:DocumentType {id: 'doc_ubo_declaration'})
  SET dt4.name = 'Ultimate Beneficial Owner Declaration',
      dt4.applies_to = ['corporate'],
      dt4.mandatory = true;

MERGE (dt5:DocumentType {id: 'doc_financial_statements'})
  SET dt5.name = 'Audited Financial Statements (last 3 years)',
      dt5.applies_to = ['corporate', 'institutional'],
      dt5.mandatory = true;

MERGE (dt6:DocumentType {id: 'doc_regulatory_license'})
  SET dt6.name = 'Regulatory License / Authorization',
      dt6.applies_to = ['institutional'],
      dt6.mandatory = true;

MERGE (dt7:DocumentType {id: 'doc_source_of_funds'})
  SET dt7.name = 'Source of Funds Declaration',
      dt7.applies_to = ['individual', 'corporate', 'institutional'],
      dt7.mandatory = false,
      dt7.triggered_by = 'medium_or_high_risk';

MERGE (dt8:DocumentType {id: 'doc_edd_report'})
  SET dt8.name = 'Enhanced Due Diligence Report',
      dt8.applies_to = ['individual', 'corporate', 'institutional'],
      dt8.mandatory = false,
      dt8.triggered_by = 'high_risk';

// -------------------------------------------------------------
// BUSINESS RULES
// -------------------------------------------------------------
MERGE (r1:Rule {id: 'rule_pep_escalation'})
  SET r1.name = 'PEP Automatic Escalation',
      r1.description = 'Any client identified as Politically Exposed Person must be escalated to High Risk regardless of other criteria',
      r1.type = 'hard_constraint',
      r1.can_be_automated = true;

MERGE (r2:Rule {id: 'rule_sanctions_block'})
  SET r2.name = 'Sanctions List Block',
      r2.description = 'Any positive match on OFAC, EU, UN sanctions lists results in immediate rejection',
      r2.type = 'hard_constraint',
      r2.can_be_automated = true;

MERGE (r3:Rule {id: 'rule_corporate_ubo'})
  SET r3.name = 'Corporate UBO Threshold',
      r3.description = 'All beneficial owners holding more than 25% must be individually verified',
      r3.type = 'regulatory',
      r3.regulation = 'EU AML Directive 6AMLD',
      r3.can_be_automated = false;

MERGE (r4:Rule {id: 'rule_edd_trigger'})
  SET r4.name = 'Enhanced Due Diligence Trigger',
      r4.description = 'Risk score >= 70 or PEP status triggers mandatory EDD before compliance review',
      r4.type = 'business_rule',
      r4.threshold = 70,
      r4.can_be_automated = false;

MERGE (r5:Rule {id: 'rule_sla_breach'})
  SET r5.name = 'SLA Breach Escalation',
      r5.description = 'Dossier exceeding step SLA by 48h must be escalated to team manager',
      r5.type = 'operational',
      r5.can_be_automated = true;

MERGE (r6:Rule {id: 'rule_doc_expiry'})
  SET r6.name = 'Document Expiry Validation',
      r6.description = 'Identity documents must be valid for at least 6 months from submission date',
      r6.type = 'validation',
      r6.can_be_automated = true;

// -------------------------------------------------------------
// PROCESS STEPS
// -------------------------------------------------------------
MERGE (s1:ProcessStep {id: 'step_intake'})
  SET s1.name = 'Intake & Request Registration',
      s1.description = 'Client onboarding request is registered. Basic client information collected (name, entity type, product interest, relationship manager assigned).',
      s1.sla_hours = 4,
      s1.is_terminal = false,
      s1.can_be_automated = true,
      s1.automation_note = 'Agent can parse inbound email/form, create dossier, assign RM, and trigger next step automatically';

MERGE (s2:ProcessStep {id: 'step_client_classification'})
  SET s2.name = 'Client Classification',
      s2.description = 'Determine client type (Individual / Corporate / Institutional) and applicable regulatory regime. Routes dossier to the correct document collection track.',
      s2.sla_hours = 2,
      s2.is_terminal = false,
      s2.can_be_automated = true,
      s2.automation_note = 'Agent can classify client type from intake form and set the correct document checklist automatically';

MERGE (s3:ProcessStep {id: 'step_identity_verification'})
  SET s3.name = 'Identity Verification',
      s3.description = 'Verify the identity of the client and all relevant associated persons (directors, UBOs). Cross-check against internal databases and public registries.',
      s3.sla_hours = 24,
      s3.is_terminal = false,
      s3.can_be_automated = true,
      s3.automation_note = 'Agent can query eIDAS-compliant identity providers, company registries (SIRENE, Companies House), and cross-reference automatically. Analyst review only needed for exceptions.';

MERGE (s4:ProcessStep {id: 'step_document_collection'})
  SET s4.name = 'Document Collection',
      s4.description = 'Gather all required documents based on client type and jurisdiction. Request missing documents from client. Validate completeness and document expiry.',
      s4.sla_hours = 72,
      s4.is_terminal = false,
      s4.can_be_automated = true,
      s4.automation_note = 'In an agentic world, this step is largely eliminated: the agent fetches documents directly from public registries (Infogreffe, Companies House, SEC EDGAR) and only contacts the client for documents unavailable from public sources.';

MERGE (s5:ProcessStep {id: 'step_aml_screening'})
  SET s5.name = 'AML & Sanctions Screening',
      s5.description = 'Screen client and all associated persons against OFAC, EU, UN sanctions lists. Check PEP databases. Perform adverse media screening. Generate AML risk indicators.',
      s5.sla_hours = 8,
      s5.is_terminal = false,
      s5.can_be_automated = true,
      s5.automation_note = 'Agent can call AML screening APIs (Refinitiv World-Check, ComplyAdvantage) and automatically clear negative results. Only true hits and near-matches require human review.';

MERGE (s6:ProcessStep {id: 'step_risk_assessment'})
  SET s6.name = 'Risk Assessment',
      s6.description = 'Compute a composite risk score based on client type, geography, product, AML signals, and business activity. Score determines the due diligence path: Low / Medium / High.',
      s6.sla_hours = 8,
      s6.is_terminal = false,
      s6.can_be_automated = false,
      s6.automation_note = 'Scoring can be automated — final classification currently requires human sign-off. Candidate for supervised automation once model is validated.';

MERGE (s7:ProcessStep {id: 'step_edd'})
  SET s7.name = 'Enhanced Due Diligence',
      s7.description = 'Deep-dive investigation for High-risk clients. Includes source of wealth/funds analysis, expanded UBO investigation, and senior management interview. Mandatory for PEPs.',
      s7.sla_hours = 120,
      s7.is_terminal = false,
      s7.can_be_automated = false,
      s7.automation_note = 'Partially automatable: agent can compile the EDD report from open sources, leaving human analyst to validate and add qualitative assessment.';

MERGE (s8:ProcessStep {id: 'step_compliance_review'})
  SET s8.name = 'Compliance Review',
      s8.description = 'Compliance officer reviews the complete dossier and renders an onboarding decision: Approve / Approve with conditions / Reject. Senior escalation for High-risk.',
      s8.sla_hours = 24,
      s8.is_terminal = false,
      s8.can_be_automated = false,
      s8.automation_note = 'Decision support tool: agent can pre-populate review checklist, flag discrepancies, and propose decision with rationale. Final decision remains with human compliance officer.';

MERGE (s9:ProcessStep {id: 'step_account_setup'})
  SET s9.name = 'Account & System Provisioning',
      s9.description = 'Create client accounts in core banking system, assign LEI if needed, configure product access, set up reporting and limit structures, notify relevant business lines.',
      s9.sla_hours = 8,
      s9.is_terminal = false,
      s9.can_be_automated = true,
      s9.automation_note = 'Agent can execute all provisioning steps via system APIs once compliance approval is granted. Zero human intervention required for standard configurations.';

MERGE (s10:ProcessStep {id: 'step_ready_to_trade'})
  SET s10.name = 'Ready to Trade',
      s10.description = 'Client is fully onboarded and operational. Relationship Manager notified. KYC review date scheduled (12 or 36 months depending on risk level).',
      s10.sla_hours = 0,
      s10.is_terminal = true,
      s10.can_be_automated = true;

// -------------------------------------------------------------
// DECISION POINTS
// -------------------------------------------------------------
MERGE (dp1:DecisionPoint {id: 'dp_client_type'})
  SET dp1.name = 'Client Type Routing',
      dp1.description = 'Routes the dossier based on client entity type. Determines which document checklist applies and which regulatory track to follow.',
      dp1.branches = ['individual', 'corporate', 'institutional'];

MERGE (dp2:DecisionPoint {id: 'dp_risk_level'})
  SET dp2.name = 'Risk Level Gate',
      dp2.description = 'Based on the risk score, determines whether Enhanced Due Diligence is required before compliance review.',
      dp2.branches = ['low_medium', 'high'];

// -------------------------------------------------------------
// PROCESS FLOW (edges)
// -------------------------------------------------------------

MATCH (a:ProcessStep {id: 'step_intake'}), (b:DecisionPoint {id: 'dp_client_type'})
MERGE (a)-[:LEADS_TO {order: 1}]->(b);

MATCH (dp:DecisionPoint {id: 'dp_client_type'}), (s:ProcessStep {id: 'step_identity_verification'})
MERGE (dp)-[:BRANCH {condition: 'individual', label: 'Individual Client'}]->(s);

MATCH (dp:DecisionPoint {id: 'dp_client_type'}), (s:ProcessStep {id: 'step_identity_verification'})
MERGE (dp)-[:BRANCH {condition: 'corporate', label: 'Corporate Client'}]->(s);

MATCH (dp:DecisionPoint {id: 'dp_client_type'}), (s:ProcessStep {id: 'step_identity_verification'})
MERGE (dp)-[:BRANCH {condition: 'institutional', label: 'Institutional Client'}]->(s);

MATCH (a:ProcessStep {id: 'step_identity_verification'}), (b:ProcessStep {id: 'step_document_collection'})
MERGE (a)-[:LEADS_TO {order: 1}]->(b);

MATCH (a:ProcessStep {id: 'step_document_collection'}), (b:ProcessStep {id: 'step_aml_screening'})
MERGE (a)-[:LEADS_TO {order: 1}]->(b);

MATCH (a:ProcessStep {id: 'step_aml_screening'}), (b:ProcessStep {id: 'step_risk_assessment'})
MERGE (a)-[:LEADS_TO {order: 1}]->(b);

MATCH (a:ProcessStep {id: 'step_risk_assessment'}), (b:DecisionPoint {id: 'dp_risk_level'})
MERGE (a)-[:LEADS_TO {order: 1}]->(b);

MATCH (dp:DecisionPoint {id: 'dp_risk_level'}), (s:ProcessStep {id: 'step_compliance_review'})
MERGE (dp)-[:BRANCH {condition: 'low_medium', label: 'Low / Medium Risk — Direct to Compliance'}]->(s);

MATCH (dp:DecisionPoint {id: 'dp_risk_level'}), (s:ProcessStep {id: 'step_edd'})
MERGE (dp)-[:BRANCH {condition: 'high', label: 'High Risk / PEP — EDD Required'}]->(s);

MATCH (a:ProcessStep {id: 'step_edd'}), (b:ProcessStep {id: 'step_compliance_review'})
MERGE (a)-[:LEADS_TO {order: 1}]->(b);

MATCH (a:ProcessStep {id: 'step_compliance_review'}), (b:ProcessStep {id: 'step_account_setup'})
MERGE (a)-[:LEADS_TO {order: 1}]->(b);

MATCH (a:ProcessStep {id: 'step_account_setup'}), (b:ProcessStep {id: 'step_ready_to_trade'})
MERGE (a)-[:LEADS_TO {order: 1}]->(b);

// -------------------------------------------------------------
// ACTOR OWNERSHIP
// -------------------------------------------------------------

MATCH (s:ProcessStep {id: 'step_intake'}), (a:Actor {id: 'actor_front_office'})
MERGE (s)-[:OWNED_BY]->(a);

MATCH (s:ProcessStep {id: 'step_identity_verification'}), (a:Actor {id: 'actor_kyc_ops'})
MERGE (s)-[:OWNED_BY]->(a);

MATCH (s:ProcessStep {id: 'step_document_collection'}), (a:Actor {id: 'actor_kyc_ops'})
MERGE (s)-[:OWNED_BY]->(a);

MATCH (s:ProcessStep {id: 'step_aml_screening'}), (a:Actor {id: 'actor_aml_team'})
MERGE (s)-[:OWNED_BY]->(a);

MATCH (s:ProcessStep {id: 'step_risk_assessment'}), (a:Actor {id: 'actor_risk'})
MERGE (s)-[:OWNED_BY]->(a);

MATCH (s:ProcessStep {id: 'step_edd'}), (a:Actor {id: 'actor_compliance'})
MERGE (s)-[:OWNED_BY]->(a);

MATCH (s:ProcessStep {id: 'step_compliance_review'}), (a:Actor {id: 'actor_compliance'})
MERGE (s)-[:OWNED_BY]->(a);

MATCH (s:ProcessStep {id: 'step_account_setup'}), (a:Actor {id: 'actor_it_ops'})
MERGE (s)-[:OWNED_BY]->(a);

MATCH (s:ProcessStep {id: 'step_ready_to_trade'}), (a:Actor {id: 'actor_front_office'})
MERGE (s)-[:OWNED_BY]->(a);

// -------------------------------------------------------------
// DOCUMENT REQUIREMENTS PER STEP
// -------------------------------------------------------------

MATCH (s:ProcessStep {id: 'step_document_collection'}), (dt:DocumentType {id: 'doc_national_id'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'individual'}]->(dt);

MATCH (s:ProcessStep {id: 'step_document_collection'}), (dt:DocumentType {id: 'doc_proof_address'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'individual'}]->(dt);

MATCH (s:ProcessStep {id: 'step_document_collection'}), (dt:DocumentType {id: 'doc_articles_incorporation'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'corporate'}]->(dt);

MATCH (s:ProcessStep {id: 'step_document_collection'}), (dt:DocumentType {id: 'doc_ubo_declaration'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'corporate'}]->(dt);

MATCH (s:ProcessStep {id: 'step_document_collection'}), (dt:DocumentType {id: 'doc_financial_statements'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'corporate'}]->(dt);

MATCH (s:ProcessStep {id: 'step_document_collection'}), (dt:DocumentType {id: 'doc_articles_incorporation'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'institutional'}]->(dt);

MATCH (s:ProcessStep {id: 'step_document_collection'}), (dt:DocumentType {id: 'doc_financial_statements'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'institutional'}]->(dt);

MATCH (s:ProcessStep {id: 'step_document_collection'}), (dt:DocumentType {id: 'doc_regulatory_license'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'institutional'}]->(dt);

MATCH (s:ProcessStep {id: 'step_edd'}), (dt:DocumentType {id: 'doc_source_of_funds'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'individual'}]->(dt);

MATCH (s:ProcessStep {id: 'step_edd'}), (dt:DocumentType {id: 'doc_source_of_funds'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'corporate'}]->(dt);

MATCH (s:ProcessStep {id: 'step_edd'}), (dt:DocumentType {id: 'doc_source_of_funds'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'institutional'}]->(dt);

MATCH (s:ProcessStep {id: 'step_edd'}), (dt:DocumentType {id: 'doc_edd_report'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'individual'}]->(dt);

MATCH (s:ProcessStep {id: 'step_edd'}), (dt:DocumentType {id: 'doc_edd_report'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'corporate'}]->(dt);

MATCH (s:ProcessStep {id: 'step_edd'}), (dt:DocumentType {id: 'doc_edd_report'})
MERGE (s)-[:REQUIRES_DOCUMENT {client_type: 'institutional'}]->(dt);

// -------------------------------------------------------------
// RULE ATTACHMENTS
// -------------------------------------------------------------

MATCH (s:ProcessStep {id: 'step_aml_screening'}), (r:Rule {id: 'rule_pep_escalation'})
MERGE (s)-[:GOVERNED_BY]->(r);

MATCH (s:ProcessStep {id: 'step_aml_screening'}), (r:Rule {id: 'rule_sanctions_block'})
MERGE (s)-[:GOVERNED_BY]->(r);

MATCH (s:ProcessStep {id: 'step_document_collection'}), (r:Rule {id: 'rule_corporate_ubo'})
MERGE (s)-[:GOVERNED_BY]->(r);

MATCH (s:ProcessStep {id: 'step_document_collection'}), (r:Rule {id: 'rule_doc_expiry'})
MERGE (s)-[:GOVERNED_BY]->(r);

MATCH (s:ProcessStep {id: 'step_risk_assessment'}), (r:Rule {id: 'rule_edd_trigger'})
MERGE (s)-[:GOVERNED_BY]->(r);

MATCH (s:ProcessStep {id: 'step_intake'}), (r:Rule {id: 'rule_sla_breach'})
MERGE (s)-[:GOVERNED_BY]->(r);
