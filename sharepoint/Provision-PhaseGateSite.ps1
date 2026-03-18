<#
.SYNOPSIS
    Provisions the Phase Gate Reviews SharePoint site, lists, and document library
    required for the AI-Supported Phase Gate Review system.

.DESCRIPTION
    This script uses PnP PowerShell to:
    - Create (or connect to) the Phase Gate Reviews Team Site
    - Create the Project Documents library with phase folders
    - Create the Phase Gate Submissions list with all required columns
    - Create the Document Checklist list with all required columns

.PARAMETER SiteUrl
    The full URL of the SharePoint site to provision.
    If the site does not exist, it will be created as a Team Site.

.PARAMETER AdminUrl
    The SharePoint Admin Center URL (e.g. https://contoso-admin.sharepoint.com).

.EXAMPLE
    .\Provision-PhaseGateSite.ps1 -SiteUrl "https://contoso.sharepoint.com/sites/PhaseGateReviews" `
                                  -AdminUrl "https://contoso-admin.sharepoint.com"

.NOTES
    Prerequisites:
    - PnP PowerShell module: Install-Module PnP.PowerShell
    - SharePoint Admin permissions
    - Run: Connect-PnPOnline before calling this script, or provide credentials interactively.
#>

param (
    [Parameter(Mandatory = $true)]
    [string]$SiteUrl,

    [Parameter(Mandatory = $true)]
    [string]$AdminUrl
)

# ---------------------------------------------------------------------------
# Helper: Write timestamped log messages
# ---------------------------------------------------------------------------
function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $ts = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$ts] [$Level] $Message"
}

# ---------------------------------------------------------------------------
# 1. Connect to SharePoint Admin and ensure site exists
# ---------------------------------------------------------------------------
Write-Log "Connecting to SharePoint Admin: $AdminUrl"
Connect-PnPOnline -Url $AdminUrl -Interactive

$existingSite = Get-PnPTenantSite -Url $SiteUrl -ErrorAction SilentlyContinue
if ($null -eq $existingSite) {
    Write-Log "Site not found. Creating Team Site at $SiteUrl ..."
    New-PnPSite -Type TeamSite `
                -Title "Phase Gate Reviews" `
                -Alias "PhaseGateReviews" `
                -Description "AI-Supported Phase Gate Review — document completeness checking" `
                -IsPublic $false
    Write-Log "Site created."
} else {
    Write-Log "Site already exists at $SiteUrl. Connecting ..."
}

Connect-PnPOnline -Url $SiteUrl -Interactive
Write-Log "Connected to $SiteUrl"

# ---------------------------------------------------------------------------
# 2. Create the Project Documents library with phase sub-folders
# ---------------------------------------------------------------------------
Write-Log "Provisioning 'Project Documents' library ..."

$library = Get-PnPList -Identity "Project Documents" -ErrorAction SilentlyContinue
if ($null -eq $library) {
    New-PnPList -Title "Project Documents" -Template DocumentLibrary -OnQuickLaunch
    Write-Log "Library 'Project Documents' created."
} else {
    Write-Log "Library 'Project Documents' already exists. Skipping creation."
}

$phaseFolders = @(
    "01_P0_Initiation",
    "02_P1_Offers",
    "03_P2_Planning",
    "04_P3_Execution",
    "05_P4_Monitoring",
    "06_P5_Closure"
)

foreach ($folder in $phaseFolders) {
    $existing = Get-PnPFolder -Url "Project Documents/$folder" -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        Add-PnPFolder -Name $folder -Folder "Project Documents"
        Write-Log "  Created folder: $folder"
    } else {
        Write-Log "  Folder already exists: $folder"
    }
}

# ---------------------------------------------------------------------------
# 3. Create the Phase Gate Submissions list
# ---------------------------------------------------------------------------
Write-Log "Provisioning 'Phase Gate Submissions' list ..."

$submissionsList = Get-PnPList -Identity "Phase Gate Submissions" -ErrorAction SilentlyContinue
if ($null -eq $submissionsList) {
    New-PnPList -Title "Phase Gate Submissions" -Template GenericList -OnQuickLaunch
    Write-Log "List 'Phase Gate Submissions' created."
} else {
    Write-Log "List 'Phase Gate Submissions' already exists. Skipping creation."
}

# Add columns to Phase Gate Submissions
$submissionsColumns = @(
    @{ InternalName = "ProjectName";   DisplayName = "Project Name";     Type = "Text" },
    @{ InternalName = "Phase";         DisplayName = "Phase";            Type = "Choice"; Choices = @("P0","P1","P2","P3","P4","P5") },
    @{ InternalName = "SubmittedBy";   DisplayName = "Submitted By";     Type = "User" },
    @{ InternalName = "SubmittedDate"; DisplayName = "Date";             Type = "DateTime" },
    @{ InternalName = "ReviewStatus";  DisplayName = "Status";           Type = "Choice"; Choices = @("Pending","Under Review","Approved","Rejected") },
    @{ InternalName = "AIScore";       DisplayName = "AI Score";         Type = "Number" },
    @{ InternalName = "AIReportLink";  DisplayName = "AI Report Link";   Type = "URL" }
)

foreach ($col in $submissionsColumns) {
    $existing = Get-PnPField -List "Phase Gate Submissions" -Identity $col.InternalName -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        if ($col.Type -eq "Choice") {
            Add-PnPField -List "Phase Gate Submissions" `
                         -DisplayName $col.DisplayName `
                         -InternalName $col.InternalName `
                         -Type Choice `
                         -Choices $col.Choices
        } elseif ($col.Type -eq "User") {
            Add-PnPField -List "Phase Gate Submissions" `
                         -DisplayName $col.DisplayName `
                         -InternalName $col.InternalName `
                         -Type User
        } elseif ($col.Type -eq "DateTime") {
            Add-PnPField -List "Phase Gate Submissions" `
                         -DisplayName $col.DisplayName `
                         -InternalName $col.InternalName `
                         -Type DateTime
        } elseif ($col.Type -eq "Number") {
            Add-PnPField -List "Phase Gate Submissions" `
                         -DisplayName $col.DisplayName `
                         -InternalName $col.InternalName `
                         -Type Number
        } elseif ($col.Type -eq "URL") {
            Add-PnPField -List "Phase Gate Submissions" `
                         -DisplayName $col.DisplayName `
                         -InternalName $col.InternalName `
                         -Type URL
        } else {
            Add-PnPField -List "Phase Gate Submissions" `
                         -DisplayName $col.DisplayName `
                         -InternalName $col.InternalName `
                         -Type Text
        }
        Write-Log "  Added column: $($col.DisplayName)"
    } else {
        Write-Log "  Column already exists: $($col.DisplayName)"
    }
}

# ---------------------------------------------------------------------------
# 4. Create the Document Checklist list
# ---------------------------------------------------------------------------
Write-Log "Provisioning 'Document Checklist' list ..."

$checklistList = Get-PnPList -Identity "Document Checklist" -ErrorAction SilentlyContinue
if ($null -eq $checklistList) {
    New-PnPList -Title "Document Checklist" -Template GenericList -OnQuickLaunch
    Write-Log "List 'Document Checklist' created."
} else {
    Write-Log "List 'Document Checklist' already exists. Skipping creation."
}

$checklistColumns = @(
    @{ InternalName = "ChecklistPhase";      DisplayName = "Phase";               Type = "Choice"; Choices = @("P0","P1","P2","P3","P4","P5") },
    @{ InternalName = "DocumentName";        DisplayName = "Document Name";       Type = "Text" },
    @{ InternalName = "TemplateReference";   DisplayName = "Template Reference";  Type = "Text" },
    @{ InternalName = "Responsible";         DisplayName = "Responsible";         Type = "Choice"; Choices = @("KAM","Lead Engineer","Project Manager","Finance") },
    @{ InternalName = "IsMandatory";         DisplayName = "Is Mandatory";        Type = "Boolean" },
    @{ InternalName = "CompletenessRule";    DisplayName = "Completeness Rule";   Type = "Note" }
)

foreach ($col in $checklistColumns) {
    $existing = Get-PnPField -List "Document Checklist" -Identity $col.InternalName -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        if ($col.Type -eq "Choice") {
            Add-PnPField -List "Document Checklist" `
                         -DisplayName $col.DisplayName `
                         -InternalName $col.InternalName `
                         -Type Choice `
                         -Choices $col.Choices
        } elseif ($col.Type -eq "Boolean") {
            Add-PnPField -List "Document Checklist" `
                         -DisplayName $col.DisplayName `
                         -InternalName $col.InternalName `
                         -Type Boolean
        } elseif ($col.Type -eq "Note") {
            Add-PnPField -List "Document Checklist" `
                         -DisplayName $col.DisplayName `
                         -InternalName $col.InternalName `
                         -Type Note
        } else {
            Add-PnPField -List "Document Checklist" `
                         -DisplayName $col.DisplayName `
                         -InternalName $col.InternalName `
                         -Type Text
        }
        Write-Log "  Added column: $($col.DisplayName)"
    } else {
        Write-Log "  Column already exists: $($col.DisplayName)"
    }
}

# ---------------------------------------------------------------------------
# 5. Apply site permissions (optional — adjust to your org's policy)
# ---------------------------------------------------------------------------
Write-Log "Setting site permissions ..."
Write-Log "  NOTE: Review and adjust permissions manually to match your organisation's policy."
Write-Log "  Recommended: PM Lead = Owner; Project Managers = Member; Power Automate service account = Member."

# ---------------------------------------------------------------------------
# Done
# ---------------------------------------------------------------------------
Write-Log "==========================================================="
Write-Log " Provisioning complete!"
Write-Log " Site URL      : $SiteUrl"
Write-Log " Library       : Project Documents (6 phase folders)"
Write-Log " List 1        : Phase Gate Submissions"
Write-Log " List 2        : Document Checklist"
Write-Log "==========================================================="
Write-Log " NEXT STEPS:"
Write-Log "  1. Fill in Document Checklist with mandatory docs per phase"
Write-Log "  2. Set up Teams channel and pin SharePoint as a tab"
Write-Log "  3. Import Power Automate flow from /power-automate/PhaseGate-AICheck-Flow.json"
Write-Log "==========================================================="
