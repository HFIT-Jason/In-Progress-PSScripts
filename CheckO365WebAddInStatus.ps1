

if (Get-module -ListAvailable -name ExchangeOnlineManagement) {
    Write-Host "ExchangeOnline Module installed & imported"
} else {
    Write-Host "ExchangeOnline module not installed and or imported"
    try {
        
        Write-Host "Attempting to Install Module..."
        Install-Module ExchangeOnlineManagement 
    } catch {
        $errormsg = $_.Exception.Message
        Write-Error $errormsg
        Exit 1
    }
    Write-Host "Module Installed"
    try {
        Write-Host "Attempting to Import Module..."
        Import-Module ExchangeOnlineManagement
    } catch {
        $errormsg = $_.Exception.Message
        Write-Error $errormsg
        Exit 1
    }
    Write-Host "Module Imported"
}

if (Get-Module -ListAvailable -Name O365CentralizedAddInDeployment) {
    Write-Host "O365CentralizedAddIn Module installed & Imported"
} else {
    Write-Host "O365CentralizedAddIn module not installed and or imported"
    try {
        Write-Host "Attempting to Install Module..."
        Install-Module -Name O365CentralizedAddInDeployment
    } catch {
        $errormsg = $_.Exception.Message
        Write-Error $errormsg
        Exit 1
    }
    Write-Host "Module installed"
    try {
        Write-Host "Attempting to Import Module..."
        Import-Module -Name O365CentralizedAddInDeployment        
    } catch {
        $errormsg = $_.Exception.Message
        Write-Error $errormsg
        Exit 1
    }
    Write-Host "Module Imported"
}

#Needed for Get-App command
Connect-ExchangeOnline

#Needed for detailed info of Web AddIns (Get-Get-OrganizationAddIn)
Connect-OrganizationAddInService

Start-sleep -Seconds 2

#Provides list of web addins and the IDs
Write-Host "Generating list of web addins"
Get-OrganizationAddIn

Read-Host -Prompt "Press enter to continue"

#Stores specified AppID for use later searches
$AddInID = Read-Host "Copy the ProductId of the AddIn to search for and enter below"

#Generic info relating to app, not user specific, so you can see what it is meant to do
Get-OrganizationAddIn -ProductId $AddInID | Format-List DisplayName,DefaultStateForUser,StatusCode,StoreStatusCode 

Write-Host "Generating CSV of all results... This might take a couple minutes..."
#Gets all mailboxes that are currently active
$Mailboxes = Get-Mailbox -ResultSize Unlimited -Filter "AccountDisabled -eq 'False'"

#Create array for outputs
$UserAppStatus = @()

foreach ($Mailbox in $Mailboxes) {

    #Get specific app info for each mailbox
    $AppStatusInfo = Get-app -Mailbox $Mailbox.PrimarySmtpAddress -Identity $AddInID -ErrorAction SilentlyContinue

    #Appened results from each loop into the array
    $UserAppStatus += [PSCustomObject]@{
        PrimarySmtpAddress = $mailbox.PrimarySmtpAddress
        IsValid = $AppStatusInfo.IsValid
        DisplayName = $AppStatusInfo.DisplayName
        AppVersion = $AppStatusInfo.AppVersion
        DefaultStateForUser = $AppStatusInfo.DefaultStateForUser
        Enabled = $AppStatusInfo.Enabled
    }
}
#Print out the array into a csv
$UserAppStatus | Export-Csv -Path "C:\Temp\O365WebAddInnStatusPerUser.csv" -NoTypeInformation

Write-host "CSV generated here (C:\Temp\O365WebAddInnStatusPerUser.csv)"
Read-host -Prompt "Press Enter to close session"
