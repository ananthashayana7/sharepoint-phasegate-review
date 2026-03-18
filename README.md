# AI-Supported Phase Gate Review

Automated document completeness checking for project phase gates, built on **Microsoft Teams**, **Power Automate**, **SharePoint**, and **Azure OpenAI**.

> **Prepared by:** Anantha Shayana · IT  
> **Date:** 12 March 2026  
> **Status:** Draft — For Review & Approval

---

## What This System Does

When a Project Manager submits a phase gate request in Microsoft Teams, this system automatically:

1. Scans the project's SharePoint folder for the relevant phase documents
2. Calls an AI engine (Azure OpenAI / Claude) to compare documents found against the mandatory checklist
3. Generates a structured review report — completeness score, missing documents, flags, and recommendation
4. Delivers the report to the PM as an Adaptive Card in Microsoft Teams
5. Waits for the PM to make the final **Go / No-Go** decision — AI supports, never decides

**Key principle:** Final approval decisions remain entirely with Project Management.

---

## Repository Structure

```
sharepoint-phasegate-review/
├── README.md                                  ← This file
├── sharepoint/
│   ├── Provision-PhaseGateSite.ps1            ← PnP PowerShell provisioning script
│   └── pnp-template.xml                       ← PnP site template (lists, libraries, columns)
├── power-automate/
│   └── PhaseGate-AICheck-Flow.json            ← Power Automate flow export (importable)
├── adaptive-cards/
│   └── phase-gate-review-card.json            ← Adaptive Card JSON for Teams
├── prompts/
│   ├── system-prompt.md                       ← AI system role instruction
│   └── user-prompt-template.md                ← AI user prompt with placeholders
├── checklist/
│   ├── document-checklist-all-phases.csv      ← Mandatory document list for P0–P5
│   └── naming-conventions.md                  ← File naming rules (critical for AI accuracy)
└── docs/
    └── implementation-guide.md                ← Full step-by-step build guide
```

---

## Quick Start

### Prerequisites

| Requirement | Owner | Status |
|---|---|---|
| SharePoint site access for project document library | IT / SharePoint Admin | ☐ Confirm |
| Agreed mandatory document list per phase (P0–P5) | PM Lead / Head of PMO | ☐ Confirm |
| Completeness criteria per document | PM Lead | ☐ Confirm |
| IT approval to call external AI API from Power Automate | IT / Data Privacy | ☐ Confirm |
| One pilot project (low risk, active) | Project Sponsor | ☐ Confirm |
| Power Automate Premium licence | IT / Procurement | ☐ Confirm |

### Setup Order

1. **[Day 1]** Run the SharePoint provisioning script → `sharepoint/Provision-PhaseGateSite.ps1`
2. **[Day 1]** Set up the Teams channel (see `docs/implementation-guide.md` Step 2)
3. **[Days 2–3]** Import the Power Automate flow → `power-automate/PhaseGate-AICheck-Flow.json`
4. **[Day 3]** Configure the AI API key as a Power Automate Environment Variable
5. **[Day 4]** Run end-to-end tests (see `docs/implementation-guide.md` Step 9)
6. **[Day 5+]** Pilot on one project, then scale

### Estimated Effort

| Activity | Effort | Who |
|---|---|---|
| Agree mandatory document checklist (all phases) | 2–5 days | PM Lead + Team |
| SharePoint + Teams setup | 1 day | Developer |
| Power Automate flow build | 2 days | Developer |
| AI integration + Adaptive Card | 1 day | Developer |
| End-to-end testing | 1 day | Developer + PM |
| Pilot | 2 weeks | Developer + PM |

**Total build effort: ~4–5 developer days** (after checklist is agreed).

---

## Critical Dependency

> ⚠️ **The mandatory document checklist per phase is the single most important prerequisite.**  
> Everything else — the AI, the automation, the Teams card — is plumbing. The checklist is the brain.  
> **Do not begin technical build until the checklist is signed off in writing.**

See `checklist/document-checklist-all-phases.csv` for the template to fill in.

---

## Tool Stack

| Tool | Role |
|---|---|
| **Microsoft Teams** | User interface — PM submits gate, receives report, makes decision |
| **Power Automate** | Orchestration — connects all parts, runs workflow automatically |
| **SharePoint** | Document storage and checklist — source of truth |
| **Azure OpenAI / Claude** | AI engine — compares documents, identifies gaps, generates report |
| **Adaptive Cards** | Teams notification format — structured, interactive card for PM |

---

## Security & Compliance

- **API Keys** are stored as Power Automate Environment Variables (Secret type) — never in flow actions
- **Azure OpenAI** keeps all data within your Azure tenant — GDPR compliant
- If using Claude API, confirm data residency with IT before production use
- All AI reports are saved to SharePoint as permanent audit trail

---

## Further Reading

- Full step-by-step build guide → `docs/implementation-guide.md`
- AI prompt templates → `prompts/`
- Naming conventions → `checklist/naming-conventions.md`
- Risks and mitigations → `docs/implementation-guide.md` (Section 8)
