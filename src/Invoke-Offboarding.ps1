[CmdletBinding(SupportsShouldProcess)]
param([Parameter(Mandatory,ParameterSetName='File')][string]$CsvPath,
      [Parameter(Mandatory,ParameterSetName='Names')][string[]]$SamAccountName)
. "$PSScriptRoot\Common.ps1"
if ($CsvPath) { $SamAccountName=(Import-Csv -LiteralPath $CsvPath).SamAccountName }
foreach ($sam in $SamAccountName) {
    try {
        if ($sam -notmatch '^[a-z0-9-]{1,20}$') { throw 'Invalid username' }
        $u=Get-ADUser -Identity $sam -Properties MemberOf,adminCount
        if ($u.adminCount -eq 1 -or !$u.DistinguishedName.EndsWith(",$users",[StringComparison]::OrdinalIgnoreCase)) { throw 'Outside lab user scope or protected' }
        if (!$PSCmdlet.ShouldProcess($sam,'Disable, reset password, remove direct memberships and move to Disabled Users')) { $planned++; continue }
        Disable-ADAccount -Identity $u
        $bytes=New-Object byte[] 36
        $rng=[Security.Cryptography.RandomNumberGenerator]::Create()
        try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
        Set-ADAccountPassword -Identity $u -Reset -NewPassword (ConvertTo-SecureString ([Convert]::ToBase64String($bytes)+'!7aZ') -AsPlainText -Force)
        foreach ($g in $u.MemberOf) { Remove-ADGroupMember -Identity $g -Members $u -Confirm:$false }
        Set-ADUser -Identity $u -Description "Disabled $(Get-Date -Format yyyy-MM-dd)"
        Move-ADObject -Identity $u.DistinguishedName -TargetPath "OU=Disabled Users,$root"
        Write-LabLog "Disabled $sam. Removed $($u.MemberOf -join ', ')"
        $ok++
    } catch { $failed++; Write-LabLog "Failed $sam $_" }
}
"Offboarded $ok | Failed $failed | Previewed or skipped $planned"
