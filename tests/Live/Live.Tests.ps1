<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Live.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Live read-only tests against the public TCGdex API

.DESCRIPTION
    Live tests that send a small number of real GET requests to the public TCGdex API

    The TCGdex API does not use an API key, the tests only run when the TCGDEX_LIVE environment
    variable is set to 1 (or TCGDEX_BASE_URI is set) and the Live tag is included:

        $env:TCGDEX_LIVE = '1'
        .\build\Invoke-PesterTests.ps1 -Version 2.0.0 -BuildTarget built -IncludeTag Live -ExcludeTag Online

    Only GET requests are sent (the module is read-only), about a dozen requests in total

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
    $PesterTestName     = (Get-Item -Path $PSCommandPath).Name
    $LiveConfigured     = [bool]($env:TCGDEX_LIVE -eq '1' -or $env:TCGDEX_BASE_URI)
}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    if ($env:TCGDEX_LIVE -eq '1' -or $env:TCGDEX_BASE_URI) {
        Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -KeepEnvironment
        Clear-TCGdexCache -Confirm:$false
    }

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the live read-only functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('Live') -Skip:(-not $LiveConfigured) {

    Context "Cards" {

        It "Get-TCGdexCard gets a card by its global ID & caches the response" {
            $Card = Get-TCGdexCard -CardId 'swsh3-136'
            $Card.id | Should -Be 'swsh3-136'
            $Card.name | Should -Not -BeNullOrEmpty
            @(Get-TCGdexCachedResponse).Uri | Should -Contain ((Get-TCGdexBaseURI -AndLanguage) + '/cards/swsh3-136')
        }

        It "Get-TCGdexCard gets a card by its set & local ID in another language" {
            $Card = Get-TCGdexCard -SetId 'swsh3' -LocalId '136' -Language 'fr'
            $Card.id | Should -Be 'swsh3-136'
            $Card.localId | Should -Be '136'
        }

        It "Get-TCGdexCard filters, sorts, & pages the cards" {
            $Cards = @(Get-TCGdexCard -Filters @{ name = 'eq:Furret' } -SortField 'id' -SortOrder 'ASC' -ItemsPerPage 3)
            $Cards.Count | Should -BeGreaterThan 0
            $Cards.Count | Should -BeLessOrEqual 3
            $Cards.name | Select-Object -Unique | Should -Be 'Furret'
        }

        It "Get-TCGdexCard throws a 404 error for a card that does not exist" {
            { Get-TCGdexCard -CardId 'celerium-does-not-exist' -NoCache -WarningAction SilentlyContinue } | Should -Throw '*404*'
        }

    }

    Context "Sets, series, & filters" {

        It "Get-TCGdexSet gets a set" {
            $Set = Get-TCGdexSet -SetId 'swsh3'
            $Set.id | Should -Be 'swsh3'
            @($Set.cards).Count | Should -BeGreaterThan 0
        }

        It "Get-TCGdexSeries -AllResults returns every series by requesting every page" {
            $Series = @(Get-TCGdexSeries -AllResults -ItemsPerPage 10)
            $Series.Count | Should -BeGreaterThan 10
            @($Series.id | Select-Object -Unique).Count | Should -Be $Series.Count
        }

        It "Get-TCGdexCategory lists the categories" {
            @(Get-TCGdexCategory) | Should -Contain 'Pokemon'
        }

        It "Get-TCGdexEnergyType returns the cards of an energy type" {
            $Result = Get-TCGdexEnergyType -EnergyType 'Normal'
            $Result.name | Should -Not -BeNullOrEmpty
            @($Result.cards).Count | Should -BeGreaterThan 0
        }

    }

}
