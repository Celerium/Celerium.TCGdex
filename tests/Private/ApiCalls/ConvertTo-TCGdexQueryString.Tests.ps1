<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: ConvertTo-TCGdexQueryString.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the query string & uri parameter helper functions

.DESCRIPTION
    Pester tests for the ConvertTo-TCGdexQueryString & Get-TCGdexUriParameter functions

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

Describe "Testing the query string helpers with [ $PesterTestName ]" -Tag @('apiCalls') {

    Context "[ ConvertTo-TCGdexQueryString ]" {

        It "Returns an empty string without parameters" {
            ConvertTo-TCGdexQueryString | Should -Be ''
            ConvertTo-TCGdexQueryString -UriFilter @{} | Should -Be ''
        }

        It "Sorts & encodes the keys & values" {
            ConvertTo-TCGdexQueryString -UriFilter @{ 'sort:field' = 'name'; name = 'eq:Mr. Mime' } | Should -Be 'name=eq%3AMr.%20Mime&sort%3Afield=name'
        }

        It "Joins an array with a pipe" {
            ConvertTo-TCGdexQueryString -UriFilter @{ types = 'Fire', 'Water' } | Should -Be 'types=Fire%7CWater'
        }

        It "Skips null values & empty arrays" {
            ConvertTo-TCGdexQueryString -UriFilter @{ a = $null; b = @(); c = 1 } | Should -Be 'c=1'
        }

        It "Converts booleans, numbers, & dates without the culture" {
            $Date = [datetime]::new(2025, 1, 2, 3, 4, 5, [System.DateTimeKind]::Utc)
            ConvertTo-TCGdexQueryString -UriFilter @{ a = $true; b = 1.5; c = $Date } | Should -Be 'a=true&b=1.5&c=2025-01-02T03%3A04%3A05.000Z'
        }

    }

    Context "[ Get-TCGdexUriParameter ]" {

        It "Removes the common, module, & excluded parameters" {
            $Bound = @{ Verbose = $true; AllResults = $true; Language = 'fr'; NoCache = $true; SetId = 'x'; SortField = 'name' }
            $Result = Get-TCGdexUriParameter -BoundParameter $Bound -Exclude 'SetId'
            @($Result.Keys) | Should -Be @('sortField')
        }

        It "Uses the API names of the name map" {
            $Result = Get-TCGdexUriParameter -BoundParameter @{ Page = 2; ItemsPerPage = 5 } -NameMap @{ Page = 'pagination:page'; ItemsPerPage = 'pagination:itemsPerPage' }
            $Result['pagination:page'] | Should -Be 2
            $Result['pagination:itemsPerPage'] | Should -Be 5
            $Result.Count | Should -Be 2
        }

    }

}
