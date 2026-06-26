##
$tenant = "triplepoint.onmicrosoft.com"
## SharePoint site of the directory you want to pull permissions from
$SiteUrl = "https://triplepoint.sharepoint.com/sites/triplepoint-everyone"
## Name of library/directory containing the files
$ListName = "Documents"
## AppID of PnP.PowerShell Entra app
$AppID = "b08e62a0-2a0c-49ca-9df7-d78fb7f97c67"
## Path to certificate saved locally that contains the app thumbprint & private key
$CertPath = "C:\Users\JasonPalmer\pnp.powershell.pfx"
## Where to save the .csv report at the end
$ReportOutput = "C:\Temp\TP-Everyone-Permissions.csv"


## Connect to PnP using certificate. Client secret auth is legacy and not supported for Graph API calls.
Connect-PnPOnline -Url $SiteUrl -ClientId $AppID -Tenant $tenant -CertificatePath $CertPath
## Array for use later
$Results = @()
## Start counter for use later
$Global:Counter = 0

## Pulls all items in the directory, both folders & files
$ListItems = Get-PnPListItem -List $ListName -PageSize 2000
$ItemCount = $ListItems.Count

## For each item found run through this loop
foreach ($Item in $ListItems) {
    ## Progress bar that updates along with the global counter
    Write-Progress -PercentComplete ($global:Counter / ($ItemCount) * 100) -Activity "Getting Shared Links from '$($Item.FieldValues["FileRef"])'" -Status "Processing Items $global:Counter to $($ItemCount)";

    ## Get all sharelink details of the item
    $Shares = Get-PnPFileSharingLink -Identity $Item

    ## If a Sharelink exists, store info into reports array
    if ($Shares) {
        ## Run through loop for each sharelink found
        foreach ($Share in $Shares) {
            $Results += New-Object PSObject -property $([ordered]@{ 
            Name  = $Item.FieldValues["FileLeafRef"]            
            RelativeURL = $Item.FieldValues["FileRef"]
            FileType = $Item.FieldValues["File_x0020_Type"]
            ShareLink  = $Share.Link.WebUrl
            ShareLinkAccess  =  ($Share.Roles -join "; ")
            Expiration = $Share.ExpirationDateTime
            ExistingGroupAccess = ($Share.GrantedToIdentitiesV2.Group.DisplayName -join "; ")
            ExistingUserAccess = ($Share.GrantedToIdentitiesV2.User.Email -join "; ")
            })
        } 
    }
    ## Add 1 to counter
    $Global:Counter++
}
$Results | Export-Csv $ReportOutput -NoTypeInformation
Write-host -f Green "Sharing links report generated successfully"
