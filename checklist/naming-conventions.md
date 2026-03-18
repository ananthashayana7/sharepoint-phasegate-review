# Document Naming Conventions

## Why This Matters

> ⚠️ **The AI matches document file names in SharePoint against the Document Checklist.**  
> If a file is named differently from the checklist entry, the AI will flag it as **missing**.  
> Agree on naming conventions before filling in the checklist, and enforce them before go-live.

---

## Mandatory Naming Format

```
{DocumentName}_{ProjectCode}[_v{Version}].{Extension}
```

| Component | Description | Example |
|---|---|---|
| `{DocumentName}` | Name from the Document Checklist — no spaces, underscores only | `Risk_Matrix_P2` |
| `_{ProjectCode}` | Short unique project identifier agreed with PM Lead | `_Alpha` |
| `[_v{Version}]` | Optional version suffix — include for final versions | `_v1.2` |
| `.{Extension}` | File extension matching the document type | `.xlsx`, `.pdf`, `.docx` |

---

## Naming Examples by Phase

| Checklist Document Name | SharePoint File Name |
|---|---|
| Project Initiation Document | `Project_Initiation_Document_Alpha_v1.0.pdf` |
| Business Case | `Business_Case_Alpha_v2.1.docx` |
| Risk Register (Initial) | `Risk_Register_Initial_Alpha_v1.0.xlsx` |
| Stakeholder Register | `Stakeholder_Register_Alpha.xlsx` |
| Customer Requirements Specification | `Customer_Requirements_Specification_Alpha_v1.0.docx` |
| Technical Design Document | `Technical_Design_Document_Alpha_v1.2.pdf` |
| Test Results / UAT Sign-Off | `Test_Results_UAT_SignOff_Alpha.pdf` |
| Project Closure Report | `Project_Closure_Report_Alpha_v1.0.docx` |

---

## Rules

1. **No spaces** — Use underscores `_` between words. Never use spaces or hyphens in file names.
2. **Capitalise consistently** — Follow the exact capitalisation shown in the checklist. The AI comparison is case-insensitive, but maintain consistency for human readability.
3. **Include project code** — Every file must include the project code so multiple projects can share the same folder structure without conflicts.
4. **Version suffix on final documents** — Include `_v{major}.{minor}` on all documents that go through formal versioning (project plan, design documents, test plans). Working drafts may omit the version.
5. **Avoid special characters** — No `#`, `%`, `&`, `+`, `{`, `}`, `\`, `/` in file names. SharePoint and Power Automate handle these poorly.
6. **PDF for signed documents** — All documents requiring a signature must be stored as PDF. Word/Excel source files may also be stored but the signed PDF is what the AI checks against.

---

## Folder Structure

```
Project Documents/
├── 01_P0_Initiation/
│   ├── Project_Initiation_Document_{ProjectCode}_v1.0.pdf
│   ├── Business_Case_{ProjectCode}_v1.0.docx
│   ├── Stakeholder_Register_{ProjectCode}.xlsx
│   ├── High-Level_Project_Scope_{ProjectCode}_v1.0.docx
│   ├── Risk_Register_Initial_{ProjectCode}_v1.0.xlsx
│   └── Project_Approval_Record_{ProjectCode}.pdf
├── 02_P1_Offers/
│   ├── Offer_{ProjectCode}_v1.2.pdf
│   ├── Customer_Requirements_Specification_{ProjectCode}_v1.0.docx
│   ├── Technical_Feasibility_Assessment_{ProjectCode}.docx
│   ├── Contract_{ProjectCode}.pdf
│   └── Resource_Availability_Confirmation_{ProjectCode}.docx
├── 03_P2_Planning/
│   └── ...
├── 04_P3_Execution/
│   └── ...
├── 05_P4_Monitoring/
│   └── ...
└── 06_P5_Closure/
    └── ...
```

---

## Fuzzy Matching (AI Prompt Guidance)

The AI prompt includes a fuzzy matching instruction to reduce false positives caused by minor naming differences:

> *"If a file name differs only in spacing, capitalisation, or version suffix from a checklist entry, treat it as a match. Flag it as 'incomplete' rather than 'missing' if the core document name matches."*

However, fuzzy matching is not a substitute for proper naming conventions. Consistent naming is the most effective way to ensure accurate AI results.

---

## Governance

- This naming convention document must be distributed to all Project Managers before go-live.
- Include naming conventions in the project onboarding checklist.
- PM Lead is the owner of this document. Any updates must be communicated to all PMs and reflected in the Document Checklist.
