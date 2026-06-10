Import-Module ExchangeOnlineManagement

Connect-ExchangeOnline

$Userrequiringaccess = Read-Host "Enter email of user getting access"
$Accessright = "Editor"

$Mailboxes = Get-mailbox
$Userrequiringaccess = get-mailbox $Userrequiringaccess
foreach ($mailbox in $Mailboxes) {
      add-MailboxFolderPermission "$($mailbox.primarysmtpaddress):\calendar" -User $userRequiringAccess.PrimarySmtpAddress -AccessRights $Accessright -erroraction SilentlyContinue
      }

Write-Host "Press any key to continue..."
$Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

    
