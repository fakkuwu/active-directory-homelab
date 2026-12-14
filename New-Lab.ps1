#Requires -RunAsAdministrator
#Requires -Modules Hyper-V
$ErrorActionPreference='Stop'
$media=Join-Path $PSScriptRoot '..\..\work'
$specs=@(
    @{Name='DC01'; RAM=4GB; Disk=64GB; Bytes=5044094976}
    @{Name='WS01'; RAM=6GB; Disk=80GB; Bytes=8225329152}
)
if ((Get-Service vmms).Status -ne 'Running') { throw 'Restart Windows and check Hyper-V.' }
$base=Join-Path (Get-VMHost).VirtualHardDiskPath 'ADLab'
foreach ($s in $specs) {
    $n=$s.Name
    if ((Get-Item "$media\$n.iso").Length -ne $s.Bytes) { throw "Incomplete ISO for $n" }
    if ((Get-VM -Name $n -ErrorAction SilentlyContinue) -or (Test-Path "$base\$n.vhdx")) { throw "$n already exists" }
}
if (Get-VMSwitch -Name ADLab -ErrorAction SilentlyContinue) { throw 'ADLab switch already exists' }
New-Item -ItemType Directory -Force $base | Out-Null
New-VMSwitch -Name ADLab -SwitchType Private | Out-Null
foreach ($s in $specs) {
    $n=$s.Name
    New-VM -Name $n -Generation 2 -MemoryStartupBytes $s.RAM -NewVHDPath "$base\$n.vhdx" -NewVHDSizeBytes $s.Disk -SwitchName ADLab | Out-Null
    Set-VM -Name $n -ProcessorCount 2 -AutomaticStartAction Nothing -AutomaticStopAction Save -AutomaticCheckpointsEnabled $false
    if ($n -eq 'WS01') {
        Set-VMKeyProtector -VMName $n -NewLocalKeyProtector
        Enable-VMTPM -VMName $n
    }
    $dvd=Add-VMDvdDrive -VMName $n -Path (Resolve-Path "$media\$n.iso").Path -PassThru
    Set-VMFirmware -VMName $n -FirstBootDevice $dvd -EnableSecureBoot On
}
Get-VM DC01,WS01 | Format-Table Name,State,AutomaticStartAction,AutomaticStartDelay,AutomaticStopAction

