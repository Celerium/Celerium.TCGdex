<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Invoke-TCGdexRequest.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for the Invoke-TCGdexRequest function

.DESCRIPTION
    Pester tests for the Invoke-TCGdexRequest function, Invoke-WebRequest is mocked in every test
    so no real API calls are made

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
    $CommandName = $PesterTestName -replace '.Tests.ps1',''
}

BeforeAll {
    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    Add-FakeHttpException

    Mock Start-Sleep -ModuleName $ModuleName {}

    # Safety net so that a test without its own mock can never make a real request
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }
}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing [ $CommandName ] function with [ $PesterTestName ]" -Tag @('apiCalls') {

    BeforeEach {
        Add-TCGdexBaseURI
        Add-TCGdexLanguage
        Clear-TCGdexCache -Confirm:$false
    }

    Context "[ $CommandName ] request building" {

        BeforeEach {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Content '{"id":"swsh3-136","name":"Furret"}' }
        }

        It "Sends a GET request to the base uri, language, & resource with the user agent" {
            Invoke-TCGdexRequest -ResourceURI '/cards/swsh3-136' > $null

            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq 'GET' -and ([uri]$Uri).OriginalString -eq 'https://api.tcgdex.net/v2/en/cards/swsh3-136' -and
                $Headers['Accept'] -eq 'application/json' -and $UserAgent -match '^Celerium.TCGdex/'
            }
        }

        It "Adds a missing leading slash to the resource uri" {
            Invoke-TCGdexRequest -ResourceURI 'cards' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { ([uri]$Uri).OriginalString -eq 'https://api.tcgdex.net/v2/en/cards' }
        }

        It "Uses the module language & the -Language parameter" {
            Add-TCGdexLanguage -Language 'fr'
            Invoke-TCGdexRequest -ResourceURI '/cards' > $null
            Invoke-TCGdexRequest -ResourceURI '/cards' -Language 'es-mx' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { ([uri]$Uri).OriginalString -eq 'https://api.tcgdex.net/v2/fr/cards' }
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { ([uri]$Uri).OriginalString -eq 'https://api.tcgdex.net/v2/es-mx/cards' }
        }

        It "Uses a custom base uri" {
            Add-TCGdexBaseURI -BaseURI 'https://proxy.example.org/api/v2'
            Invoke-TCGdexRequest -ResourceURI '/sets' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { ([uri]$Uri).OriginalString -eq 'https://proxy.example.org/api/v2/en/sets' }
        }

        It "Serializes filters, sorting, & pagination using the TCGdex query names" {
            Invoke-TCGdexRequest -ResourceURI '/cards' -UriFilter @{ name = 'eq:Pikachu'; 'sort:field' = 'name'; 'sort:order' = 'DESC'; 'pagination:page' = 2; 'pagination:itemsPerPage' = 25 } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                ([uri]$Uri).OriginalString -eq 'https://api.tcgdex.net/v2/en/cards?name=eq%3APikachu&pagination%3AitemsPerPage=25&pagination%3Apage=2&sort%3Afield=name&sort%3Aorder=DESC'
            }
        }

        It "Pairs the page size with the first page & joins an array filter value with a pipe" {
            Invoke-TCGdexRequest -ResourceURI '/cards' -UriFilter @{ name = 'eq:Furret', 'Pikachu'; 'pagination:itemsPerPage' = 25 } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                ([uri]$Uri).OriginalString -eq 'https://api.tcgdex.net/v2/en/cards?name=eq%3AFurret%7CPikachu&pagination%3AitemsPerPage=25&pagination%3Apage=1'
            }
        }

        It "Keeps the 1.x Get-TCGdexResource name & the -Resource & -Filters parameter names" {
            Get-TCGdexResource -Resource 'rarities' -Filters @{ name = 'Rare' } > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { ([uri]$Uri).OriginalString -eq 'https://api.tcgdex.net/v2/en/rarities?name=Rare' }
        }

        It "Only allows the GET method" {
            { Invoke-TCGdexRequest -Method 'POST' -ResourceURI '/cards' } | Should -Throw
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Throws when the base uri is not set" {
            Remove-TCGdexBaseURI -Confirm:$false
            { Invoke-TCGdexRequest -ResourceURI '/cards' } | Should -Throw '*Add-TCGdexBaseURI*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Stores the request in the debug variable" {
            Invoke-TCGdexRequest -ResourceURI '/cards/swsh3-136' > $null
            (Get-Variable -Name 'Invoke_TCGdexRequest_Parameters' -Scope Global -ValueOnly).Uri | Should -Be 'https://api.tcgdex.net/v2/en/cards/swsh3-136'
        }

    }

    Context "[ $CommandName ] response handling" {

        It "Returns an object response as is" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Content '{"id":"swsh3-136","name":"Furret"}' }
            $Result = Invoke-TCGdexRequest -ResourceURI '/cards/swsh3-136'
            $Result.id | Should -Be 'swsh3-136'
            $Result.name | Should -Be 'Furret'
        }

        It "Returns the items of an array response, also an array with one item" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Content '["Energy","Pokemon","Trainer"]' }
            @(Invoke-TCGdexRequest -ResourceURI '/categories') | Should -Be @('Energy', 'Pokemon', 'Trainer')

            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Content '[{"id":"one"}]' }
            @(Invoke-TCGdexRequest -ResourceURI '/cards' -NoCache).id | Should -Be @('one')
        }

        It "Returns nothing for an empty array" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Content '[]' }
            @(Invoke-TCGdexRequest -ResourceURI '/cards').Count | Should -Be 0
        }

        It "Decodes the response as UTF-8" {
            $Name = 'Pok' + [char]0x00E9 + 'mon'
            Mock Invoke-WebRequest -ModuleName $ModuleName -ParameterFilter { $true } { New-TestWebResponse -Content ('{"name":"' + ('Pok' + [char]0x00E9 + 'mon') + '"}') -ContentType 'application/json' }
            (Invoke-TCGdexRequest -ResourceURI '/categories/Pokemon').name | Should -Be $Name
        }

    }

    Context "[ $CommandName ] cache" {

        It "Caches responses by request uri" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Content '{"id":"cached"}' }

            $First  = Invoke-TCGdexRequest -ResourceURI '/cards' -UriFilter @{ name = 'CacheHit' }
            $Output = @(Invoke-TCGdexRequest -ResourceURI '/cards' -UriFilter @{ name = 'CacheHit' } -Verbose 4>&1)
            $Second = $Output | Where-Object { $_ -isnot [System.Management.Automation.VerboseRecord] }
            $Verbose = $Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] }

            $First.id | Should -Be 'cached'
            $Second.id | Should -Be 'cached'
            ($Verbose.Message -join ' ') | Should -Match 'cached response'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Uses a different cache entry for each language" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Content '{"id":"x"}' }
            Invoke-TCGdexRequest -ResourceURI '/cards/x' > $null
            Invoke-TCGdexRequest -ResourceURI '/cards/x' -Language 'fr' > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
            @(Get-TCGdexCachedResponse).Uri | Sort-Object | Should -Be @('https://api.tcgdex.net/v2/en/cards/x', 'https://api.tcgdex.net/v2/fr/cards/x')
        }

        It "Neither reads from nor writes to the cache with -NoCache" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Content '{"id":"fresh"}' }
            Invoke-TCGdexRequest -ResourceURI '/sets' > $null
            Invoke-TCGdexRequest -ResourceURI '/sets' -NoCache > $null
            Invoke-TCGdexRequest -ResourceURI '/sets' -NoCache > $null
            Invoke-TCGdexRequest -ResourceURI '/sets' > $null
            Invoke-TCGdexRequest -ResourceURI '/series' -NoCache > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 4 -Exactly
            @(Get-TCGdexCachedResponse).Uri | Should -Be @('https://api.tcgdex.net/v2/en/sets')
        }

        It "Does not cache a failed request" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('not found')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 404; Headers = @{} }
                throw $Ex
            }
            { Invoke-TCGdexRequest -ResourceURI '/cards/missing' -WarningAction SilentlyContinue } | Should -Throw
            @(Get-TCGdexCachedResponse).Count | Should -Be 0
        }

    }

    Context "[ $CommandName ] -AllResults" {

        It "Requests every page until a page has fewer items than the page size" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                if (([uri]$Uri).OriginalString -match 'pagination%3Apage=1(&|$)') { return New-TestWebResponse -Content '[{"id":"1"},{"id":"2"}]' }
                if (([uri]$Uri).OriginalString -match 'pagination%3Apage=2(&|$)') { return New-TestWebResponse -Content '[{"id":"3"},{"id":"4"}]' }
                New-TestWebResponse -Content '[{"id":"5"}]'
            }

            $Result = @(Invoke-TCGdexRequest -ResourceURI '/sets' -UriFilter @{ 'pagination:itemsPerPage' = 2 } -AllResults)

            $Result.id | Should -Be @('1', '2', '3', '4', '5')
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It "Requests 100 items with each page when no page size is defined & accepts the 1.x -AllPages alias" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Content '[{"id":"1"}]' }
            Invoke-TCGdexRequest -ResourceURI '/sets' -AllPages > $null
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { ([uri]$Uri).OriginalString -eq 'https://api.tcgdex.net/v2/en/sets?pagination%3AitemsPerPage=100&pagination%3Apage=1' }
        }

        It "Stops when the API returns the same page again" {
            Mock Invoke-WebRequest -ModuleName $ModuleName { New-TestWebResponse -Content '[{"id":"1"},{"id":"2"}]' }
            $Result = @(Invoke-TCGdexRequest -ResourceURI '/sets' -UriFilter @{ 'pagination:itemsPerPage' = 2 } -AllResults)
            $Result.id | Should -Be @('1', '2')
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
        }

        It "Returns the name & every card of a string endpoint" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                if (([uri]$Uri).OriginalString -match 'pagination%3Apage=1(&|$)') { return New-TestWebResponse -Content '{"name":"rare","cards":[{"id":"1"},{"id":"2"}]}' }
                New-TestWebResponse -Content '{"name":"rare","cards":[{"id":"3"}]}'
            }

            $Result = Invoke-TCGdexRequest -ResourceURI '/rarities/Rare' -UriFilter @{ 'pagination:itemsPerPage' = 2 } -AllResults

            $Result.name | Should -Be 'rare'
            @($Result.cards).id | Should -Be @('1', '2', '3')
        }

    }

    Context "[ $CommandName ] errors & retries" {

        It "Throws the problem detail of a 404 response without a retry" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('not found')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 404; Headers = @{} }
                throw $Ex
            }
            { Invoke-TCGdexRequest -ResourceURI '/cards/missing' -WarningAction SilentlyContinue } | Should -Throw '*404*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 0 -Exactly
        }

        It "Retries a 503 response & returns the result" {
            $Script:Attempt = 0
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Script:Attempt++
                if ($Script:Attempt -eq 1) {
                    $Ex = [FakeHttpException]::new('unavailable')
                    $Ex.Response = [PSCustomObject]@{ StatusCode = 503; Headers = @{} }
                    throw $Ex
                }
                New-TestWebResponse -Content '{"id":"ok"}'
            }
            (Invoke-TCGdexRequest -ResourceURI '/cards/ok' -WarningAction SilentlyContinue).id | Should -Be 'ok'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
            Should -Invoke Start-Sleep -ModuleName $ModuleName -Times 1 -Exactly
        }

        It "Stops after the maximum number of retries" {
            Mock Invoke-WebRequest -ModuleName $ModuleName {
                $Ex = [FakeHttpException]::new('too many requests')
                $Ex.Response = [PSCustomObject]@{ StatusCode = 429; Headers = @{ 'Retry-After' = '1' } }
                throw $Ex
            }
            { Invoke-TCGdexRequest -ResourceURI '/cards' -WarningAction SilentlyContinue } | Should -Throw '*Maximum retry*'
            Should -Invoke Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

    }

}
