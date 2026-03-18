# AI-Supported Phase Gate Review — Implementation Guide

**Document Type:** Implementation & Pitch Guide  
**Audience:** Project Management · IT · Management  
**Tool Stack:** Microsoft Teams, Power Automate, SharePoint, AI API  
**Status:** Draft — For Review & Approval  
**Prepared by:** Anantha Shayana · IT  
**Date:** 12 March 2026

---

## 1. What Problem Are We Solving?

Today, phase gate reviews are largely manual. Project managers must check whether all mandatory documents are present and complete before a project can advance to the next phase. This process is:

- **Time-consuming** — reviewing document lists manually for every project and every phase takes significant effort
- **Inconsistent** — different reviewers apply different standards; documents that are clearly missing may be overlooked
- **Not transparent** — there is no structured audit trail showing what was checked, by whom, and what the outcome was
- **Delayed** — feedback to the project team is slow, causing bottlenecks at every phase transition

**The Result:** Projects advance with incomplete documentation, increasing risk. Or they are held up unnecessarily while a PM manually compiles a list of what is missing. Both outcomes are avoidable.

---

## 2. The Proposed Solution

An AI-supported Phase Gate Review system built entirely within our existing Microsoft 365 environment — **no new software licences required**.

### How It Works

1. A Project Manager submits a phase gate request directly from Microsoft Teams
2. Power Automate automatically scans the project's SharePoint folder for the phase
3. An AI engine compares the documents found against the mandatory checklist for that phase
4. The AI generates a structured review report: completeness score, missing documents, flags, recommendation
5. The report is delivered to the Project Manager as an Adaptive Card in Microsoft Teams
6. The PM reviews the AI report and makes the final **Go / No-Go** decision — AI supports, never decides

> **Key Principle:** Final approval decisions remain entirely with Project Management. The AI identifies gaps and generates the report. The human decides.

---

## 3. What We Need From Management

| What We Need | Why It Is Needed | Owner |
|---|---|---|
| SharePoint site access for the project document library | Power Automate must read documents to check completeness | IT / SharePoint Admin |
| Agreed mandatory document list per phase (P0–P5) | This is the checklist the AI checks against — without it, nothing works | PM Lead / Head of PMO |
| Completeness criteria per document | AI needs to know what 'complete' means for each document type | PM Lead |
| IT approval to call an external AI API from Power Automate | Required for GDPR / data residency compliance sign-off | IT / Data Privacy |
| One pilot project to test on (low risk, active) | We build and test on a real but low-stakes project before full rollout | Project Sponsor |
| Power Automate Premium licence (if not already active) | The HTTP action needed to call the AI API requires a Premium connector | IT / Procurement |

> ⚠️ **Most Critical Item:** The mandatory document checklist per phase is the single most important prerequisite. Everything else — the AI, the automation, the Teams card — is plumbing. The checklist is the brain. **This must be agreed in writing before any technical work begins.**

---

## 4. Tool Stack — What We Use and Why

| Tool | Role in the System | Why This Tool |
|---|---|---|
| **Microsoft Teams** | User interface — PM submits gate, receives report, makes decision | Already deployed. No new software. Native to our environment. |
| **Power Automate** | Orchestration — connects all parts, runs the workflow automatically | Included in Microsoft 365. Supports SharePoint, Teams, HTTP API calls. |
| **SharePoint** | Document storage and checklist — source of truth for all documents | Already stores our project documents. No migration needed. |
| **Azure OpenAI / Claude** | AI engine — compares documents, identifies gaps, generates report | Azure OpenAI keeps data within our Azure tenant (GDPR compliant). |
| **Adaptive Cards** | Teams notification format — structured, interactive card for the PM | Native Teams format. PM can approve/reject directly inside Teams. |

---

## 5. Step-by-Step Build Guide

The build is organised into 5 phases. Estimated total effort: **3–5 days** for a single developer with Power Automate experience.

---

### Phase 1 — Prepare (Day 1)

#### STEP 1 — Set Up SharePoint

⏱ 30 min | 📍 SharePoint Online | Difficulty: Easy

**Option A — Script (Recommended)**

Run the PnP provisioning script: `sharepoint/Provision-PhaseGateSite.ps1`

```powershell
# Install PnP PowerShell if not already installed
Install-Module PnP.PowerShell -Force

# Run the provisioning script
.\sharepoint\Provision-PhaseGateSite.ps1 `
    -SiteUrl "https://contoso.sharepoint.com/sites/PhaseGateReviews" `
    -AdminUrl "https://contoso-admin.sharepoint.com"
```

**Option B — Manual**

1. Go to SharePoint Online → Create a new Team Site named **'Phase Gate Reviews'**
2. Create a Document Library named **'Project Documents'**. Inside, create phase folders:
   - `01_P0_Initiation`, `02_P1_Offers`, `03_P2_Planning`, `04_P3_Execution`, `05_P4_Monitoring`, `06_P5_Closure`
3. Create a list named **'Phase Gate Submissions'** with columns:
   - Project Name (text), Phase (choice: P0/P1/P2/P3/P4/P5), Submitted By (person), Date (date/time), Status (choice: Pending / Under Review / Approved / Rejected), AI Score (number), AI Report Link (hyperlink)
4. Create a list named **'Document Checklist'** with columns:
   - Phase (choice), Document Name (text), Template Reference (text), Responsible (choice: KAM / Lead Engineer), Is Mandatory (yes/no), Completeness Rule (multi-line text)
5. Fill in the Document Checklist using `checklist/document-checklist-all-phases.csv` as your starting template

> 💡 **Pro Tip:** Naming consistency is critical. The AI matches document file names in SharePoint against the Document Checklist. If a file is named differently from the checklist entry, the AI will flag it as missing. Agree on exact naming conventions before filling in the checklist. See `checklist/naming-conventions.md`.

---

#### STEP 2 — Set Up the Teams Channel

⏱ 15 min | 📍 Microsoft Teams | Difficulty: Easy

1. Open Microsoft Teams → Create a new team: **'Phase Gate Reviews'**
2. Inside the team → **'...' → 'Add channel'** → Name: **'Phase Gate Reviews'** → Standard visibility
3. In the channel → **'+'** tab → Search **'Workflows'** → Add it (installs Power Automate connector natively)
4. Click **'+'** → Search **'SharePoint'** → connect to your 'Phase Gate Reviews' site (so PMs can see documents without leaving Teams)

> 💡 **Pro Tip:** Create one channel per major project if you run many in parallel. Naming: `'PGR – [Project Name] – [Phase]'`. This keeps notifications organised and PM-specific.

---

### Phase 2 — Build the Flow (Days 2–3)

#### STEP 3 — Build the Trigger Flow in Power Automate

⏱ 45 min | 📍 flow.microsoft.com | Difficulty: Medium

**Option A — Import (Recommended)**

1. Go to `flow.microsoft.com` → **My Flows → Import → Import Package (Legacy)**
2. Upload `power-automate/PhaseGate-AICheck-Flow.json`
3. Configure the connections and parameters (see `_setup_instructions` at the bottom of the JSON)

**Option B — Build from Scratch**

1. Go to `flow.microsoft.com` → **'+ Create' → 'Automated cloud flow'** → Name: **'Phase Gate – AI Check'**
2. **Trigger:** 'When an item is created' (SharePoint connector). Set Site = your SharePoint site. List = 'Phase Gate Submissions'.
3. **Step:** 'Get files (properties only)' (SharePoint). Site = your site. Library = 'Project Documents'. Filter by the phase folder using the Phase dynamic value.
4. **Step:** 'Get items' (SharePoint). List = 'Document Checklist'. Filter query: `ChecklistPhase eq '@{triggerBody()?['Phase']}'`
5. **Step:** 'Compose' (Data Operations). Build the full AI prompt — see `prompts/user-prompt-template.md` for the complete template.

> 💡 **Pro Tip:** Save your flow every 10 minutes. Power Automate sessions can time out without warning.

---

#### STEP 4 — Add the AI Call

⏱ 30 min | 📍 Power Automate — HTTP Action | Difficulty: Medium

1. **Add an HTTP action** → Method = POST
2. **URI:** For Azure OpenAI: `https://your-resource.openai.azure.com/openai/deployments/gpt-4o/chat/completions?api-version=2024-02-01`
3. **Headers:**
   ```
   Content-Type: application/json
   api-key: [reference your AI_API_KEY Environment Variable]
   ```
4. **Body:**
   ```json
   {
     "model": "gpt-4o",
     "max_tokens": 1500,
     "temperature": 0,
     "messages": [
       { "role": "system", "content": "[paste system prompt from prompts/system-prompt.md]" },
       { "role": "user",   "content": "@{outputs('Compose_AI_user_prompt')}" }
     ]
   }
   ```
5. **Parse JSON** on the HTTP response body. Schema must match the JSON format the AI returns (score, status, summary, documents array, recommendation, action_required array).

> 💡 **NEVER paste your API key directly into the flow.** Always store it as a Power Automate Environment Variable of type Secret. See Step 7.

---

#### STEP 5 — Post the Adaptive Card to Teams

⏱ 20 min | 📍 Power Automate — Teams Connector | Difficulty: Easy

1. Add **'Post adaptive card and wait for a response'** (Microsoft Teams connector)
2. Post in = Channel. Team = Phase Gate Reviews. Channel = 'Phase Gate Reviews'.
3. Paste the Adaptive Card JSON from `adaptive-cards/phase-gate-review-card.json`. Replace the `${placeholder}` values with dynamic content from previous steps.
4. **Handle the PM response:** The flow pauses and waits for the PM to click a button. The response will contain the `decision` value: `approve`, `request_changes`, or `escalate`.
5. Add a **Switch** action on the decision value:
   - `approve` → Update SharePoint Status to Approved + notify team
   - `request_changes` → Update to Rejected + notify PM with action items
   - `escalate` → Post message to Teams channel tagging the Project Sponsor

> 💡 **Pro Tip:** The 'Post adaptive card and WAIT' action has a default timeout of 30 days. Set a 48-hour Delay + reminder action before the card expires.

---

#### STEP 6 — Update SharePoint and Close the Loop

⏱ 20 min | 📍 Power Automate — Final Steps | Difficulty: Easy

1. **'Update item'** (SharePoint) — Update Status, AI Score, and AI Report Link on the submission record
2. **'Create file'** (SharePoint) — Save the full AI response JSON to `Project Documents/AI_Reports/{ProjectName}-{Phase}-AIReport-{Date}.json`
3. **'Post message'** (Teams) — Send confirmation to PM: `Phase gate review complete. Phase: P0. Decision: [decision]. AI Score: [score]%. Full report saved to SharePoint.`
4. On **approve**: Post to the main project channel: `✅ [Project Name] has passed the [Phase] gate. Next phase can begin.`

> 💡 **Pro Tip:** Add error handling. Click **'...'** on any critical action → **'Configure run after'** → check **'has failed'**. Add a notification action in the failure branch.

---

### Phase 3 — Connect the AI (Day 3)

#### STEP 7 — Get Your AI API Key

⏱ 15 min | 📍 Azure Portal or Anthropic Console | Difficulty: Easy

**Option A — Azure OpenAI (Recommended for Enterprise)**
1. Go to `portal.azure.com` → Create resource → **'Azure OpenAI'** → Create
2. Deploy model **GPT-4o**
3. Get the **Endpoint URL** and **API Key** from 'Keys and Endpoint' section
4. Data stays within your Azure tenant — GDPR compliant

**Option B — Claude API (Quick Start / Prototyping)**
1. Go to `console.anthropic.com` → Sign up → API Keys → Create Key
2. Cost: approximately €0.003 per review
3. **Confirm with IT on data residency before using in production**

**Store the key as an Environment Variable**
1. Power Automate → **Solutions → Default Solution → Environment Variables → + New**
2. Display Name: `AI_API_KEY` | Type: **Secret** | Paste your key as Current Value
3. In your HTTP action headers, use the dynamic content picker → Environment Variables → `AI_API_KEY`

---

#### STEP 8 — Write the AI Prompt

⏱ 20 min | 📍 Power Automate — Compose Action | Difficulty: Medium

See `prompts/system-prompt.md` for the system role instruction.  
See `prompts/user-prompt-template.md` for the complete user prompt with all dynamic content placeholders.

The required AI output format:
```json
{
  "score": 0-100,
  "status": "RED|YELLOW|GREEN",
  "summary": "text",
  "documents": [
    {"name":"...","template":"TMPL_...","owner":"...","status":"missing|incomplete|complete","reason":"..."}
  ],
  "recommendation": "Grant Release|Postpone|Escalate",
  "action_required": ["..."]
}
```

---

### Phase 4 — Test (Day 4)

#### STEP 9 — Test End-to-End

⏱ 60 min | 📍 Power Automate + Teams + SharePoint | Difficulty: Medium

1. **Create a test project in SharePoint** — Upload 3–4 fake documents. Intentionally leave 2 mandatory documents missing.
2. **Trigger the flow manually** — Add a new item to 'Phase Gate Submissions'. Open Power Automate → Your flow → Run history. Click the running instance to watch each step execute.
3. **Check each step output** — Verify: files were fetched, AI prompt contains real data, HTTP call returned 200, AI JSON is valid, Teams card appeared.
4. **Test all three PM decisions** — Approve → verify Approved in SharePoint. Request Changes → verify Rejected. Escalate → verify sponsor notification.
5. **Test with a complete document set** — Upload ALL mandatory documents. Verify AI returns score 100, status GREEN, recommendation 'Grant Release'.

**Common Issues and Fixes**

| Problem | Cause | Fix |
|---|---|---|
| AI flags documents as missing but they exist | File names don't match checklist entries | Add fuzzy matching instruction to prompt; enforce naming conventions |
| HTTP action returns 401 Unauthorized | API key stored incorrectly | Re-save the Environment Variable; verify it is referenced (not pasted) in the action |
| Parse JSON step fails | AI returned text instead of JSON | Strengthen prompt: add *'Return ONLY valid JSON, no other text'* |
| Teams card not appearing | Teams team/channel IDs incorrect | Get correct IDs from Teams URL or Graph Explorer |

---

### Phase 5 — Go Live (Day 5 + Ongoing)

#### STEP 10 — Pilot and Scale

⏱ 1–2 weeks | 📍 Teams + SharePoint + Power Automate | Difficulty: Easy

1. **Run a pilot on one low-risk project** — Brief the PM. Monitor every flow run for 2 weeks.
2. **Distribute the naming conventions guide** — `checklist/naming-conventions.md` — This is the most important governance action.
3. **Review AI accuracy monthly** — Compare AI recommendations vs. actual PM decisions. If AI is wrong >20% of the time, review the checklist and prompt.
4. **Add Power BI reporting** — Connect Power BI to 'Phase Gate Submissions' list. Track: phases reviewed, average AI score by project, approval rates, most commonly missing documents.
5. **Scale to all projects** — Once pilot is stable, onboard all PMs. Hold a 30-minute demo. Emphasise: AI supports the review, PM makes the final decision.

> 💡 **Adoption Tip:** The biggest risk is PMs not trusting the AI output. Build trust by being fully transparent — always show the PM the complete list of documents the AI reviewed. When the AI is wrong, log it, fix the checklist, and communicate the improvement. Trust is built through transparency and iteration.

---

## 6. AI Prompt Templates

See dedicated files:
- `prompts/system-prompt.md` — System role instruction (copy into the first message in the AI API body)
- `prompts/user-prompt-template.md` — User prompt template with all dynamic content placeholders

---

## 7. Estimated Effort and Timeline

| Activity | Effort | Who | When |
|---|---|---|---|
| Agree mandatory document checklist (all phases) | 2–5 days | PM Lead + Team | Week 1 — Before build |
| SharePoint site + lists setup | 0.5 days | Developer | Day 1 |
| Teams channel + Workflows setup | 0.5 days | Developer | Day 1 |
| Power Automate flow — trigger + document fetch | 1 day | Developer | Day 2 |
| Power Automate flow — AI call + parse response | 1 day | Developer | Day 3 |
| Teams Adaptive Card design and integration | 0.5 days | Developer | Day 3 |
| End-to-end testing — all branches | 1 day | Developer + PM | Day 4 |
| Pilot on first project | 2 weeks | Developer + PM | Week 2–3 |
| Full rollout | Ongoing | PM Lead | Week 4+ |

**Total Build Effort: ~4–5 developer days** after checklist is agreed.

---

## 8. Risks and How We Mitigate Them

| Risk | Likelihood | Mitigation |
|---|---|---|
| AI flags documents as missing due to inconsistent file naming | High | Agree and enforce naming conventions before build. Distribute and train before go-live. See `checklist/naming-conventions.md`. |
| IT blocks external API calls from Power Automate | Medium | Use Azure OpenAI — data stays within Azure tenant. Engage IT early. |
| PMs do not trust the AI output | Medium | Show PMs the full document list reviewed, not just the score. Log AI errors and show improvement over time. |
| Power Automate Premium licence not available | Low | Verify licence status with IT now. The HTTP connector requires Premium. |
| Checklist not agreed before build starts | High | Do not begin technical build until the checklist is signed off. Block time with PM Lead in Week 1. |

---

## 9. Recommended Next Steps

1. **Management** to confirm support and nominate a PM Lead to own the document checklist
2. **IT** to confirm: (a) Power Automate Premium licence, (b) Azure OpenAI or external AI API approval, (c) SharePoint access for the automation account
3. **PM Lead** to organise a working session to agree the mandatory document list for all phases (P0–P5) within 5 business days
4. **Developer** to begin SharePoint and Teams setup in parallel once IT confirmation is received
5. **Pilot kick-off** on one agreed project — target: within 3 weeks of management approval

---

*— End of Implementation Guide —*
