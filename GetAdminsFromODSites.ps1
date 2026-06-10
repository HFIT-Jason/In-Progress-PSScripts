import-module Microsoft.Online.SharePoint.PowerShell -UseWindowsPowerShell
Connect-SPOService -Url https://triplepoint-admin.sharepoint.com/

#Store account name variable to use.
$AdminAccount = Read-Host "Enter full email address of the Admin account you want to remove from all OneDrive sites"

#Get all Onedrive sites
$OneDriveSites = Get-SPOSite -Template "SPSPERS" -Limit ALL -IncludePersonalSite $true

$SPOAccessArray = [System.Collections.ArrayList]@()
# Loop through each OneDrive site and remove the user as admin
foreach ($url in $OneDriveSites.Url) {
    
#Adds admin account declared at the start as an admin to all OneDrive site collections. This is required to check the permissions
    Set-SPOUser -Site $url -LoginName $AdminAccount -IsSiteCollectionAdmin $true |Out-Null

#Get all site collection admins and puts them in array
    $SPOAccessArray = Get-SPOUser -Site $url | where {$_.IsSiteAdmin}

#Remove admin account from array to not skew results
    $data = $SPOAccessArray | ?{$_.LoginName -ne $AdminAccount}

#Remove admin account from all site collections
    Set-SPOUser -Site $url -LoginName $AdminAccount -IsSiteCollectionAdmin $false |Out-Null -ErrorAction SilentlyContinue

#Export results
    $data | select DisplayName ,LoginName, Groups, @{Name='URL';Expression={[string]$url}} | Export-Csv -path "C:\Temp\SPO_OD_AccessReview.csv" -append

}