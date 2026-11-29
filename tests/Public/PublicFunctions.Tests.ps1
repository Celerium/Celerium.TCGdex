<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: PublicFunctions.Tests.ps1
    Type: PowerShell

.SYNOPSIS
    Pester tests for every generated public function

.DESCRIPTION
    Pester tests that verify every endpoint in the endpoints.csv file has a public function
    and that each function calls the expected endpoint with the expected parameters

    Invoke-TCGdexRequest is mocked in every test, & Invoke-WebRequest is mocked to throw, so
    no real API calls are ever made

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

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    $PesterTestName    = (Get-Item -Path $PSCommandPath).Name

    $EndpointData       = Get-TestEndpointData
    $Implemented        = $EndpointData.Implemented

}

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ($TestsPath -and -not (Test-Path -Path (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1'))) { $TestsPath = Split-Path -Path $TestsPath -Parent }
    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')

    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget

    Mock Invoke-TCGdexRequest -ModuleName $ModuleName { }
    Mock Invoke-WebRequest -ModuleName $ModuleName { throw 'Unexpected un-mocked request' }

    $ModulePath         = Get-TestModulePath -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget
    $EndpointData       = Get-TestEndpointData

    $SpecPath           = Get-TestSpecPath
    $Spec               = if ($SpecPath) { Get-Content -Path $SpecPath -Raw | ConvertFrom-Json } else { $null }

    function Get-TestQueryName {
        # Returns the API names of the query parameters of an endpoint in the spec, the exploded filters parameter is sent as its keys
        param ([string]$Path, [string]$Method)

        $Operation = $Spec.paths.$Path.($Method.ToLowerInvariant())
        foreach ($Parameter in @($Operation.parameters)) {
            if ($Parameter.'$ref') {
                $Name = $Parameter.'$ref' -replace '^#/components/parameters/', ''
                $Parameter = $Spec.components.parameters.$Name
            }
            if ($Parameter.in -eq 'query') {
                if ($Parameter.name -eq 'filters') { 'name' } else { $Parameter.name }
            }
        }
    }

}

AfterAll {
    Remove-TestModule -ModuleName $ModuleName
}

Describe "Testing the [ $BuildTarget ] public functions of [ $ModuleName ] with [ $PesterTestName ]" -Tag @('public') {

    Context "[ endpoints.csv ] tracking" {

        It "Has a function for every endpoint" {
            $EndpointData.NotImplemented.Count | Should -Be 0
            $EndpointData.Implemented.Count | Should -BeGreaterOrEqual 33
        }

        It "Only tracks GET endpoints" {
            @($EndpointData.Implemented.httpMethod | Select-Object -Unique) | Should -Be @('GET')
        }

        It "Combines endpoints into one function with parameter sets" {
            $Combined = $EndpointData.Implemented | Group-Object { $_.functionName } | Where-Object { $_.Count -gt 1 }
            $Combined.Name | Should -Contain 'Get-TCGdexCard'
            $Combined.Name | Should -Contain 'Get-TCGdexSet'
            $Combined.Name | Should -Contain 'Get-TCGdexType'
            foreach ($Group in $Combined) { $Group.Group.parameterSet | Should -Contain 'List' }
            @($EndpointData.Implemented | Where-Object { $_.functionName -eq 'Get-TCGdexCard' }).parameterSet | Sort-Object | Should -Be @('ById', 'BySet', 'List')
        }

        It "Exports a function for every tracked function" {
            $Exported = (Get-Module -Name $ModuleName).ExportedFunctions.Keys
            foreach ($Function in ($EndpointData.Implemented.functionName | Select-Object -Unique)) { $Exported | Should -Contain $Function }
        }

        It "Tracks every other exported function as Internal" {
            $Tracked = $EndpointData.Implemented.functionName
            $Other = (Get-Module -Name $ModuleName).ExportedFunctions.Keys | Where-Object { $_ -notin $Tracked }
            foreach ($Function in $Other) { $EndpointData.Internal.Function | Should -Contain $Function }
        }

        It "Uses Get- for every endpoint" {
            $Bad = $EndpointData.Rows | Where-Object { $_.Category -ne 'Internal' -and $_.Function -and $_.Function -notlike 'Get-*' }
            $Bad | Should -BeNullOrEmpty
        }

        It "Tracks every endpoint of the spec" {
            if (-not $Spec) { Set-ItResult -Skipped -Because 'the spec was not found in the docs folder'; return }

            $Expected = foreach ($Path in $Spec.paths.PSObject.Properties) { foreach ($Method in $Path.Value.PSObject.Properties.Name) { if ($Method -in 'get', 'post', 'put', 'patch', 'delete', 'head') { "$($Method.ToUpper()) $($Path.Name)" } } }
            $Tracked  = $EndpointData.Rows | Where-Object { $_.Category -ne 'Internal' } | ForEach-Object { "$($_.Method) $($_.EndpointUri)" }
            @($Expected | Sort-Object) | Should -Be @($Tracked | Sort-Object)
        }

    }

    Context "[ <functionName> ] <httpMethod> <endpointUri>" -ForEach $Implemented {

        It "[ <functionName> ] is exported by the module" {
            Get-Command -Name $FunctionName -Module $ModuleName -ErrorAction SilentlyContinue | Should -Not -BeNullOrEmpty
        }

        It "[ <functionName> ] calls the endpoint with the expected request" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $Method -eq $HttpMethod -and $ResourceURI -match $PathPattern -and $ResourceURI -notmatch '[{}]' -and -not $Language
            }
        }

        It "[ <functionName> ] sends every query parameter of the endpoint & nothing else" {
            $Command    = Get-Command -Name $FunctionName -Module $ModuleName
            $Parameters = Get-TestParameterSet -Command $Command -ParameterSetName $ParameterSet -All
            $Parameters.Remove('Language')

            $ExpectedNames = (@(Get-TestQueryName -Path $EndpointUri -Method $HttpMethod) | Sort-Object) -join ','

            & $FunctionName @Parameters > $null

            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { (@($UriFilter.Keys) | Sort-Object) -join ',' -eq $ExpectedNames }
        }

        It "[ <functionName> ] has the -Language & -NoCache parameters" {
            $Keys = (Get-Command -Name $FunctionName -Module $ModuleName).Parameters.Keys
            $Keys | Should -Contain 'Language'
            $Keys | Should -Contain 'NoCache'
        }

        It "[ <functionName> ] has an -AllResults parameter for a paged endpoint" -Skip:(-not $IsPaged) {
            (Get-Command -Name $FunctionName -Module $ModuleName).Parameters.Keys | Should -Contain 'AllResults'
        }

    }

    Context "[ $ModuleName ] behavior" {

        It "Lists the cards when no ID is used" {
            Get-TCGdexCard > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/cards' -and $UriFilter.Count -eq 0 -and -not $AllResults -and -not $NoCache }
        }

        It "Gets a card by its global ID with -CardId or the 1.x -Id alias" {
            Get-TCGdexCard -CardId 'swsh3-136' > $null
            Get-TCGdexCard -Id 'swsh3-136' > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 2 -Exactly -ParameterFilter { $ResourceURI -eq '/cards/swsh3-136' -and $UriFilter.Count -eq 0 }
        }

        It "Gets a card by its set & local ID with the 1.x -SetId & -LocalId names" {
            Get-TCGdexCard -SetId 'base1' -LocalId '1' > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/sets/base1/1' }
        }

        It "Gets a single item of every resource with the 1.x -Id alias" {
            Get-TCGdexSet -Id 'base1' > $null
            Get-TCGdexSeries -Id 'base' > $null
            Get-TCGdexEnergyType -Id 'Normal' > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/sets/base1' }
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/series/base' }
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/energy-types/Normal' }
        }

        It "Maps every 1.x resource command to its collection route" {
            $Routes = @{
                'Get-TCGdexSet' = 'sets'; 'Get-TCGdexSeries' = 'series'; 'Get-TCGdexCategory' = 'categories'; 'Get-TCGdexHP' = 'hp'
                'Get-TCGdexIllustrator' = 'illustrators'; 'Get-TCGdexRarity' = 'rarities'; 'Get-TCGdexRetreat' = 'retreats'; 'Get-TCGdexType' = 'types'
                'Get-TCGdexDexId' = 'dex-ids'; 'Get-TCGdexEnergyType' = 'energy-types'; 'Get-TCGdexRegulationMark' = 'regulation-marks'
                'Get-TCGdexStage' = 'stages'; 'Get-TCGdexSuffix' = 'suffixes'; 'Get-TCGdexTrainerType' = 'trainer-types'; 'Get-TCGdexVariant' = 'variants'
            }
            foreach ($Name in $Routes.Keys) {
                & $Name > $null
                $Route = "/$($Routes[$Name])"
                Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq $Route }
            }
        }

        It "Sends the filters, sorting, & pagination with the TCGdex query names" {
            Get-TCGdexCard -Filters @{ name = 'eq:Pikachu'; hp = 'gte:60' } -SortField 'name' -SortOrder 'DESC' -Page 2 -ItemsPerPage 25 > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
                $UriFilter['name'] -eq 'eq:Pikachu' -and $UriFilter['hp'] -eq 'gte:60' -and $UriFilter['sort:field'] -eq 'name' -and
                $UriFilter['sort:order'] -eq 'DESC' -and $UriFilter['pagination:page'] -eq 2 -and $UriFilter['pagination:itemsPerPage'] -eq 25 -and $UriFilter.Count -eq 6
            }
        }

        It "Passes the filter values (such as an array) as is" {
            Get-TCGdexCard -Filters @{ name = 'eq:Furret', 'Pikachu' } > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { ($UriFilter['name'] -join ',') -eq 'eq:Furret,Pikachu' }
        }

        It "Passes -AllResults to the request & requests 100 items with each page" {
            Get-TCGdexCard -AllResults > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $AllResults -eq $true -and $UriFilter['pagination:itemsPerPage'] -eq 100 }
        }

        It "Keeps the page size defined by -ItemsPerPage with -AllResults (or the 1.x -AllPages alias)" {
            Get-TCGdexSet -AllPages -ItemsPerPage 50 > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $AllResults -eq $true -and $UriFilter['pagination:itemsPerPage'] -eq 50 }
        }

        It "Passes -Language & -NoCache to the request" {
            Get-TCGdexCard -CardId 'swsh3-136' -Language 'fr' -NoCache > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Language -eq 'fr' -and $NoCache -eq $true -and $UriFilter.Count -eq 0 }
        }

        It "Validates the language" {
            { Get-TCGdexCard -Language 'xx' } | Should -Throw
        }

        It "Does not allow the list & single item parameters to be mixed" {
            { Get-TCGdexCard -CardId 'swsh3-136' -AllResults } | Should -Throw
            { Get-TCGdexCard -CardId 'swsh3-136' -Filters @{ name = 'Pikachu' } } | Should -Throw
        }

        It "Filters the cards of a string endpoint" {
            Get-TCGdexRarity -Rarity 'Rare' -Filters @{ name = 'Pikachu' } > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/rarities/Rare' -and $UriFilter['name'] -eq 'Pikachu' }
        }

        It "Escapes path parameters" {
            Get-TCGdexIllustrator -Illustrator 'Ken Sugimori' > $null
            Get-TCGdexCard -CardId 'a/b' > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/illustrators/Ken%20Sugimori' }
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/cards/a%2Fb' }
        }

        It "Accepts the path parameter from the pipeline by property name" {
            [PSCustomObject]@{ CardId = 'swsh3-136' } | Get-TCGdexCard > $null
            [PSCustomObject]@{ Id = 'swsh3' } | Get-TCGdexSet > $null
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/cards/swsh3-136' }
            Should -Invoke Invoke-TCGdexRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $ResourceURI -eq '/sets/swsh3' }
        }

        It "Validates the sort order & page number" {
            { Get-TCGdexCard -SortOrder 'UP' } | Should -Throw
            { Get-TCGdexCard -Page 0 } | Should -Throw
        }

    }

    Context "[ $ModuleName ] read-only wiring" {

        It "Every public function only sends GET requests & never uses ShouldProcess" {
            $Names = @($EndpointData.Implemented | ForEach-Object { $_.functionName } | Select-Object -Unique)
            $Bad = foreach ($Name in $Names) {
                $Definition = (Get-Command -Name $Name -Module $ModuleName).Definition
                if ($Definition -notmatch "Method\s*=\s*'GET'" -or $Definition -match "ShouldProcess") { $Name }
            }
            $Bad | Should -BeNullOrEmpty
        }

        It "Invoke-TCGdexRequest only allows the GET method" {
            $Attribute = (Get-Command -Name Invoke-TCGdexRequest -Module $ModuleName).Parameters['Method'].Attributes | Where-Object { $_ -is [System.Management.Automation.ValidateSetAttribute] }
            @($Attribute.ValidValues) | Should -Be @('GET')
        }

        It "Every alias points to an exported function" {
            $Aliases = (Get-Module -Name $ModuleName).ExportedAliases
            foreach ($Name in $Aliases.Keys) { (Get-Module -Name $ModuleName).ExportedFunctions.Keys | Should -Contain $Aliases[$Name].ReferencedCommand.Name }
        }

    }

}

Describe "Testing that nothing in the repository sends a write request with [ $PesterTestName ]" -Tag @('public', 'writeSafety') {

    BeforeAll {

        $RootPath   = Get-TestRootPath
        $Scripts    = @(Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath 'examples') -Filter '*.ps1' -File -Recurse) +
                      @(Get-ChildItem -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'tests') -ChildPath 'Live') -Filter '*.ps1' -File)

        $ModuleFiles = @(Get-ChildItem -Path $ModulePath -Include '*.ps1', '*.psm1' -Recurse)

    }

    It "Only the request function calls the web cmdlets" {
        $Callers = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Calls = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.CommandAst] -and $Node.GetCommandName() -in 'Invoke-WebRequest', 'Invoke-RestMethod', 'Invoke-Expression', 'iex' }, $true)
            if ($Calls) { $File.Name }
        }

        if ($BuildTarget -eq 'built') { $Callers | Should -Be "$ModuleName.psm1" }
        else { $Callers | Should -Be 'Invoke-TCGdexRequest.ps1' }
    }

    It "No module file sends a request that is not a GET request" {
        $Hits = foreach ($File in $ModuleFiles) {
            $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
            $Hashtables = $Ast.FindAll({ param($Node) $Node -is [System.Management.Automation.Language.HashtableAst] }, $true)
            foreach ($Hashtable in $Hashtables) {
                foreach ($Pair in $Hashtable.KeyValuePairs) {
                    if ($Pair.Item1.Extent.Text.Trim('"', "'") -eq 'Method') {
                        $Value = $Pair.Item2.Extent.Text.Trim().Trim('"', "'")
                        if ($Value -notin 'GET', '$Method') { "$($File.Name)=$Value" }
                    }
                }
            }
        }
        $Hits | Should -BeNullOrEmpty
    }

    It "The example scripts & the live tests never use a method other than GET" {
        $Scripts.Count | Should -BeGreaterThan 1
        $Hits = foreach ($Script in $Scripts) {
            $Text = [System.IO.File]::ReadAllText($Script.FullName)
            if ($Text -match '(?i)-Method\s+[''"]?(POST|PUT|PATCH|DELETE)') { $Script.Name }
        }
        $Hits | Should -BeNullOrEmpty
    }

}
