## SharePoint site of the directory you want to pull permissions from
$SiteUrl = "https://triplepoint.sharepoint.com/sites/triplepoint-everyone"
## Where to save the .csv report at the end
$ReportOutput = "C:\Temp\TP-Everyone-Permissions.csv"
## Name of library containing the files
$ListName = "Documents"
## AppID of PnP.PowerShell Entra app
$AppID = "b08e62a0-2a0c-49ca-9df7-d78fb7f97c67"
## 
$tenant = "triplepoint.onmicrosoft.com"

## Connect to PnP
Connect-PnPOnline -Url $SiteUrl -ClientId $AppID -Tenant $tenant -CertificatePath "C:\Users\JasonPalmer\pnp.powershell.pfx"
$Contxt = Get-PnPContext
$Results = @()
$Global:Counter = 0

<#
get-pnplistitem -list $listname | Select-Object id,@{label="Filename";expression={$_.FieldValues.FileLeafRef}} 
#> 
$ListItems = Get-PnPListItem -List $ListName -PageSize 2000
$ItemCount = $ListItems.Count

foreach ($Item in $ListItems)   {
    
    Write-Progress -PercentComplete ($global:Counter / ($ItemCount) * 100) -Activity "Getting Shared Links from '$($Item.FieldValues["FileRef"])'" -Status "Processing Items $global:Counter to $($ItemCount)";

    $HasUniquePermissions = Get-PnPListItemPermission -list $listname -Identity $Item.Id
    if ($HasUniquePermissions.HasUniqueRoleAssignments) {
        $SharingInfo = [Microsoft.SharePoint.Client.ObjectSharingInformation]::GetObjectSharingInformation($Contxt, $Item, $false, $false, $false, $true, $true, $true, $true)
        $Contxt.Load($SharingInfo)
        $Contxt.ExecuteQuery()

        foreach ($ShareLink in $SharingInfo.SharingLinks) {
            if ($ShareLink.Url) {
                if ($ShareLink.IsEditLink) {
                    $AccessType = "Edit"
                } elseif ($ShareLink.IsReviewLink) {
                    $AccessType = "Review"
                } else {
                    $AccessType = "ViewOnly"
                }

                $userCell = ""
                $groupCell = ""

                $GroupedPermissions = $HasUniquePermissions.Permissions | Group-Object -Property PrincipalType
                foreach ($Group in $GroupedPermissions) {
                    $FormatLines = foreach ($Perm in $group.Group) {
                        "Principal: $($perm.PrincipalName)"
                    }
                    $MergedText = $FormatLines -join [Environment]::NewLine
                    if ($group.Name -eq "User") {
                        $userCell = $MergedText
                    } else {
                        $groupCell = $MergedText
                    }
                }
                $Results += New-Object PSObject -property $([ordered]@{ 
                Name  = $Item.FieldValues["FileLeafRef"]            
                RelativeURL = $Item.FieldValues["FileRef"]
                FileType = $Item.FieldValues["File_x0020_Type"]
                ShareLink  = $ShareLink.Url
                ShareLinkAccess  =  $AccessType
                ShareLinkType  = $ShareLink.LinkKind
                AllowsAnonymousAccess  = $ShareLink.AllowsAnonymousAccess
                IsActive  = $ShareLink.IsActive
                Expiration = $ShareLink.Expiration
                SharedWithGuest = $Sharelink.IsSharedWithGuest
                ExistingGroupAccess = $groupCell
                ExistingUserAccess = $userCell
                }) 
            }
        }
    }
    $Global:Counter++
}
$Results | Export-Csv $ReportOutput -NoTypeInformation
Write-host -f Green "Sharing links report generated successfully"
