<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Export-TCGdexModuleSettings.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the module settings functions

.DESCRIPTION
    Pester tests for the Export, Get, Import, & Remove-TCGdexModuleSettings functions

    Every test uses a configuration folder in the Pester TestDrive, the configuration of the
    current user is never touched

.PARAMETER ModuleName
    The name of the local module to import

.PARAMETER Version
    The version of the local module to import

.PARAMETER BuildTarget
    Which version of the module to run tests against

    Allowed values:
        'built', 'notBuilt'

.LINK
    https://celerium.org

#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.0.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [string]$ModuleName = 'Celerium.TCGdex',

    [Parameter(Mandatory=$true)]
    [ValidateNotNullOrEmpty()]
    [string]$Version,

    [Parameter(Mandatory=$true)]
    [ValidateSet('built','notBuilt')]
    [string]$BuildTarget
)

BeforeDiscovery {
    $PesterTestName = (Get-Item -Path $PSCommandPath).Name
}

BeforeAll {
    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    $SavedEnvironment = @{}
    foreach ($Name in 'TCGDEX_BASE_URI', 'TCGDEX_LANGUAGE') { $SavedEnvironment[$Name] = [Environment]::GetEnvironmentVariable($Name) }
}

AfterAll {
    foreach ($Name in $SavedEnvironment.Keys) { [Environment]::SetEnvironmentVariable($Name, $SavedEnvironment[$Name]) }
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the module settings functions with [ $PesterTestName ]" -Tag @('moduleSettings') {

    BeforeEach {
        foreach ($Name in 'TCGDEX_BASE_URI', 'TCGDEX_LANGUAGE') { [Environment]::SetEnvironmentVariable($Name, $null) }
        $ConfigPath = Join-Path -Path $TestDrive -ChildPath "Celerium.TCGdex_$([guid]::NewGuid().ToString('N'))"
        Add-TCGdexBaseURI
        Add-TCGdexLanguage
    }

    AfterEach {
        foreach ($Name in 'TCGDEX_BASE_URI', 'TCGDEX_LANGUAGE') { [Environment]::SetEnvironmentVariable($Name, $null) }
        Add-TCGdexBaseURI
        Add-TCGdexLanguage
    }

    It "Exports the base uri, language, & JSON depth" {
        Add-TCGdexBaseURI -BaseURI 'https://proxy.example.org/v2' -Language 'fr'
        Export-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath

        $Config = Get-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath
        $Config.TCGdexModuleBaseUri | Should -Be 'https://proxy.example.org/v2'
        $Config.TCGdexModuleLanguage | Should -Be 'fr'
        $Config.TCGdexModuleJSONConversionDepth | Should -Be '100'
    }

    It "Accepts the 1.x -ConfigPath & -ConfigFile parameter names" {
        Export-TCGdexModuleSettings -ConfigPath $ConfigPath -ConfigFile 'custom.psd1'
        (Join-Path -Path $ConfigPath -ChildPath 'custom.psd1') | Should -Exist
    }

    It "Throws when the base uri is not set" {
        Remove-TCGdexBaseURI -Confirm:$false
        { Export-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath } | Should -Throw '*TCGdexModuleBaseUri*'
        $ConfigPath | Should -Not -Exist
    }

    It "Imports the exported settings" {
        Add-TCGdexBaseURI -BaseURI 'https://proxy.example.org/v2' -Language 'ja'
        Export-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath
        Add-TCGdexBaseURI
        Add-TCGdexLanguage

        Import-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath

        Get-TCGdexBaseURI | Should -Be 'https://proxy.example.org/v2'
        Get-TCGdexLanguage | Should -Be 'ja'
    }

    It "Uses the defaults when there is no configuration file" {
        Add-TCGdexBaseURI -BaseURI 'https://proxy.example.org/v2' -Language 'ja'
        Import-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath
        Get-TCGdexBaseURI | Should -Be 'https://api.tcgdex.net/v2'
        Get-TCGdexLanguage | Should -Be 'en'
        $TCGdexModuleUserAgent | Should -Match '^Celerium.TCGdex/'
    }

    It "Prefers the TCGDEX_BASE_URI & TCGDEX_LANGUAGE environment variables" {
        Export-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath
        [Environment]::SetEnvironmentVariable('TCGDEX_BASE_URI', 'https://env.example.org/v2')
        [Environment]::SetEnvironmentVariable('TCGDEX_LANGUAGE', 'de-not-valid')

        Import-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath -WarningVariable Warnings -WarningAction SilentlyContinue

        Get-TCGdexBaseURI | Should -Be 'https://env.example.org/v2'
        Get-TCGdexLanguage | Should -Be 'en'
        ($Warnings -join ' ') | Should -Match 'TCGDEX_LANGUAGE'

        [Environment]::SetEnvironmentVariable('TCGDEX_LANGUAGE', 'ko')
        Import-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath
        Get-TCGdexLanguage | Should -Be 'ko'
    }

    It "Removes the configuration folder & the variables" {
        Export-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath
        Remove-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath -AndVariables > $null
        $ConfigPath | Should -Not -Exist
        Get-TCGdexBaseURI -WarningAction SilentlyContinue | Should -BeNullOrEmpty
    }

    It "Keeps the configuration folder with -WhatIf" {
        Export-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath
        Remove-TCGdexModuleSettings -TCGdexConfigPath $ConfigPath -AndVariables -WhatIf > $null
        $ConfigPath | Should -Exist
        Get-TCGdexBaseURI | Should -Be 'https://api.tcgdex.net/v2'
    }

    It "Does not remove the folder or call the variable removal functions with -WhatIf & -AndVariables" {
        $WhatIfPath = Join-Path -Path $TestDrive -ChildPath 'WhatIfSettings'
        New-Item -Path $WhatIfPath -ItemType Directory -Force > $null
        Mock Remove-TCGdexBaseURI -ModuleName $ModuleName { }

        Remove-TCGdexModuleSettings -TCGdexConfigPath $WhatIfPath -AndVariables -WhatIf *> $null

        $WhatIfPath | Should -Exist
        Should -Invoke Remove-TCGdexBaseURI -ModuleName $ModuleName -Times 0 -Exactly
    }

    It "Removes the folder & calls the variable removal functions with -AndVariables" {
        $RemovePath = Join-Path -Path $TestDrive -ChildPath 'RemoveSettings'
        New-Item -Path $RemovePath -ItemType Directory -Force > $null
        Mock Remove-TCGdexBaseURI -ModuleName $ModuleName { }

        Remove-TCGdexModuleSettings -TCGdexConfigPath $RemovePath -AndVariables | Out-Null

        $RemovePath | Should -Not -Exist
        Should -Invoke Remove-TCGdexBaseURI -ModuleName $ModuleName -Times 1 -Exactly
    }

}
