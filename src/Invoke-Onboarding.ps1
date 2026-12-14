[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory)][string]$CsvPath)
. "$PSScriptRoot\Common.ps1"
$reserved=@{}
foreach ($row in Import-Csv -LiteralPath $CsvPath) {
    $sam='unassigned'
    try {
        $dept=$row.Department
        if ($dept -notin 'HR','IT','Sales','Finance' -or $row.FirstName -notmatch '^[a-zA-Z-]+$' -or $row.LastName -notmatch '^[a-zA-Z-]+$') { throw 'Invalid department or name' }
        $stem=($row.FirstName.Substring(0,1)+$row.LastName).ToLowerInvariant()
        $i=1
        do {
            $suffix=if ($i -eq 1) { '' } else { "$i" }
            $sam=$stem.Substring(0,[Math]::Min($stem.Length,20-$suffix.Length))+$suffix
            $i++
        } while ($reserved[$sam] -or (Get-ADObject -Filter "SamAccountName -eq '$sam'") -or (Test-Path -LiteralPath "$homeRoot\$sam"))
        $reserved[$sam]=$true
        $name="$($row.FirstName) $($row.LastName)"
        $p=@{Name="$name ($sam)"; DisplayName=$name; GivenName=$row.FirstName; Surname=$row.LastName
             Department=$dept; Title=$row.Title; SamAccountName=$sam; UserPrincipalName="$sam@lab.local"
             Path="OU=$dept,$users"; HomeDrive='H:'; HomeDirectory="$homeRoot\$sam"; Enabled=$false; ChangePasswordAtLogon=$true}
        if ($row.Manager) { $p.Manager=(Get-ADUser -Identity $row.Manager).DistinguishedName }
        if (!$PSCmdlet.ShouldProcess($sam,"Create $name in $dept with H: and staff groups")) { $planned++; continue }
        $p.AccountPassword=Read-Host "Unique temporary password for $sam" -AsSecureString
        $account=New-ADUser @p -PassThru
        foreach ($group in "SG-$dept",'SG-AllStaff') { Add-ADGroupMember -Identity "CN=$group,OU=Groups,$root" -Members $account }
        $folder=New-Item -ItemType Directory -Path $p.HomeDirectory
        $acl=Get-Acl $folder.FullName
        $acl.AddAccessRule([System.Security.AccessControl.FileSystemAccessRule]::new($account.SID,'Modify','ContainerInherit,ObjectInherit','None','Allow'))
        Set-Acl $folder.FullName $acl
        Set-ADUser -Identity $account -ChangePasswordAtLogon $true
        if ((Get-ADUser $account -Properties pwdLastSet).pwdLastSet -ne 0) { throw 'Password change flag missing' }
        Enable-ADAccount -Identity $account
        Write-LabLog "Created $sam in $dept"
        $ok++
    } catch { $failed++; Write-LabLog "Failed $sam $_" }
}
"Created $ok | Failed $failed | Previewed or skipped $planned"

