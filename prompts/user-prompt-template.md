# AI User Prompt Template - Phase Gate Document Review

## Usage

Use this template as the `user` message in the AI call. Replace each placeholder with data from Power Automate.

## User prompt template

```text
Project: [DYNAMIC: project name]
Phase: [DYNAMIC: phase code]
Submission ID: [DYNAMIC: submission ID]
Review Date: [DYNAMIC: yyyy-MM-dd date]

Documents found in SharePoint (filename and metadata only):
[DYNAMIC: one line per file in the form "filename.ext | last modified: YYYY-MM-DD"]

Checklist entries for this phase:
[DYNAMIC: one line per checklist row in the form
Document Name | Template Reference | Responsible | Is Mandatory: Yes/No | Filename Pattern: ... | Completeness Criteria: ...]

Instructions:
- Evaluate only the evidence above.
- Do not say you inspected document contents unless document text was explicitly supplied.
- Treat a filename as a match when it is a case-insensitive match for the document name or the filename pattern.
- If a filename only partially matches, mark the document as incomplete rather than missing.
- Only mandatory documents count toward the score.
- Return only JSON and follow the response schema exactly.

Return this JSON shape:
{
  "score": 0,
  "status": "RED|YELLOW|GREEN",
  "summary": "one sentence summary",
  "documents": [
    {
      "name": "document name from checklist",
      "template": "template reference",
      "owner": "responsible party",
      "status": "missing|incomplete|complete",
      "reason": "brief reason"
    }
  ],
  "recommendation": "Grant Release|Postpone|Escalate",
  "action_required": [
    "specific action item"
  ]
}
```

## Power Automate mapping notes

### File list

Build the file list from the SharePoint folder results. One line per file is enough:

```text
@{item()?['Name']} | last modified: @{formatDateTime(item()?['LastModified'], 'yyyy-MM-dd')}
```

### Checklist list

Build the checklist block from the `Document Checklist` list:

```text
@{coalesce(item()?['Title'], item()?['DocumentName'])} | @{item()?['TemplateReference']} | @{coalesce(item()?['Responsible']?['Value'], item()?['Responsible'])} | Is Mandatory: @{if(or(equals(item()?['IsMandatory'], true), equals(item()?['IsMandatory'], 'Yes')), 'Yes', 'No')} | Filename Pattern: @{coalesce(item()?['FilenamePattern'], 'n/a')} | Completeness Criteria: @{coalesce(item()?['CompletenessCriteria'], item()?['CompletenessRule'], 'No completeness criteria supplied')}
```

## Example

```text
Project: Alpha ERP Rollout
Phase: P2
Submission ID: 47
Review Date: 2026-03-18

Documents found in SharePoint (filename and metadata only):
Project_Plan_Detailed_Alpha_v1.0.pdf | last modified: 2026-03-10
Risk_Matrix_P2_Alpha_v1.0.xlsx | last modified: 2026-03-11
Communication_Plan_Alpha_v0.4.docx | last modified: 2025-12-01

Checklist entries for this phase:
Project Plan (Detailed) | TMPL_PMA_08_020 | Project Manager | Is Mandatory: Yes | Filename Pattern: Project_Plan_Detailed_* | Completeness Criteria: Must include WBS, milestone schedule, and resource assignments
Risk Matrix P2 | TMPL_PMA_08_021 | Lead Engineer | Is Mandatory: Yes | Filename Pattern: Risk_Matrix_P2_* | Completeness Criteria: Must include impact and probability columns and be signed by PM
Communication Plan | TMPL_PMA_08_022 | KAM | Is Mandatory: Yes | Filename Pattern: Communication_Plan_* | Completeness Criteria: Must include stakeholder list, communication matrix, and escalation path
```

## Accuracy tips

- Use `Filename Pattern` for the stable machine-readable filename shape.
- Keep `Document Name` human-readable for PMs and reviewers.
- Keep `Completeness Criteria` short, concrete, and specific.
- If the solution later adds document text extraction, extend this prompt instead of replacing it.
