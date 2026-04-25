# Document Naming Conventions

## Why this matters

The AI review step matches SharePoint files against the checklist by using:

1. the human-readable `Document Name`
2. the machine-friendly `Filename Pattern`

If file names drift too far from those two references, the AI will mark documents as incomplete or missing.

## Standard filename format

```text
{DocumentName}_{ProjectCode}[_v{Major.Minor}].{Extension}
```

## Examples

| Checklist document | Filename pattern | Example filename |
|---|---|---|
| Project Initiation Document | `Project_Initiation_Document_*` | `Project_Initiation_Document_Alpha_v1.0.pdf` |
| Business Case | `Business_Case_*` | `Business_Case_Alpha_v2.1.docx` |
| Risk Matrix P2 | `Risk_Matrix_P2_*` | `Risk_Matrix_P2_Alpha_v1.0.xlsx` |
| Communication Plan | `Communication_Plan_*` | `Communication_Plan_Alpha_v1.0.docx` |
| Project Closure Report | `Project_Closure_Report_*` | `Project_Closure_Report_Alpha_v1.0.docx` |

## Rules

1. Use underscores instead of spaces in the stored filename.
2. Keep the base document name aligned to the checklist `Filename Pattern`.
3. Include a short project code so multiple projects can use the same folder structure safely.
4. Add a version suffix to formal review artifacts such as plans, design documents, and sign-off records.
5. Avoid special characters such as `#`, `%`, `&`, `+`, `{`, `}`, `\`, and `/`.
6. Store signed artifacts as PDF whenever possible, even if the working source exists in Word or Excel.

## Folder structure

```text
Project Documents/
|-- AI_Reports/
|-- 01_P0_Initiation/
|-- 02_P1_Offers/
|-- 03_P2_Planning/
|-- 04_P3_Execution/
|-- 05_P4_Monitoring/
`-- 06_P5_Closure/
```

## AI matching guidance

The prompt already allows tolerant matching for:

- capitalization differences
- underscores versus spaces
- version suffix differences

That tolerance is a safety net, not the primary operating model. Good filename discipline is still the best way to reduce false positives.

## Governance

- The PMO should own both the checklist CSV and this naming convention guide.
- Any time a checklist row changes, update its `Filename Pattern` as well.
- Review the naming guide during project onboarding so PMs and engineers use the same conventions from day one.
