<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Add-TCGdexLanguage.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the language functions

.DESCRIPTION
    Pester tests for the Add-TCGdexLanguage, Get-TCGdexLanguage, & Get-TCGdexAvailableLanguages functions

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

    $SpecPath   = Get-TestSpecPath
    $Spec       = Get-Content -Path $SpecPath -Raw | ConvertFrom-Json
    $SpecLanguages = @(@($Spec.servers)[0].variables.lang.enum)
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the language functions with [ $PesterTestName ]" -Tag @('language') {

    AfterEach {
        Add-TCGdexLanguage
    }

    It "Uses English (en) by default" {
        Get-TCGdexLanguage | Should -Be 'en'
    }

    It "Lists the languages of the OpenAPI spec" {
        $Languages = @(Get-TCGdexAvailableLanguages)
        $Languages | Should -Be $SpecLanguages
        $Languages | Should -Contain 'es-mx'
        $Languages | Should -Contain 'zh-tw'
    }

    It "Uses the same fallback languages as the spec while the module is imported" {
        # The fallback list is used before the public functions are loaded & must match the spec
        $Definition = (Get-Command -Name Get-TCGdexAvailableLanguages -Module $ModuleName).Definition
        $Fallback = [regex]::Match($Definition, '\$DefaultLanguages\s*=\s*@\(([^)]*)\)').Groups[1].Value -split ',' | ForEach-Object { $_.Trim().Trim("'") }
        @($Fallback) | Should -Be $SpecLanguages
    }

    It "Sets the language & accepts the 1.x Set-TCGdexLanguage alias" {
        Add-TCGdexLanguage -Language 'ja'
        Get-TCGdexLanguage | Should -Be 'ja'
        Set-TCGdexLanguage -Language 'pt-br'
        Get-TCGdexLanguage | Should -Be 'pt-br'
    }

    It "Uses the casing of the spec" {
        Add-TCGdexLanguage -Language 'ZH-CN'
        Get-TCGdexLanguage | Should -Be 'zh-cn'
    }

    It "Rejects a language that TCGdex does not support" {
        Add-TCGdexLanguage -Language 'fr'
        { Add-TCGdexLanguage -Language 'xx' } | Should -Throw '*not valid*'
        Get-TCGdexLanguage | Should -Be 'fr'
    }

}
