# AI User Prompt Template — Phase Gate Document Review

## Usage

Copy the template below into the **Compose** action in Power Automate.  
Replace every `[DYNAMIC: ...]` placeholder with the corresponding dynamic content from previous flow steps.

The completed Compose output becomes the `content` of the `user` role message in your AI API call.

---

## User Prompt Template (copy exactly, replace placeholders with Power Automate dynamic content)

```
Project: [DYNAMIC: Project Name from trigger — Phase Gate Submissions list]
Phase: [DYNAMIC: Phase from trigger — e.g. P0, P1, P2, P3, P4, P5]
Submission ID: [DYNAMIC: ID from trigger]
Review Date: [DYNAMIC: utcNow() expression]

--- DOCUMENTS FOUND IN SHAREPOINT ---
[DYNAMIC: Output of 'Get files (properties only)' step — paste the list of file names, including file extension and last modified date. One file per line. Format: filename.ext | last modified: YYYY-MM-DD]

--- MANDATORY DOCUMENT CHECKLIST FOR THIS PHASE ---
[DYNAMIC: Output of 'Get items' step from Document Checklist list, filtered by Phase. Format each item as:
Document Name | Template Reference | Responsible | Is Mandatory: Yes/No | Completeness Rule]

--- INSTRUCTIONS ---
Compare the documents found in SharePoint against the mandatory checklist above.
Apply the status definitions and scoring rules from your system instructions.
Return ONLY the following JSON. No preamble, no markdown, no explanation.

{
  "score": <0-100>,
  "status": "<RED|YELLOW|GREEN>",
  "summary": "<one sentence summary of overall completeness>",
  "documents": [
    {
      "name": "<document name from checklist>",
      "template": "<template reference e.g. TMPL_PMA_08_004>",
      "owner": "<responsible party>",
      "status": "<missing|incomplete|complete>",
      "reason": "<brief reason — why this status was assigned>"
    }
  ],
  "recommendation": "<Grant Release|Postpone|Escalate>",
  "action_required": [
    "<specific action item 1>",
    "<specific action item 2>"
  ]
}
```

---

## Power Automate Configuration Notes

### Step 1 — Compose the file list

In Power Automate, use an **Apply to each** loop on the output of `Get files (properties only)` to build the file list string. Inside the loop, use a **Compose** or **Append to string variable** action with:

```
@{item()?['Name']} | last modified: @{formatDateTime(item()?['Modified'], 'yyyy-MM-dd')}
```

Join all lines with a newline character: `\n`

### Step 2 — Compose the checklist list

Use an **Apply to each** loop on the output of `Get items` (Document Checklist, filtered by Phase). Inside the loop, append:

```
@{item()?['DocumentName']} | @{item()?['TemplateReference']} | @{item()?['Responsible']} | Is Mandatory: @{if(item()?['IsMandatory'], 'Yes', 'No')} | @{item()?['CompletenessRule']}
```

### Step 3 — Build the final user prompt

Use a final **Compose** action combining:
- The static text above
- The file list variable (from Step 1)
- The checklist variable (from Step 2)

The output of this Compose action is what you pass as the `content` of the `user` message in the HTTP action body.

---

## Example (filled in)

```
Project: Alpha-ERP-Rollout
Phase: P2
Submission ID: 47
Review Date: 2026-03-18

--- DOCUMENTS FOUND IN SHAREPOINT ---
Project_Charter_Alpha_v1.2.pdf | last modified: 2026-02-15
Risk_Matrix_P2_Alpha.xlsx | last modified: 2026-03-01
Stakeholder_Register_Alpha.docx | last modified: 2026-01-10

--- MANDATORY DOCUMENT CHECKLIST FOR THIS PHASE ---
Project Charter | TMPL_PMA_08_001 | Project Manager | Is Mandatory: Yes | Must be signed, version >= 1.0, dated within 90 days
Risk Matrix P2 | TMPL_PMA_08_005 | Lead Engineer | Is Mandatory: Yes | Must include impact and probability columns, signed by PM
Resource Plan | TMPL_PMA_08_009 | Project Manager | Is Mandatory: Yes | Must list all team members with allocation percentages
Communication Plan | TMPL_PMA_08_012 | KAM | Is Mandatory: Yes | Must include stakeholder list and frequency matrix
Stakeholder Register | TMPL_PMA_08_003 | KAM | Is Mandatory: Yes | Must be dated and include all key stakeholders

--- INSTRUCTIONS ---
Compare the documents found in SharePoint against the mandatory checklist above.
Apply the status definitions and scoring rules from your system instructions.
Return ONLY the following JSON ...
```

---

## Accuracy Tips

- The more specific your checklist entries are (template ID, responsible, completeness rule), the more accurate the AI will be.
- Instead of `Risk Register`, use: `Risk Matrix_P2 (TMPL_PMA_08_005) — must include impact and probability columns, signed by Project Management`.
- Ensure document file names in SharePoint exactly match (or closely match) the `Document Name` in the checklist. See `checklist/naming-conventions.md`.
- If AI accuracy drops, add fuzzy matching guidance to the prompt: *"If a file name differs only in spacing, capitalisation, or version suffix from a checklist entry, treat it as a match. Flag it as 'incomplete' rather than 'missing' if the core document name matches."*
