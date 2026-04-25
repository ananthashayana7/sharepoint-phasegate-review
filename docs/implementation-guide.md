# AI-Supported Phase Gate Review - Implementation Guide

## 1. Scope

This repository delivers a Microsoft 365-native phase gate review workflow built from:

- SharePoint lists and document libraries
- Power Automate orchestration
- Teams Adaptive Cards
- Azure OpenAI prompt templates

The current implementation reviews filenames, last modified dates, checklist metadata, and filename patterns. It does **not** read document body text yet.

## 2. What gets provisioned

### SharePoint library

`Project Documents`

Folders created automatically:

- `AI_Reports`
- `01_P0_Initiation`
- `02_P1_Offers`
- `03_P2_Planning`
- `04_P3_Execution`
- `05_P4_Monitoring`
- `06_P5_Closure`

### SharePoint list: Phase Gate Submissions

- `Project Name` (renamed `Title`)
- `Phase`
- `Submitted By`
- `Submitted Date`
- `Status`
- `AI Score`
- `AI Recommendation`
- `AI Report Link`
- `Decision Date`
- `Decision Comment`

### SharePoint list: Document Checklist

- `Document Name` (renamed `Title`)
- `Checklist Phase`
- `Template Reference`
- `Responsible`
- `Is Mandatory`
- `Filename Pattern`
- `Completeness Criteria`

## 3. Recommended setup path

### Step 1: Provision SharePoint

Run the provisioning script:

```powershell
Install-Module PnP.PowerShell -Force

.\sharepoint\Provision-PhaseGateSite.ps1 `
  -SiteUrl "https://contoso.sharepoint.com/sites/PhaseGateReviews" `
  -AdminUrl "https://contoso-admin.sharepoint.com"
```

What the script does:

- creates the site if it does not already exist
- creates the library and folders
- creates both SharePoint lists
- adds the required fields
- seeds the checklist from `checklist/document-checklist-all-phases.csv` if the checklist list is empty

### Step 2: Optional template-based provisioning

If your SharePoint admin prefers template deployment, use [pnp-template.xml](/C:/PhaseGate/sharepoint-phasegate-review/sharepoint/pnp-template.xml).

Use the PowerShell script as the primary path whenever possible because it also:

- renames the default `Title` columns
- creates the `AI_Reports` folder
- seeds the checklist CSV

### Step 3: Review the checklist CSV

Open [document-checklist-all-phases.csv](/C:/PhaseGate/sharepoint-phasegate-review/checklist/document-checklist-all-phases.csv) and confirm:

- document names match PMO terminology
- template references are correct
- responsibility assignment is correct
- filename patterns match the folder naming standard
- completeness criteria are short and auditable

### Step 4: Import the flow

Import [PhaseGate-AICheck-Flow.json](/C:/PhaseGate/sharepoint-phasegate-review/power-automate/PhaseGate-AICheck-Flow.json) into Power Automate.

Configure these parameters during import:

- `SharePointSiteUrl`
- `TeamsTeamId`
- `TeamsChannelId`
- `AIApiEndpoint`
- `SponsorEmail`

Store the AI key as a Power Automate Environment Variable named `AI_API_KEY`.

### Step 5: Configure Teams

Create a team or channel for the review workflow and capture:

- the Teams team ID
- the Teams channel ID
- the sponsor email used for escalation

The flow posts the AI review to the configured channel and then records the PM decision.

## 4. Flow behavior

At runtime the flow:

1. Reads the new submission item.
2. Resolves the phase folder name from the phase code.
3. Collects the SharePoint file list for that phase folder.
4. Collects the checklist rows for the same phase.
5. Builds an AI prompt that includes:
   - project name
   - phase
   - file list
   - filename patterns
   - completeness criteria
6. Calls Azure OpenAI.
7. Saves the raw AI JSON output into `Project Documents/AI_Reports`.
8. Updates the submission list with score, recommendation, and report link.
9. Posts an Adaptive Card in Teams.
10. Writes the final human decision back to SharePoint.

## 5. Prompt design guidance

The prompts in this repo are designed for conservative, metadata-based review.

They assume:

- filenames are meaningful
- naming conventions are enforced
- the checklist is the source of truth
- the AI must not pretend it read file contents

If you later add content extraction, extend the prompt contract instead of replacing it.

## 6. Test plan

Run these tests before pilot go-live.

### Test A: Incomplete submission

1. Upload only part of the required files for one phase.
2. Create a new submission item.
3. Confirm the flow:
   - moves the item to `Under Review`
   - produces a `YELLOW` or `RED` result
   - stores a JSON report in `AI_Reports`
   - posts a Teams card

### Test B: Complete submission

1. Upload all mandatory files for one phase.
2. Trigger a new submission.
3. Confirm the flow returns:
   - score close to or equal to 100
   - `GREEN`
   - `Grant Release`

### Test C: Human rejection

1. Trigger a submission with gaps.
2. In Teams, choose `Request Changes`.
3. Confirm SharePoint records:
   - `Rejected`
   - decision date
   - decision comment

### Test D: Escalation

1. Trigger a submission with severe gaps.
2. In Teams, choose `Escalate`.
3. Confirm:
   - status becomes `Escalated`
   - sponsor notification is sent
   - PM still receives completion confirmation

## 7. Operational notes

### Why filename patterns matter

The biggest reliability improvement from the cleaned-up repo is the addition of `Filename Pattern`.

That gives the AI two anchors:

- a business-friendly document name
- a machine-friendly storage convention

This is more robust than relying on document names alone.

### Why this is still not true content review

The AI currently sees:

- filenames
- dates
- checklist rows

It does not see:

- PDF text
- Word content
- spreadsheet cells
- signatures inside the document

So a file can look present and current without being substantively correct. Keep that limitation explicit with stakeholders.

## 8. Go-live checklist

- SharePoint site exists and is accessible to the automation account.
- `Project Documents` contains all phase folders plus `AI_Reports`.
- `Document Checklist` has been seeded and reviewed by PMO.
- Teams team ID and channel ID are correct.
- `AI_API_KEY` exists as a secret environment variable.
- Sponsor email is configured.
- Manual tests A through D have passed.
- PMs have received the naming convention guide.

## 9. Next iteration after pilot

1. Extract file text before the AI call for real content review.
2. Add regression tests using canned file manifests and expected AI JSON.
3. Add Power BI reporting on review volume, average score, and common missing documents.
4. Add approval SLA monitoring and reminder automation.
