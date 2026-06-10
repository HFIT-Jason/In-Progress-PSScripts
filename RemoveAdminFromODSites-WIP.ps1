import-module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell
Connect-SPOService -Url https://triplepoint-admin.sharepoint.com/

$AdminAccount = Read-Host "Enter full email address of the Admin account you want to remove from all OneDrive sites"

#Get all Onedrive sites
$OneDriveSites = Get-SPOSite -Template "SPSPERS" -Limit ALL -IncludePersonalSite $true


# Loop through each OneDrive site and remove the user as admin
foreach ($OneDriveSite in $OneDriveSites) {
   Get-SPOUser -Site $OneDriveSite.URL #-LoginName $username -IsSiteCollectionAdmin $false -ErrorAction SilentlyContinue
   ## Write-Host "Removed admin $username from site $($OneDriveSite.URL)"
}