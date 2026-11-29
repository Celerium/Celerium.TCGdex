<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-TCGdexCachedResponse.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the response cache functions

.DESCRIPTION
    Pester tests for the Get-TCGdexCachedResponse, Set-TCGdexCachedResponse, & Clear-TCGdexCache functions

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

Describe "Testing the response cache functions with [ $PesterTestName ]" -Tag @('apiCalls') {

    BeforeEach {
        Clear-TCGdexCache -Confirm:$false
    }

    It "Starts with an empty cache when the module is imported" {
        @(Get-TCGdexCachedResponse).Count | Should -Be 0
    }

    It "Stores & returns a response by uri" {
        $Response = [PSCustomObject]@{ id = 'example' }
        Set-TCGdexCachedResponse -Uri 'https://api.tcgdex.net/v2/en/cards/example' -Response $Response
        (Get-TCGdexCachedResponse -Uri 'https://api.tcgdex.net/v2/en/cards/example').Response.id | Should -Be 'example'
        Get-TCGdexCachedResponse -Uri 'https://api.tcgdex.net/v2/en/cards/other' | Should -BeNullOrEmpty
    }

    It "Lists every unexpired cached response" {
        Set-TCGdexCachedResponse -Uri 'https://api.tcgdex.net/v2/en/cards/a' -Response 'a'
        Set-TCGdexCachedResponse -Uri 'https://api.tcgdex.net/v2/en/sets/b' -Response 'b'
        $Cached = @(Get-TCGdexCachedResponse)
        $Cached.Count | Should -Be 2
        $Cached.Uri | Sort-Object | Should -Be @('https://api.tcgdex.net/v2/en/cards/a', 'https://api.tcgdex.net/v2/en/sets/b')
    }

    It "Removes a response that is older than one hour" {
        $Uri = 'https://api.tcgdex.net/v2/en/cards?name=eq%3AExpired'
        $TCGdexModuleResponseCache[$Uri] = [PSCustomObject]@{ CachedAtUtc = [DateTime]::UtcNow.AddHours(-1).AddSeconds(-1); Response = 'stale' }

        Get-TCGdexCachedResponse -Uri $Uri | Should -BeNullOrEmpty
        $TCGdexModuleResponseCache.ContainsKey($Uri) | Should -BeFalse
    }

    It "Does not store a response with -WhatIf" {
        Set-TCGdexCachedResponse -Uri 'https://api.tcgdex.net/v2/en/cards/whatif' -Response 'x' -WhatIf
        @(Get-TCGdexCachedResponse).Count | Should -Be 0
    }

    It "Clears every cached response" {
        Set-TCGdexCachedResponse -Uri 'https://api.tcgdex.net/v2/en/cards/a' -Response 'a'
        Clear-TCGdexCache -Confirm:$false
        @(Get-TCGdexCachedResponse).Count | Should -Be 0
    }

    It "Keeps the cache with -WhatIf" {
        Set-TCGdexCachedResponse -Uri 'https://api.tcgdex.net/v2/en/cards/a' -Response 'a'
        Clear-TCGdexCache -WhatIf
        @(Get-TCGdexCachedResponse).Count | Should -Be 1
    }

}
