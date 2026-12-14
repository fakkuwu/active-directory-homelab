$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory
if ((Get-ADDomain).DNSRoot -ne 'lab.local') { throw 'Requires lab.local' }
$root='OU=LAB,DC=lab,DC=local'
$users="OU=Users,$root"
$homeRoot='\\DC01\Home$'
$ok=$failed=$planned=0
$log="$PSScriptRoot\..\logs\$(Get-Date -Format yyyyMMdd-HHmmss)-$PID.log"
function Write-LabLog($message) {
    Add-Content -LiteralPath $log -Value "$(Get-Date -Format s) $message"
    Write-Host $message
}
if (!$WhatIfPreference) { New-Item -ItemType Directory -Force (Split-Path $log) | Out-Null }
