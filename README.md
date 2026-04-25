# AI-Supported Phase Gate Review

Automated phase gate document completeness checking built on Microsoft Teams, Power Automate, SharePoint, and Azure OpenAI.

Status: Draft for review and pilot setup

## What this solution does

When a project manager submits a phase gate request, the solution:

1. Reads the submission from the `Phase Gate Submissions` SharePoint list.
2. Retrieves the phase-specific folder from the `Project Documents` library.
3. Loads the mandatory checklist rows for that phase from the `Document Checklist` list.
4. Sends the file list and checklist metadata to Azure OpenAI for a structured completeness assessment.
5. Posts the result back to Teams as an Adaptive Card.
6. Waits for a human Go / No-Go decision and records the outcome in SharePoint.

The human decision remains the source of truth. The AI produces a review; it does not approve the gate.

## Repository structure

```text
sharepoint-phasegate-review/
|-- README.md
|-- adaptive-cards/
|   `-- phase-gate-review-card.json
|-- checklist/
|   |-- document-checklist-all-phases.csv
|   `-- naming-conventions.md
|-- docs/
|   `-- implementation-guide.md
|-- power-automate/
|   `-- PhaseGate-AICheck-Flow.json
|-- prompts/
|   |-- system-prompt.md
|   `-- user-prompt-template.md
`-- sharepoint/
    |-- Provision-PhaseGateSite.ps1
    `-- pnp-template.xml
```

## What was cleaned up in this version

- Added the missing `sharepoint/pnp-template.xml`.
- Upgraded the checklist model to include `Filename Pattern` and `Completeness Criteria`.
- Updated the provisioning script to create richer audit fields and seed the checklist from the CSV.
- Reworked the flow definition so it stores AI recommendation, decision comment/date, report link, and sponsor escalation details.
- Replaced the brittle card placeholder flow logic with a card shape that matches the flow and the docs.
- Aligned README, implementation guide, prompts, checklist, and naming rules so they describe the same system.

## Important implementation limit

The current flow evaluates:

- filenames
- last modified dates
- checklist metadata
- filename patterns

It does **not** extract or read document body text. That means the AI can judge whether the right document appears to be present, recent, and plausibly final, but it cannot verify full content quality yet.

If you need true content-level review, add a document text extraction step before the AI call.

## Quick start

1. Run [Provision-PhaseGateSite.ps1](/C:/PhaseGate/sharepoint-phasegate-review/sharepoint/Provision-PhaseGateSite.ps1) to create the site assets and seed the checklist.
2. Review or adjust [document-checklist-all-phases.csv](/C:/PhaseGate/sharepoint-phasegate-review/checklist/document-checklist-all-phases.csv).
3. Import [PhaseGate-AICheck-Flow.json](/C:/PhaseGate/sharepoint-phasegate-review/power-automate/PhaseGate-AICheck-Flow.json) into Power Automate.
4. Configure the flow parameters:
   - `SharePointSiteUrl`
   - `TeamsTeamId`
   - `TeamsChannelId`
   - `AIApiEndpoint`
   - `SponsorEmail`
5. Store the AI key as a Power Automate Environment Variable named `AI_API_KEY`.
6. Run the end-to-end validation steps in [implementation-guide.md](/C:/PhaseGate/sharepoint-phasegate-review/docs/implementation-guide.md).

## Key files

- [sharepoint/Provision-PhaseGateSite.ps1](/C:/PhaseGate/sharepoint-phasegate-review/sharepoint/Provision-PhaseGateSite.ps1): Recommended provisioning path. Creates folders, lists, fields, and seeds the checklist from CSV.
- [sharepoint/pnp-template.xml](/C:/PhaseGate/sharepoint-phasegate-review/sharepoint/pnp-template.xml): Template-based fallback for admins who prefer PnP provisioning packages.
- [power-automate/PhaseGate-AICheck-Flow.json](/C:/PhaseGate/sharepoint-phasegate-review/power-automate/PhaseGate-AICheck-Flow.json): Importable Power Automate flow definition.
- [adaptive-cards/phase-gate-review-card.json](/C:/PhaseGate/sharepoint-phasegate-review/adaptive-cards/phase-gate-review-card.json): Reference Adaptive Card template for Teams.
- [prompts/system-prompt.md](/C:/PhaseGate/sharepoint-phasegate-review/prompts/system-prompt.md): System prompt used by the AI review step.
- [prompts/user-prompt-template.md](/C:/PhaseGate/sharepoint-phasegate-review/prompts/user-prompt-template.md): User prompt template and mapping notes.

## Recommended next iteration after pilot

1. Add file content extraction for PDF, Word, and Excel documents before the AI call.
2. Store a normalized document manifest per submission for audit and analytics.
3. Add Power BI reporting on review volume, average score, common missing documents, and escalation rate.
4. Add automated regression tests for the prompt/output contract using canned submissions.
