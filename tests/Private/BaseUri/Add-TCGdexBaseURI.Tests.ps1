<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Add-TCGdexBaseURI.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the base URI functions

.DESCRIPTION
    Pester tests for the Add-TCGdexBaseURI, Get-TCGdexBaseURI, & Remove-TCGdexBaseURI functions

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
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the base URI functions with [ $PesterTestName ]" -Tag @('baseUri') {

    AfterEach {
        Add-TCGdexBaseURI
        Add-TCGdexLanguage
    }

    It "Sets the default base uri when the module is imported" {
        Get-TCGdexBaseURI | Should -Be 'https://api.tcgdex.net/v2'
        Get-TCGdexBaseURI -AndLanguage | Should -Be 'https://api.tcgdex.net/v2/en'
    }

    It "Uses the default base uri" {
        Add-TCGdexBaseURI -BaseURI 'https://proxy.example.org/v2'
        Add-TCGdexBaseURI
        Get-TCGdexBaseURI | Should -Be 'https://api.tcgdex.net/v2'
    }

    It "Removes a trailing slash & keeps the path" {
        Add-TCGdexBaseURI -BaseURI 'https://proxy.example.org/api/v2/'
        Get-TCGdexBaseURI | Should -Be 'https://proxy.example.org/api/v2'
    }

    It "Accepts the base uri from the pipeline & the 1.x Set-TCGdexBaseURI alias" {
        'https://proxy.example.org/v2' | Add-TCGdexBaseURI
        Get-TCGdexBaseURI | Should -Be 'https://proxy.example.org/v2'
        Set-TCGdexBaseURI -BaseURI 'https://other.example.org/v2'
        Get-TCGdexBaseURI | Should -Be 'https://other.example.org/v2'
    }

    It "Also sets the language with -Language" {
        Add-TCGdexBaseURI -Language 'es-mx'
        Get-TCGdexBaseURI -AndLanguage | Should -Be 'https://api.tcgdex.net/v2/es-mx'
        Get-TCGdexLanguage | Should -Be 'es-mx'
    }

    It "Moves the language of a 1.x style base uri to the module language" {
        Add-TCGdexBaseURI -BaseURI 'https://api.tcgdex.net/v2/fr'
        Get-TCGdexBaseURI | Should -Be 'https://api.tcgdex.net/v2'
        Get-TCGdexLanguage | Should -Be 'fr'
    }

    It "Rejects a base uri that is not an absolute https url" {
        { Add-TCGdexBaseURI -BaseURI 'http://api.tcgdex.net/v2' } | Should -Throw '*not valid*'
        { Add-TCGdexBaseURI -BaseURI 'api.tcgdex.net/v2' } | Should -Throw '*not valid*'
        Get-TCGdexBaseURI | Should -Be 'https://api.tcgdex.net/v2'
    }

    It "Rejects a language that TCGdex does not support" {
        { Add-TCGdexBaseURI -Language 'xx' } | Should -Throw '*not valid*'
    }

    It "Removes the base uri" {
        Remove-TCGdexBaseURI -Confirm:$false
        Get-TCGdexBaseURI -WarningAction SilentlyContinue | Should -BeNullOrEmpty
        Get-TCGdexBaseURI -WarningVariable Warnings -WarningAction SilentlyContinue
        $Warnings | Should -Not -BeNullOrEmpty
    }

}
