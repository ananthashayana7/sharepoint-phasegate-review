#Requires -Modules PnP.PowerShell
<#
.SYNOPSIS
    Provisions the SharePoint assets required for the AI-Supported Phase Gate Review solution.

.DESCRIPTION
    Creates or connects to the target SharePoint site, provisions the document library and lists,
    creates the standard phase folders plus AI_Reports, and seeds the Document Checklist list from
    the repository CSV when the list is empty.

.PARAMETER SiteUrl
    Target site URL, for example:
    https://contoso.sharepoint.com/sites/PhaseGateReviews

.PARAMETER AdminUrl
    SharePoint admin center URL, for example:
    https://contoso-admin.sharepoint.com

.PARAMETER ChecklistCsvPath
    Optional path to the checklist CSV. Defaults to the repository copy.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern("^https://[^/]+\.sharepoint\.com/sites/[^/]+/?$")]
    [string]$SiteUrl,

    [Parameter(Mandatory = $true)]
    [ValidatePattern("^https://[^/]+-admin\.sharepoint\.com/?$")]
    [string]$AdminUrl,

    [string]$ChecklistCsvPath = (Join-Path (Split-Path -Parent $PSScriptRoot) "checklist\document-checklist-all-phases.csv")
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Log {
    param(
        [string]$Message,
        [string]$Level = "INFO"
    )

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    Write-Host "[$timestamp] [$Level] $Message"
}

function Ensure-Folder {
    param(
        [string]$LibraryTitle,
        [string]$FolderName
    )

    $existingFolder = Get-PnPFolder -Url "$LibraryTitle/$FolderName" -ErrorAction SilentlyContinue
    if ($null -eq $existingFolder) {
        Add-PnPFolder -Name $FolderName -Folder $LibraryTitle | Out-Null
        Write-Log "  Created folder: $FolderName"
    } else {
        Write-Log "  Folder already exists: $FolderName"
    }
}

function Ensure-Field {
    param(
        [string]$ListTitle,
        [string]$DisplayName,
        [string]$InternalName,
        [ValidateSet("Text", "Choice", "User", "DateTime", "Number", "URL", "Boolean", "Note")]
        [string]$Type,
        [string[]]$Choices = @()
    )

    $existingField = Get-PnPField -List $ListTitle -Identity $InternalName -ErrorAction SilentlyContinue
    if ($null -ne $existingField) {
        Write-Log "  Field already exists: $DisplayName"
        return
    }

    switch ($Type) {
        "Choice" {
            Add-PnPField -List $ListTitle -DisplayName $DisplayName -InternalName $InternalName -Type Choice -AddToDefaultView -Choices $Choices | Out-Null
        }
        "User" {
            Add-PnPField -List $ListTitle -DisplayName $DisplayName -InternalName $InternalName -Type User -AddToDefaultView | Out-Null
        }
        "DateTime" {
            Add-PnPField -List $ListTitle -DisplayName $DisplayName -InternalName $InternalName -Type DateTime -AddToDefaultView | Out-Null
        }
        "Number" {
            Add-PnPField -List $ListTitle -DisplayName $DisplayName -InternalName $InternalName -Type Number -AddToDefaultView | Out-Null
        }
        "URL" {
            Add-PnPField -List $ListTitle -DisplayName $DisplayName -InternalName $InternalName -Type URL -AddToDefaultView | Out-Null
        }
        "Boolean" {
            Add-PnPField -List $ListTitle -DisplayName $DisplayName -InternalName $InternalName -Type Boolean -AddToDefaultView | Out-Null
        }
        "Note" {
            Add-PnPField -List $ListTitle -DisplayName $DisplayName -InternalName $InternalName -Type Note -AddToDefaultView | Out-Null
        }
        default {
            Add-PnPField -List $ListTitle -DisplayName $DisplayName -InternalName $InternalName -Type Text -AddToDefaultView | Out-Null
        }
    }

    Write-Log "  Added field: $DisplayName"
}

function Import-ChecklistSeed {
    param(
        [string]$ListTitle,
        [string]$CsvPath
    )

    if (-not (Test-Path -LiteralPath $CsvPath)) {
        Write-Log "Checklist CSV not found at $CsvPath. Skipping seed." "WARN"
        return
    }

    $existingItems = Get-PnPListItem -List $ListTitle -PageSize 1 -Fields "ID"
    if ($null -ne $existingItems -and $existingItems.Count -gt 0) {
        Write-Log "Checklist list already contains data. Skipping seed."
        return
    }

    $rows = Import-Csv -LiteralPath $CsvPath
    foreach ($row in $rows) {
        $values = @{
            Title                = $row."Document Name"
            ChecklistPhase       = $row.Phase
            TemplateReference    = $row."Template Reference"
            Responsible          = $row.Responsible
            IsMandatory          = ($row."Is Mandatory" -match "^(?i:yes|true|1)$")
            FilenamePattern      = $row."Filename Pattern"
            CompletenessCriteria = $row."Completeness Criteria"
        }

        Add-PnPListItem -List $ListTitle -Values $values | Out-Null
    }

    Write-Log "Seeded $($rows.Count) checklist rows from $CsvPath"
}

$siteAlias = ($SiteUrl.TrimEnd("/") -split "/")[-1]

Write-Log "Connecting to SharePoint admin center: $AdminUrl"
Connect-PnPOnline -Url $AdminUrl -Interactive

$existingSite = Get-PnPTenantSite -Url $SiteUrl -ErrorAction SilentlyContinue
if ($null -eq $existingSite) {
    Write-Log "Site not found. Creating team site at $SiteUrl"
    New-PnPSite -Type TeamSite -Title "Phase Gate Reviews" -Alias $siteAlias -Description "AI-Supported Phase Gate Review" -IsPublic $false -Wait | Out-Null
    Write-Log "Site created."
} else {
    Write-Log "Site already exists at $SiteUrl"
}

Write-Log "Connecting to target site: $SiteUrl"
Connect-PnPOnline -Url $SiteUrl -Interactive

Write-Log "Ensuring 'Project Documents' library exists"
$documentsLibrary = Get-PnPList -Identity "Project Documents" -ErrorAction SilentlyContinue
if ($null -eq $documentsLibrary) {
    New-PnPList -Title "Project Documents" -Template DocumentLibrary -OnQuickLaunch | Out-Null
    Write-Log "Library created: Project Documents"
} else {
    Write-Log "Library already exists: Project Documents"
}

$phaseFolders = @(
    "AI_Reports",
    "01_P0_Initiation",
    "02_P1_Offers",
    "03_P2_Planning",
    "04_P3_Execution",
    "05_P4_Monitoring",
    "06_P5_Closure"
)

foreach ($folder in $phaseFolders) {
    Ensure-Folder -LibraryTitle "Project Documents" -FolderName $folder
}

Write-Log "Ensuring 'Phase Gate Submissions' list exists"
$submissionsList = Get-PnPList -Identity "Phase Gate Submissions" -ErrorAction SilentlyContinue
if ($null -eq $submissionsList) {
    New-PnPList -Title "Phase Gate Submissions" -Template GenericList -OnQuickLaunch | Out-Null
    Write-Log "List created: Phase Gate Submissions"
} else {
    Write-Log "List already exists: Phase Gate Submissions"
}

Set-PnPField -List "Phase Gate Submissions" -Identity "Title" -Values @{ Title = "Project Name" } | Out-Null

Ensure-Field -ListTitle "Phase Gate Submissions" -DisplayName "Phase" -InternalName "Phase" -Type "Choice" -Choices @("P0", "P1", "P2", "P3", "P4", "P5")
Ensure-Field -ListTitle "Phase Gate Submissions" -DisplayName "Submitted By" -InternalName "SubmittedBy" -Type "User"
Ensure-Field -ListTitle "Phase Gate Submissions" -DisplayName "Submitted Date" -InternalName "SubmittedDate" -Type "DateTime"
Ensure-Field -ListTitle "Phase Gate Submissions" -DisplayName "Status" -InternalName "ReviewStatus" -Type "Choice" -Choices @("Pending", "Under Review", "Approved", "Rejected", "Escalated")
Ensure-Field -ListTitle "Phase Gate Submissions" -DisplayName "AI Score" -InternalName "AIScore" -Type "Number"
Ensure-Field -ListTitle "Phase Gate Submissions" -DisplayName "AI Recommendation" -InternalName "AIRecommendation" -Type "Text"
Ensure-Field -ListTitle "Phase Gate Submissions" -DisplayName "AI Report Link" -InternalName "AIReportLink" -Type "URL"
Ensure-Field -ListTitle "Phase Gate Submissions" -DisplayName "Decision Date" -InternalName "DecisionDate" -Type "DateTime"
Ensure-Field -ListTitle "Phase Gate Submissions" -DisplayName "Decision Comment" -InternalName "DecisionComment" -Type "Note"

Write-Log "Ensuring 'Document Checklist' list exists"
$checklistList = Get-PnPList -Identity "Document Checklist" -ErrorAction SilentlyContinue
if ($null -eq $checklistList) {
    New-PnPList -Title "Document Checklist" -Template GenericList -OnQuickLaunch | Out-Null
    Write-Log "List created: Document Checklist"
} else {
    Write-Log "List already exists: Document Checklist"
}

Set-PnPField -List "Document Checklist" -Identity "Title" -Values @{ Title = "Document Name" } | Out-Null

Ensure-Field -ListTitle "Document Checklist" -DisplayName "Checklist Phase" -InternalName "ChecklistPhase" -Type "Choice" -Choices @("P0", "P1", "P2", "P3", "P4", "P5")
Ensure-Field -ListTitle "Document Checklist" -DisplayName "Template Reference" -InternalName "TemplateReference" -Type "Text"
Ensure-Field -ListTitle "Document Checklist" -DisplayName "Responsible" -InternalName "Responsible" -Type "Choice" -Choices @("KAM", "Lead Engineer", "Project Manager", "Finance", "Legal")
Ensure-Field -ListTitle "Document Checklist" -DisplayName "Is Mandatory" -InternalName "IsMandatory" -Type "Boolean"
Ensure-Field -ListTitle "Document Checklist" -DisplayName "Filename Pattern" -InternalName "FilenamePattern" -Type "Text"
Ensure-Field -ListTitle "Document Checklist" -DisplayName "Completeness Criteria" -InternalName "CompletenessCriteria" -Type "Note"

Import-ChecklistSeed -ListTitle "Document Checklist" -CsvPath $ChecklistCsvPath

Write-Log "Provisioning complete"
Write-Log "Next steps:"
Write-Log "  1. Review the seeded checklist rows with PMO."
Write-Log "  2. Import power-automate/PhaseGate-AICheck-Flow.json."
Write-Log "  3. Configure the AI endpoint, Teams IDs, SponsorEmail, and AI_API_KEY."
Write-Log "  4. Run the manual validation steps from docs/implementation-guide.md."
