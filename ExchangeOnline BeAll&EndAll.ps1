Function Get-InitialPath { 
    # Maybe convert to function to allow referring back to the start

    $Option = Read-host "Select an option from choices below
    (1): Give access to calendar
    (2): Convert mailbox to shared mailbox
    (3): Set Out of Office message
    (4): Exit
    "

    While ($Option -notin "1", "2", "3") {
        $Option = Read-host "Please select a valid option"  
    }
    $script:PathChoice = switch ($Option) { # Scopes the variable so the value can be used outside of the function. Determines what path to follow.
        1 { "1" }
        2 { "2" }
        3 { "3" }
        4 { "4" }
    }
}
Function Get-TypeOfAccess {        
    $AccessChoice = Read-host "Please select the type of access you wish to grant
    (1): Owner
    (2): Editor
    (3): Reviewer
    (4): View-Only
    "
        While ($AccessChoice -notin "1", "2", "3", "4") {
            $AccessChoice = Read-host "Please select a valid option"
        }
        $Script:TypeOfAccess =  Switch ($AccessChoice) {  # Scopes the variable so the value can be used outside of the function. Converts choice to string for later referencing
            1 { 'Owner' }
            2 { 'Editor' }
            3 { 'Reviewer' }
            4 { 'View-only' }
        }
} 

Get-InitialPath 

Switch ($PathChoice) {
    "1" {
        Write-host "You have selected option 1 - Give Access to calendar"

        $AccessToMailbox = Read-host "Please enter the name of the calendar you wish to give access to i.e. (Example@handsfree.com)"
        $GiveAccessTo = Read-Host "Please enter the name of the mailbox you wish to grant access"

            Get-TypeOfAccess

                Try { $Access = Get-MailboxFolderPermission -Identity "$($AccessToMailbox):\Calendar" -User $GiveAccessTo | Select-object AccessRights }
                     Catch { $NoPerms = $_.exception.message }

                        If ($NoPerms) { $NoPermsOption = Read-Host "User has no pre-existing permissions - Would you like to add them as $TypeOfAccess.? (Y/N)" 
                            If ($NoPermsOption -eq "Y")   {
                                Add-MailboxFolderpermission -identity "$($AccessToMailbox):\Calendar" -User $GiveAccessTo -AccessRights $TypeOfAccess
                            }   
                        }
                        Elseif ($Access.AccessRights -eq $TypeOfAccess) {
                            $CurrentAccess = $Access.AccessRights
                                Write-host "User already has $CurrentAccess permissions"
                        }
                        Elseif ($access.AccessRights -ne $TypeOfAccess) {
                            $CurrentAccess = $Access.AccessRights
                                $CurrentAccessUpdate = Read-Host "User has $CurrentAccess would you like to update their access to $TypeOfAccess (Y/N)"
                                    while ($CurrentAccessUpdate -ne "Y", "N") {
                                        $CurrentAccessUpdate = Read-Host "Please enter a valid option"                                       
                                    }
                                    switch ($CurrentAccessUpdate) {
                                        "Y" { 
                                            Set-MailboxFolderPermissions -Identity "$($AccessToMailbox):\Calendar" -User $GiveAccessTo -AccessRights $TypeOfAccess
                                                Write-Host "$GiveAccessTo now has $TypeOfAccess access to $AccessToMailbox's calendar"
                                        }
                                        "N" {
                                            Write-Host "Exiting...." # Look at how to return to start of script
                                        }
                                    }
                        }
    }
    "2"{
        

    }
    "3"{

    }
    "4"{

    }
}
                                     
                                 
            #Get-MailboxFolderPermission -Identity $AccessToMailbox:\Calendar | 
               

                # If yes proceed to Set-....
                # If no proceed to Add-....
                # Alternatively automate this part to check in background then proceed as needed. Maybe with a filter on the get command and assign it to a variable?

###################################################################

