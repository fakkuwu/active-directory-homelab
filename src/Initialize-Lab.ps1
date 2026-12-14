[CmdletBinding(SupportsShouldProcess)]
param()
. "$PSScriptRoot\Common.ps1"
if ($env:COMPUTERNAME -ne 'DC01') { throw 'Run on DC01 only' }
function Add-LabOU($name,$parent) {
    if (!(Get-ADOrganizationalUnit -Filter "Name -eq '$name'" -SearchBase $parent -SearchScope OneLevel)) {
        New-ADOrganizationalUnit -Name $name -Path $parent
    }
}
if (!$PSCmdlet.ShouldProcess('DC01','Create LAB OUs, groups and Home$ share and move WS01')) { return }
$ws=Get-ADComputer -Filter "Name -eq 'WS01'"
Add-LabOU LAB 'DC=lab,DC=local'
foreach ($item in 'Users','Groups','Workstations','Servers','Service Accounts','Disabled Users') { Add-LabOU $item $root }
foreach ($item in 'IT','HR','Finance','Sales') { Add-LabOU $item $users }
foreach ($item in 'IT','HR','Finance','Sales','AllStaff','VPN-Users') {
    $group="SG-$item"
    if (!(Get-ADGroup -Filter "Name -eq '$group'" -SearchBase "OU=Groups,$root")) {
        New-ADGroup -Name $group -GroupScope Global -GroupCategory Security -Path "OU=Groups,$root"
    }
}
if ($ws -and $ws.DistinguishedName -ne "CN=WS01,OU=Workstations,$root") { Move-ADObject -Identity $ws.DistinguishedName -TargetPath "OU=Workstations,$root" }
$path='C:\Shares\Home'
if ((Test-Path $path) -or (Get-SmbShare -Name 'Home$' -ErrorAction SilentlyContinue)) { throw 'Existing home directory or share left unchanged. Check permissions manually.' }
New-Item -ItemType Directory -Path $path | Out-Null
icacls.exe $path /inheritance:r /grant 'LAB\Domain Admins:(OI)(CI)F' 'SYSTEM:(OI)(CI)F' 'LAB\Domain Users:RX'
if ($LASTEXITCODE) { throw 'ACL setup failed' }
New-SmbShare -Name 'Home$' -Path $path -FullAccess 'LAB\Domain Admins' -ChangeAccess 'LAB\Domain Users' -FolderEnumerationMode AccessBased

