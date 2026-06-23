// =============================================================
// KYC Process Intelligence Demo — Dossiers & Events
// 20 realistic dossiers at various stages, with event history
// =============================================================

// -------------------------------------------------------------
// CLIENTS
// -------------------------------------------------------------
MERGE (c1:Client {id: 'client_001'})
  SET c1.name = 'Meridian Capital Partners', c1.type = 'corporate',
      c1.country = 'UK', c1.sector = 'Asset Management';

MERGE (c2:Client {id: 'client_002'})
  SET c2.name = 'Helena Vasquez', c2.type = 'individual',
      c2.country = 'Spain', c2.sector = 'Private Wealth';

MERGE (c3:Client {id: 'client_003'})
  SET c3.name = 'Nordvik Pension Fund', c3.type = 'institutional',
      c3.country = 'Norway', c3.sector = 'Pension Fund';

MERGE (c4:Client {id: 'client_004'})
  SET c4.name = 'Takeda & Sons Trading', c4.type = 'corporate',
      c4.country = 'Japan', c4.sector = 'Commodities Trading';

MERGE (c5:Client {id: 'client_005'})
  SET c5.name = 'Arnaud Lefebvre', c5.type = 'individual',
      c5.country = 'France', c5.sector = 'Private Wealth';

MERGE (c6:Client {id: 'client_006'})
  SET c6.name = 'Atlas Infrastructure Fund', c6.type = 'institutional',
      c6.country = 'Luxembourg', c6.sector = 'Infrastructure';

MERGE (c7:Client {id: 'client_007'})
  SET c7.name = 'Solaris Energie GmbH', c7.type = 'corporate',
      c7.country = 'Germany', c7.sector = 'Energy';

MERGE (c8:Client {id: 'client_008'})
  SET c8.name = 'Priya Nambiar', c8.type = 'individual',
      c8.country = 'India', c8.sector = 'Private Wealth';

MERGE (c9:Client {id: 'client_009'})
  SET c9.name = 'Vanguard Reinsurance Ltd', c9.type = 'corporate',
      c9.country = 'Bermuda', c9.sector = 'Insurance';

MERGE (c10:Client {id: 'client_010'})
  SET c10.name = 'Marco di Benedetto', c10.type = 'individual',
      c10.country = 'Italy', c10.sector = 'Private Wealth';

MERGE (c11:Client {id: 'client_011'})
  SET c11.name = 'Pacific Rim Sovereign Wealth', c11.type = 'institutional',
      c11.country = 'Singapore', c11.sector = 'Sovereign Wealth';

MERGE (c12:Client {id: 'client_012'})
  SET c12.name = 'Crescendo Media Group', c12.type = 'corporate',
      c12.country = 'France', c12.sector = 'Media & Entertainment';

MERGE (c13:Client {id: 'client_013'})
  SET c13.name = 'Elena Kozlov', c13.type = 'individual',
      c13.country = 'Russia', c13.sector = 'Private Wealth',
      c13.pep_flag = true, c13.pep_reason = 'Former Deputy Minister of Finance';

MERGE (c14:Client {id: 'client_014'})
  SET c14.name = 'Iberian Logistics SA', c14.type = 'corporate',
      c14.country = 'Portugal', c14.sector = 'Logistics';

MERGE (c15:Client {id: 'client_015'})
  SET c15.name = 'Jean-Baptiste Moreau', c15.type = 'individual',
      c15.country = 'France', c15.sector = 'Private Wealth';

// -------------------------------------------------------------
// DOSSIERS — helper to set timestamps relative to now
// We use datetime() offsets to simulate realistic timelines
// -------------------------------------------------------------

// STATUS: ready_to_trade (completed)
MERGE (d1:Dossier {id: 'dos_001'})
  SET d1.client_id = 'client_001', d1.client_name = 'Meridian Capital Partners',
      d1.client_type = 'corporate', d1.product = 'Equity Derivatives',
      d1.status = 'completed', d1.current_step_id = 'step_ready_to_trade',
      d1.risk_level = 'medium', d1.risk_score = 55,
      d1.created_at = datetime() - duration('P30D'),
      d1.completed_at = datetime() - duration('P5D'),
      d1.relationship_manager = 'Sophie Laurent';

MERGE (d2:Dossier {id: 'dos_002'})
  SET d2.client_id = 'client_005', d2.client_name = 'Arnaud Lefebvre',
      d2.client_type = 'individual', d2.product = 'Fixed Income',
      d2.status = 'completed', d2.current_step_id = 'step_ready_to_trade',
      d2.risk_level = 'low', d2.risk_score = 22,
      d2.created_at = datetime() - duration('P20D'),
      d2.completed_at = datetime() - duration('P8D'),
      d2.relationship_manager = 'Thomas Blanc';

MERGE (d3:Dossier {id: 'dos_003'})
  SET d3.client_id = 'client_015', d3.client_name = 'Jean-Baptiste Moreau',
      d3.client_type = 'individual', d3.product = 'Structured Products',
      d3.status = 'completed', d3.current_step_id = 'step_ready_to_trade',
      d3.risk_level = 'low', d3.risk_score = 18,
      d3.created_at = datetime() - duration('P15D'),
      d3.completed_at = datetime() - duration('P3D'),
      d3.relationship_manager = 'Claire Dubois';

// STATUS: aml_screening (4 dossiers — bottleneck!)
MERGE (d4:Dossier {id: 'dos_004'})
  SET d4.client_id = 'client_003', d4.client_name = 'Nordvik Pension Fund',
      d4.client_type = 'institutional', d4.product = 'Multi-Asset',
      d4.status = 'in_progress', d4.current_step_id = 'step_aml_screening',
      d4.step_entered_at = datetime() - duration('PT36H'),
      d4.sla_breach = true,
      d4.created_at = datetime() - duration('P12D'),
      d4.relationship_manager = 'Erik Andersen';

MERGE (d5:Dossier {id: 'dos_005'})
  SET d5.client_id = 'client_004', d5.client_name = 'Takeda & Sons Trading',
      d5.client_type = 'corporate', d5.product = 'FX & Commodities',
      d5.status = 'in_progress', d5.current_step_id = 'step_aml_screening',
      d5.step_entered_at = datetime() - duration('PT10H'),
      d5.sla_breach = false,
      d5.created_at = datetime() - duration('P8D'),
      d5.relationship_manager = 'Kenji Mori';

MERGE (d6:Dossier {id: 'dos_006'})
  SET d6.client_id = 'client_009', d6.client_name = 'Vanguard Reinsurance Ltd',
      d6.client_type = 'corporate', d6.product = 'Credit Derivatives',
      d6.status = 'in_progress', d6.current_step_id = 'step_aml_screening',
      d6.step_entered_at = datetime() - duration('PT48H'),
      d6.sla_breach = true,
      d6.created_at = datetime() - duration('P14D'),
      d6.relationship_manager = 'James Fletcher';

MERGE (d7:Dossier {id: 'dos_007'})
  SET d7.client_id = 'client_011', d7.client_name = 'Pacific Rim Sovereign Wealth',
      d7.client_type = 'institutional', d7.product = 'Rates',
      d7.status = 'in_progress', d7.current_step_id = 'step_aml_screening',
      d7.step_entered_at = datetime() - duration('PT6H'),
      d7.sla_breach = false,
      d7.created_at = datetime() - duration('P6D'),
      d7.relationship_manager = 'Li Wei';

// STATUS: edd (Enhanced Due Diligence — high-risk or PEP)
MERGE (d8:Dossier {id: 'dos_008'})
  SET d8.client_id = 'client_013', d8.client_name = 'Elena Kozlov',
      d8.client_type = 'individual', d8.product = 'Private Banking',
      d8.status = 'in_progress', d8.current_step_id = 'step_edd',
      d8.step_entered_at = datetime() - duration('P4D'),
      d8.sla_breach = false, d8.risk_level = 'high', d8.risk_score = 91,
      d8.pep_flag = true,
      d8.created_at = datetime() - duration('P18D'),
      d8.relationship_manager = 'Anna Fischer';

MERGE (d9:Dossier {id: 'dos_009'})
  SET d9.client_id = 'client_006', d9.client_name = 'Atlas Infrastructure Fund',
      d9.client_type = 'institutional', d9.product = 'Project Finance',
      d9.status = 'in_progress', d9.current_step_id = 'step_edd',
      d9.step_entered_at = datetime() - duration('P6D'),
      d9.sla_breach = true, d9.risk_level = 'high', d9.risk_score = 78,
      d9.created_at = datetime() - duration('P22D'),
      d9.relationship_manager = 'Marc Dupont';

// STATUS: compliance_review
MERGE (d10:Dossier {id: 'dos_010'})
  SET d10.client_id = 'client_007', d10.client_name = 'Solaris Energie GmbH',
      d10.client_type = 'corporate', d10.product = 'Green Bonds',
      d10.status = 'in_progress', d10.current_step_id = 'step_compliance_review',
      d10.step_entered_at = datetime() - duration('PT18H'),
      d10.sla_breach = false, d10.risk_level = 'medium', d10.risk_score = 48,
      d10.created_at = datetime() - duration('P10D'),
      d10.relationship_manager = 'Klaus Weber';

MERGE (d11:Dossier {id: 'dos_011'})
  SET d11.client_id = 'client_014', d11.client_name = 'Iberian Logistics SA',
      d11.client_type = 'corporate', d11.product = 'Trade Finance',
      d11.status = 'in_progress', d11.current_step_id = 'step_compliance_review',
      d11.step_entered_at = datetime() - duration('PT30H'),
      d11.sla_breach = true, d11.risk_level = 'medium', d11.risk_score = 61,
      d11.created_at = datetime() - duration('P9D'),
      d11.relationship_manager = 'Carlos Mendes';

// STATUS: document_collection (pending documents)
MERGE (d12:Dossier {id: 'dos_012'})
  SET d12.client_id = 'client_002', d12.client_name = 'Helena Vasquez',
      d12.client_type = 'individual', d12.product = 'Private Banking',
      d12.status = 'in_progress', d12.current_step_id = 'step_document_collection',
      d12.step_entered_at = datetime() - duration('P3D'),
      d12.sla_breach = false,
      d12.created_at = datetime() - duration('P5D'),
      d12.relationship_manager = 'Sofia Garcia';

MERGE (d13:Dossier {id: 'dos_013'})
  SET d13.client_id = 'client_012', d13.client_name = 'Crescendo Media Group',
      d13.client_type = 'corporate', d13.product = 'Syndicated Loans',
      d13.status = 'in_progress', d13.current_step_id = 'step_document_collection',
      d13.step_entered_at = datetime() - duration('P5D'),
      d13.sla_breach = true,
      d13.created_at = datetime() - duration('P7D'),
      d13.relationship_manager = 'Pierre Martin';

// STATUS: identity_verification
MERGE (d14:Dossier {id: 'dos_014'})
  SET d14.client_id = 'client_008', d14.client_name = 'Priya Nambiar',
      d14.client_type = 'individual', d14.product = 'Fixed Income',
      d14.status = 'in_progress', d14.current_step_id = 'step_identity_verification',
      d14.step_entered_at = datetime() - duration('PT4H'),
      d14.sla_breach = false,
      d14.created_at = datetime() - duration('P1D'),
      d14.relationship_manager = 'Ravi Kumar';

MERGE (d15:Dossier {id: 'dos_015'})
  SET d15.client_id = 'client_010', d15.client_name = 'Marco di Benedetto',
      d15.client_type = 'individual', d15.product = 'Equity',
      d15.status = 'in_progress', d15.current_step_id = 'step_identity_verification',
      d15.step_entered_at = datetime() - duration('PT8H'),
      d15.sla_breach = false,
      d15.created_at = datetime() - duration('P2D'),
      d15.relationship_manager = 'Giulia Romano';

// STATUS: intake (just started)
MERGE (d16:Dossier {id: 'dos_016'})
  SET d16.client_id = 'client_001', d16.client_name = 'Meridian Capital Partners',
      d16.client_type = 'corporate', d16.product = 'Prime Brokerage',
      d16.status = 'in_progress', d16.current_step_id = 'step_intake',
      d16.step_entered_at = datetime() - duration('PT1H'),
      d16.sla_breach = false,
      d16.created_at = datetime() - duration('PT1H'),
      d16.relationship_manager = 'Sophie Laurent',
      d16.notes = 'Existing client — new product onboarding';

MERGE (d17:Dossier {id: 'dos_017'})
  SET d17.client_id = 'client_002', d17.client_name = 'Helena Vasquez',
      d17.client_type = 'individual', d17.product = 'Structured Products',
      d17.status = 'in_progress', d17.current_step_id = 'step_intake',
      d17.step_entered_at = datetime() - duration('PT30M'),
      d17.sla_breach = false,
      d17.created_at = datetime() - duration('PT30M'),
      d17.relationship_manager = 'Sofia Garcia',
      d17.notes = 'New product request via client portal';

// STATUS: account_setup (almost done)
MERGE (d18:Dossier {id: 'dos_018'})
  SET d18.client_id = 'client_014', d18.client_name = 'Iberian Logistics SA',
      d18.client_type = 'corporate', d18.product = 'FX Hedging',
      d18.status = 'in_progress', d18.current_step_id = 'step_account_setup',
      d18.step_entered_at = datetime() - duration('PT3H'),
      d18.sla_breach = false, d18.risk_level = 'low', d18.risk_score = 30,
      d18.created_at = datetime() - duration('P12D'),
      d18.relationship_manager = 'Carlos Mendes';

// STATUS: risk_assessment
MERGE (d19:Dossier {id: 'dos_019'})
  SET d19.client_id = 'client_007', d19.client_name = 'Solaris Energie GmbH',
      d19.client_type = 'corporate', d19.product = 'Interest Rate Swaps',
      d19.status = 'in_progress', d19.current_step_id = 'step_risk_assessment',
      d19.step_entered_at = datetime() - duration('PT5H'),
      d19.sla_breach = false,
      d19.created_at = datetime() - duration('P7D'),
      d19.relationship_manager = 'Klaus Weber';

MERGE (d20:Dossier {id: 'dos_020'})
  SET d20.client_id = 'client_003', d20.client_name = 'Nordvik Pension Fund',
      d20.client_type = 'institutional', d20.product = 'Fixed Income',
      d20.status = 'in_progress', d20.current_step_id = 'step_risk_assessment',
      d20.step_entered_at = datetime() - duration('PT7H'),
      d20.sla_breach = false,
      d20.created_at = datetime() - duration('P9D'),
      d20.relationship_manager = 'Erik Andersen';

// -------------------------------------------------------------
// LINK DOSSIERS TO CLIENTS
// -------------------------------------------------------------
MATCH (d:Dossier), (c:Client) WHERE d.client_id = c.id
MERGE (d)-[:FOR_CLIENT]->(c);

// -------------------------------------------------------------
// LINK DOSSIERS TO CURRENT STEP
// -------------------------------------------------------------
MATCH (d:Dossier), (s:ProcessStep) WHERE d.current_step_id = s.id
MERGE (d)-[:CURRENTLY_AT]->(s);

// -------------------------------------------------------------
// EVENTS — history trail for key dossiers
// -------------------------------------------------------------

// dos_008 (Elena Kozlov — PEP, in EDD) — full history
MATCH (d:Dossier {id: 'dos_008'})
MERGE (e:Event {id: 'evt_008_01'})
  ON CREATE SET e.dossier_id = 'dos_008', e.step_id = 'step_intake',
      e.type = 'step_completed', e.timestamp = datetime() - duration('P18D'),
      e.actor = 'Front Office', e.notes = 'Private banking onboarding request registered'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_008'})
MERGE (e:Event {id: 'evt_008_02'})
  ON CREATE SET e.dossier_id = 'dos_008', e.step_id = 'step_identity_verification',
      e.type = 'step_completed', e.timestamp = datetime() - duration('P16D'),
      e.actor = 'KYC Operations', e.notes = 'Identity confirmed via passport. Passport valid until 2028.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_008'})
MERGE (e:Event {id: 'evt_008_03'})
  ON CREATE SET e.dossier_id = 'dos_008', e.step_id = 'step_document_collection',
      e.type = 'step_completed', e.timestamp = datetime() - duration('P14D'),
      e.actor = 'KYC Operations', e.notes = 'All documents received and validated.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_008'})
MERGE (e:Event {id: 'evt_008_04'})
  ON CREATE SET e.dossier_id = 'dos_008', e.step_id = 'step_aml_screening',
      e.type = 'alert_raised', e.timestamp = datetime() - duration('P12D'),
      e.actor = 'AML Team', e.notes = 'PEP match detected — Elena Kozlov listed as former Deputy Minister of Finance (Russia). Sanctions: clear. Adverse media: elevated.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_008'})
MERGE (e:Event {id: 'evt_008_05'})
  ON CREATE SET e.dossier_id = 'dos_008', e.step_id = 'step_risk_assessment',
      e.type = 'step_completed', e.timestamp = datetime() - duration('P10D'),
      e.actor = 'Risk Management', e.notes = 'Risk score: 91/100 — HIGH. PEP status + Russian political exposure. EDD mandatory per policy.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_008'})
MERGE (e:Event {id: 'evt_008_06'})
  ON CREATE SET e.dossier_id = 'dos_008', e.step_id = 'step_edd',
      e.type = 'step_started', e.timestamp = datetime() - duration('P4D'),
      e.actor = 'Compliance', e.notes = 'EDD initiated. Source of wealth investigation in progress. Senior compliance officer assigned.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_006'})
MERGE (e:Event {id: 'evt_006_01'})
  ON CREATE SET e.dossier_id = 'dos_006', e.step_id = 'step_intake',
      e.type = 'step_completed', e.timestamp = datetime() - duration('P14D'),
      e.actor = 'Front Office', e.notes = 'Credit derivatives onboarding. Bermuda-registered entity.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_006'})
MERGE (e:Event {id: 'evt_006_02'})
  ON CREATE SET e.dossier_id = 'dos_006', e.step_id = 'step_identity_verification',
      e.type = 'step_completed', e.timestamp = datetime() - duration('P12D'),
      e.actor = 'KYC Operations', e.notes = 'Directors verified. 3 UBOs identified above 25% threshold.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_006'})
MERGE (e:Event {id: 'evt_006_03'})
  ON CREATE SET e.dossier_id = 'dos_006', e.step_id = 'step_document_collection',
      e.type = 'step_completed', e.timestamp = datetime() - duration('P10D'),
      e.actor = 'KYC Operations', e.notes = 'Corporate documents received. Financial statements for 2021-2023 reviewed.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_006'})
MERGE (e:Event {id: 'evt_006_04'})
  ON CREATE SET e.dossier_id = 'dos_006', e.step_id = 'step_aml_screening',
      e.type = 'step_started', e.timestamp = datetime() - duration('P8D'),
      e.actor = 'AML Team', e.notes = 'AML screening initiated. Bermuda jurisdiction flagged for enhanced review.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_006'})
MERGE (e:Event {id: 'evt_006_05'})
  ON CREATE SET e.dossier_id = 'dos_006', e.step_id = 'step_aml_screening',
      e.type = 'sla_breach', e.timestamp = datetime() - duration('P6D'),
      e.actor = 'System', e.notes = 'SLA of 8h exceeded. Escalated to AML Team manager. Awaiting specialist review for offshore entity.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_013'})
MERGE (e:Event {id: 'evt_013_01'})
  ON CREATE SET e.dossier_id = 'dos_013', e.step_id = 'step_intake',
      e.type = 'step_completed', e.timestamp = datetime() - duration('P7D'),
      e.actor = 'Front Office', e.notes = 'Syndicated loan onboarding. French media group.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_013'})
MERGE (e:Event {id: 'evt_013_02'})
  ON CREATE SET e.dossier_id = 'dos_013', e.step_id = 'step_identity_verification',
      e.type = 'step_completed', e.timestamp = datetime() - duration('P6D'),
      e.actor = 'KYC Operations', e.notes = 'Management team verified. Complex shareholding structure — 5 UBOs identified.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_013'})
MERGE (e:Event {id: 'evt_013_03'})
  ON CREATE SET e.dossier_id = 'dos_013', e.step_id = 'step_document_collection',
      e.type = 'document_requested', e.timestamp = datetime() - duration('P5D'),
      e.actor = 'KYC Operations', e.notes = 'Awaiting audited financial statements 2021-2023 and UBO declarations from 3 of 5 UBOs. Client contacted by email.'
MERGE (d)-[:HAS_EVENT]->(e);

MATCH (d:Dossier {id: 'dos_013'})
MERGE (e:Event {id: 'evt_013_04'})
  ON CREATE SET e.dossier_id = 'dos_013', e.step_id = 'step_document_collection',
      e.type = 'sla_breach', e.timestamp = datetime() - duration('P2D'),
      e.actor = 'System', e.notes = 'Document collection SLA of 72h exceeded. Client reminder sent. RM notified.'
MERGE (d)-[:HAS_EVENT]->(e);
