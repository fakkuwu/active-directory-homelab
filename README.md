# Active Directory account lifecycle lab

Jordan Rivera joins IT and receives a home directory and two security groups. A separate test takes Robin Quartz through both onboarding and offboarding. PowerShell handles both changes from CSV files inside a private Hyper-V network.

**Demonstration only.** This repository uses fictional identities and evaluation guests. It contains no VM images, live credentials or production data.

[Watch or download the captioned walkthrough (MP4)](media/demo.mp4) · [Onboarding](src/Invoke-Onboarding.ps1) · [Offboarding](src/Invoke-Offboarding.ps1)

![Jordan Rivera onboarding run from the DC01 transcript](media/onboarding.png)

## Lab topology

~~~text
Windows 11 Pro host                         Manual start and save
  └── ADLab private switch                  No external gateway
      ├── DC01  192.168.50.10               Server 2022 / AD DS / DNS / Home$
      └── WS01  192.168.50.20               Windows 11 Enterprise / DNS → DC01
~~~

The host stays outside lab.local. DC01 has two virtual processors, 4 GB of RAM and a 64 GB disk. WS01 has two virtual processors, 6 GB of RAM, an 80 GB disk and a virtual TPM. The workstation’s secure channel returned True. The Workstations OU contains WS01.

## What the run proved

| Stage | Observed result |
| --- | --- |
| Preview | One CSV row evaluated, zero accounts created |
| Onboarding | jrivera enabled in IT, with SG-IT and SG-AllStaff |
| First sign-in policy | pwdLastSet was zero before sign-in |
| Home folder | H: assigned to \\DC01\Home$\jrivera |
| Workstation | WS01 located DC01 and passed the secure-channel test. Interactive sign-in and H: access remain unverified. |
| Offboarding (rquartz) | Account disabled, password reset, both direct groups removed and account moved to Disabled Users |

![WS01 domain connection from the lab transcript](media/workstation.png)

![Final account state from the offboarding transcript](media/offboarding.png)

The 2:24 walkthrough uses edited excerpts from live lab runs. The report screenshots omit machine identifiers and unrelated transcript details. The video is silent and includes on-screen explanations.

## Reproduce the exercise

Use Windows PowerShell 5.1 on DC01 with administrative rights in this disposable lab. The Active Directory module, a working lab.local forest, DNS and the LAB NetBIOS name are prerequisites. The private lab uses the domain controller for file storage to keep the demonstration small.

1. For a new lab, install both guest operating systems, configure the addresses above, promote DC01 and join WS01. Copy src and data into C:\ADLab on DC01.
2. On a fresh DC01, preview and run the initialization script once. It builds the OU tree, groups and share. Skip this step on an initialized domain.
3. Preview the one-row sample. Run it again without the preview switch and enter a unique temporary password at the prompt.

~~~powershell
Set-Location C:\ADLab
.\src\Initialize-Lab.ps1 -WhatIf
.\src\Initialize-Lab.ps1
.\src\Invoke-Onboarding.ps1 -CsvPath .\data\demo.csv -WhatIf
.\src\Invoke-Onboarding.ps1 -CsvPath .\data\demo.csv
Get-ADUser jrivera -Properties MemberOf, HomeDrive, HomeDirectory, pwdLastSet
~~~

4. On WS01, use Other user to sign in as LAB\jrivera. Change the temporary password, check This PC for H: and sign out. Verify the leavers CSV matches the actual account before continuing.

~~~powershell
.\src\Invoke-Offboarding.ps1 -CsvPath .\data\leavers.csv -WhatIf
.\src\Invoke-Offboarding.ps1 -CsvPath .\data\leavers.csv
Get-ADUser jrivera -Properties MemberOf | Format-List Enabled, DistinguishedName, MemberOf
~~~

**Repeat runs** append a number to an occupied username. The disabled account still owns the original name. Update the username in the verification commands and leavers file accordingly. The four-row [sample roster](data/new-hires.csv) exercises all departments. Manager accepts the username of an existing account.

## Design decisions and limits

- Department OUs organize users. Global security groups represent staff and department membership. The scripts restrict changes to lab.local and check the user OU before offboarding.
- Onboarding starts with a disabled user and verifies the password-change flag before enabling it. A failed row can leave partial changes. Review the logs and directory before retrying.
- Home folders grant Modify to the individual account. Offboarding retains the folder and primary group. Disabling an account does not terminate existing sessions or revoke every cached ticket.
- Logs remain local. Passwords are prompted for or randomized. Review verbose errors before sharing any transcript.
- For a larger environment, use delegated permissions, a separate file server, immutable HR identifiers, automated tests and an approved folder-retention policy.

## Host controls

On the original host, **Start Lab.cmd** resumes both guests and opens their consoles. **Save Lab.cmd** saves their state and releases guest RAM. Closing a console leaves its guest running. Both VMs have automatic startup disabled.

New-Lab.ps1 is a one-time provisioning example specific to the original workspace. It expects evaluation images named DC01.iso and WS01.iso in ../../work with the exact sizes checked in the script. Adapt the paths and verify your own media before use. It only provisions empty VMs. Installation, licensing, activation and domain configuration are separate steps.

