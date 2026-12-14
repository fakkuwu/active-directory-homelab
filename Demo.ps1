#Requires -RunAsAdministrator
[CmdletBinding()]
param([ValidateSet('Start','Save','Status')][string]$Action='Status')
$ErrorActionPreference='Stop'
foreach ($n in 'DC01','WS01') {
    $vm=Get-VM -Name $n
    $adapter=@(Get-VMNetworkAdapter -VMName $n)
    if ($adapter.Count -ne 1 -or $adapter[0].SwitchName -ne 'ADLab' -or $vm.AutomaticStartAction -ne 'Nothing') { throw "Check $n network and startup settings." }
}
if ($Action -eq 'Start') {
    foreach ($n in 'DC01','WS01') {
        if ((Get-VM $n).State -in 'Off','Saved') { Start-VM -Name $n }
        Start-Process vmconnect.exe -ArgumentList "localhost $n"
        if ($n -eq 'DC01') { Start-Sleep -Seconds 30 }
    }
}
if ($Action -eq 'Save') {
    foreach ($n in 'WS01','DC01') {
        if ((Get-VM $n).State -eq 'Running') { Save-VM -Name $n }
    }
}
Get-VM DC01,WS01 | Format-Table Name,State,MemoryAssigned,AutomaticStartAction
