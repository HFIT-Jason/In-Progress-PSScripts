# =============================================================================
# Triple Point - Everyone SPO Site: Guest Access Audit
# Purpose : Identify ALL guest/external accounts with access to the site
#           and surface sharing history to establish how access was granted.
# Auth    : App-only (client credentials) — bypasses Conditional Access policy
# Requires: Sites.FullControl.All granted to M365 Permissions Audit app
# Run via : Azure Cloud Shell (PowerShell)
# =============================================================================

# --- CONFIGURATION -----------------------------------------------------------
$tenantId     = ""
$clientId     = ""   # M365 Permissions Audit app
$clientSecret = ""   # Create in Entra, delete after use
$siteRelPath  = "/sites/TriplePoint-Everyone"
# -----------------------------------------------------------------------------


# 1. AUTHENTICATE (app-only — client credentials)
Write-Host "`n[1/4] Authenticating as app..." -ForegroundColor Cyan

$tokenBody = @{
    grant_type    = "client_credentials"
    scope         = "https://graph.microsoft.com/.default"
    client_id     = $clientId
    client_secret = $clientSecret
}

$tokenResponse = Invoke-RestMethod `
    -Uri "https://login.microsoftonline.com/$tenantId/oauth2/v2.0/token" `
    -Method POST `
    -Body $tokenBody

$token   = $tokenResponse.access_token
$headers = @{ Authorization = "Bearer $token" }

Write-Host "    Authenticated successfully." -ForegroundColor Green


# 2. GET SITE ID
Write-Host "`n[2/4] Resolving site ID for Triple Point - Everyone..." -ForegroundColor Cyan

$siteResponse = Invoke-RestMethod `
    -Uri "https://graph.microsoft.com/v1.0/sites/triplepoint.sharepoint.com:$siteRelPath" `
    -Headers $headers

$siteId = $siteResponse.id
Write-Host "    Site ID: $siteId" -ForegroundColor Green


# 3. LIST ALL SITE PERMISSIONS — FLAG GUESTS/EXTERNALS
Write-Host "`n[3/4] Fetching all site-level permissions..." -ForegroundColor Cyan

$permissionsResponse = Invoke-RestMethod `
    -Uri "https://graph.microsoft.com/v1.0/sites/$siteId/permissions" `
    -Headers $headers

$guestAccounts = @()

$permissionsResponse.value | ForEach-Object {
    $perm = $_
    $roles = $perm.roles -join ", "

    $perm.grantedToIdentities | ForEach-Object {
        $email = $_.user.email
        $name  = $_.user.displayName

        # Flag any account that is external (not triplepoint.co.uk)
        if ($email -notlike "*@triplepoint.co.uk") {
            $guestAccounts += [PSCustomObject]@{
                DisplayName  = $name
                Email        = $email
                Roles        = $roles
                PermissionId = $perm.id
            }
        }
    }
}

Write-Host "`n    --- External / Guest Accounts on Site ---" -ForegroundColor Yellow

if ($guestAccounts.Count -eq 0) {
    Write-Host "    No external accounts found." -ForegroundColor Green
} else {
    $guestAccounts | Format-Table DisplayName, Email, Roles, PermissionId -AutoSize
    Write-Host "    Total external accounts found: $($guestAccounts.Count)" -ForegroundColor Red
}


# 4. QUERY UNIFIED AUDIT LOG — ALL SHARING EVENTS ON THIS SITE
Write-Host "`n[4/4] Querying audit log for all sharing events on this site..." -ForegroundColor Cyan

$auditQuery = @{
    displayName       = "GuestAccessAudit-TP-Everyone"
    filteringCriteria = @{
        operations = @(
            "SharingInvitationCreated",
            "SharingInvitationAccepted",
            "AddedToSecureLink",
            "SecureLinkUsed",
            "SharingSet"
        )
    }
} | ConvertTo-Json -Depth 5

$auditQueryResponse = Invoke-RestMethod `
    -Uri "https://graph.microsoft.com/v1.0/security/auditLog/queries" `
    -Method POST `
    -Headers ($headers + @{ "Content-Type" = "application/json" }) `
    -Body $auditQuery

$queryId = $auditQueryResponse.id
Write-Host "    Audit query submitted: $queryId"
Write-Host "    Polling for results..." -ForegroundColor Yellow

do {
    Start-Sleep -Seconds 5
    $statusCheck = Invoke-RestMethod `
        -Uri "https://graph.microsoft.com/v1.0/security/auditLog/queries/$queryId" `
        -Headers $headers
    Write-Host "    Status: $($statusCheck.status)"
} while ($statusCheck.status -ne "succeeded")

$auditRecords = Invoke-RestMethod `
    -Uri "https://graph.microsoft.com/v1.0/security/auditLog/queries/$queryId/records" `
    -Headers $headers

Write-Host "`n    --- Sharing Audit Records ---" -ForegroundColor Yellow

if ($auditRecords.value.Count -eq 0) {
    Write-Host "    No sharing events found in audit log." -ForegroundColor Green
} else {
    $auditRecords.value | ForEach-Object {
        Write-Host "    Date      : $($_.createdDateTime)"
        Write-Host "    Initiated : $($_.userPrincipalName)"
        Write-Host "    Operation : $($_.operation)"
        Write-Host "    Object    : $($_.objectId)"
        Write-Host "    ----------------------------------------"
    }
}


# =============================================================================
# SUMMARY
# =============================================================================
Write-Host "`n=== AUDIT COMPLETE ===" -ForegroundColor Green
Write-Host "Review output above for:"
Write-Host "  - All external/guest accounts currently holding site permissions"
Write-Host "  - Sharing events showing who granted access and when"
Write-Host "`nNext steps:"
Write-Host "  1. Manually revoke any guest permissions that should not exist"
Write-Host "  2. Delete the client secret in Entra immediately"
Write-Host "  3. Remove Sites.FullControl.All from the app once done`n"
