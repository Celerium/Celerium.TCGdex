<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: New-Command.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-21
        EMAIL:   celerium@Celerium.org

    TODO:

.SYNOPSIS
    Generates the public functions from the TCGdex OpenAPI spec

.DESCRIPTION
    The New-Command.ps1 script reads the TCGdex OpenAPI 3 json file (docs\TCGdex-<version>.json)
    and generates a public function for every GET endpoint in the spec

    - GET endpoints are generated as Get- functions
    - The TCGdex API is read-only, an endpoint that uses any other method is tracked in endpoints.csv
      but no function is generated for it
    - An endpoint & its single item endpoint (/sets & /sets/{set}) are combined into one function
      that uses the parameter sets 'List' & 'ById'
    - The $FunctionNameMap table defines the function name (& parameter set) of an endpoint. It keeps the
      function names of the 1.x versions of the module & combines endpoints that do not share a path,
      such as /cards, /cards/{cardId}, & /sets/{set}/{cardLocalId}
    - The $ParameterNameMap table renames API parameters, such as pagination:page = -Page
    - The filters query parameter (an exploded object) is generated as a -Filters hashtable parameter,
      every key of the hashtable is sent as its own query parameter (name=eq:Pikachu)
    - The lang server variable of the spec is generated as a -Language parameter, when it is not used
      the module language (Add-TCGdexLanguage, default en) is used
    - Every function gets a -NoCache parameter & paged endpoints (pagination:page) get an -AllResults parameter

    The script never deletes a file. Files in the Public folder that are no longer generated are moved to
    the archive folder (build\Archive\<date>) so nothing is lost

    The script also keeps the following files in sync with the generated functions:
        - Celerium.TCGdex.psd1 (NestedModules, FunctionsToExport, & AliasesToExport)
        - docs\endpoints.csv (every endpoint in the spec, regardless of method)

.PARAMETER ModuleName
    The name of the module to generate functions for

    Example: Celerium.TCGdex

.PARAMETER JsonSpec
    Path to the TCGdex OpenAPI json file

    By default the file in the docs folder is the newest (highest version) TCGdex-<version>.json file

.PARAMETER GithubPageUri
    Base uri of the GitHub pages site which is used for the help .LINK values

.EXAMPLE
    .\New-Command.ps1

    Regenerates every public function, the module manifest entries, & the endpoints.csv file

.EXAMPLE
    .\New-Command.ps1 -WhatIf

    Shows what would be generated without writing any files

.INPUTS
    N/A

.OUTPUTS
    N/A

.LINK
    https://celerium.org

#>

<############################################################################################
                                        Code
############################################################################################>
#Requires -Version 7.0

#Region     [ Parameters ]

[CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$ModuleName = 'Celerium.TCGdex',

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$JsonSpec,

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$GithubPageUri = 'https://celerium.github.io/Celerium.TCGdex'
    )

#EndRegion  [ Parameters ]

Write-Verbose ''
Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$StartDate = Get-Date

#Region     [ Prerequisites ]

$RootPath       = Split-Path -Path $PSScriptRoot -Parent
$ModulePath     = Join-Path -Path $RootPath -ChildPath $ModuleName
$PublicPath     = Join-Path -Path $ModulePath -ChildPath 'Public'
$PrivatePath    = Join-Path -Path $ModulePath -ChildPath 'Private'
$ManifestPath   = Join-Path -Path $ModulePath -ChildPath "$ModuleName.psd1"
$CsvPath        = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath 'endpoints.csv'
$ArchivePath    = Join-Path -Path (Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'build') -ChildPath 'Archive') -ChildPath (Get-Date -Format 'yyyyMMdd-HHmmss')

if (-not $JsonSpec) {

    # The newest (highest version) TCGdex-<version>.json file in the docs folder is used
    $SpecFiles = @(Get-ChildItem -Path (Join-Path -Path $RootPath -ChildPath 'docs') -Filter 'TCGdex-*.json' -File -ErrorAction SilentlyContinue | ForEach-Object {
        $Text = $_.BaseName -replace '^TCGdex-v?', ''
        if ($Text -match '^\d+$') { $Text += '.0' }
        $Parsed = $null
        [PSCustomObject]@{ File = $_; Version = if ([System.Version]::TryParse($Text, [ref]$Parsed)) { $Parsed } else { [System.Version]'0.0' } }
    })

    if ($SpecFiles.Count) { $JsonSpec = ($SpecFiles | Sort-Object -Property Version, @{ Expression = { $_.File.LastWriteTime } } -Descending | Select-Object -First 1).File.FullName }
    else { $JsonSpec = Join-Path -Path (Join-Path -Path $RootPath -ChildPath 'docs') -ChildPath 'TCGdex-2.json' }

}
if (-not (Test-Path -Path $JsonSpec -PathType Leaf)) { throw "The OpenAPI spec was not found at [ $JsonSpec ]" }

$Prefix = 'TCGdex'

# The function name (& parameter set) of an endpoint, endpoints that use the same function name are combined into one function
# Keeps the function names of the 1.x versions of the module
$FunctionNameMap = @{
    'GET /cards'                                = @{ Name = 'Get-TCGdexCard';             Set = 'List' }
    'GET /cards/{cardId}'                       = @{ Name = 'Get-TCGdexCard';             Set = 'ById' }
    'GET /sets/{set}/{cardLocalId}'             = @{ Name = 'Get-TCGdexCard';             Set = 'BySet' }
    'GET /sets'                                 = @{ Name = 'Get-TCGdexSet';              Set = 'List' }
    'GET /sets/{set}'                           = @{ Name = 'Get-TCGdexSet';              Set = 'ById' }
    'GET /series'                               = @{ Name = 'Get-TCGdexSeries';           Set = 'List' }
    'GET /series/{serie}'                       = @{ Name = 'Get-TCGdexSeries';           Set = 'ById' }
    'GET /categories'                           = @{ Name = 'Get-TCGdexCategory';         Set = 'List' }
    'GET /categories/{category}'                = @{ Name = 'Get-TCGdexCategory';         Set = 'ById' }
    'GET /dex-ids'                              = @{ Name = 'Get-TCGdexDexId';            Set = 'List' }
    'GET /dex-ids/{dexId}'                      = @{ Name = 'Get-TCGdexDexId';            Set = 'ById' }
    'GET /energy-types'                         = @{ Name = 'Get-TCGdexEnergyType';       Set = 'List' }
    'GET /energy-types/{energy-type}'           = @{ Name = 'Get-TCGdexEnergyType';       Set = 'ById' }
    'GET /hp'                                   = @{ Name = 'Get-TCGdexHP';               Set = 'List' }
    'GET /hp/{hp}'                              = @{ Name = 'Get-TCGdexHP';               Set = 'ById' }
    'GET /illustrators'                         = @{ Name = 'Get-TCGdexIllustrator';      Set = 'List' }
    'GET /illustrators/{illustrator}'           = @{ Name = 'Get-TCGdexIllustrator';      Set = 'ById' }
    'GET /rarities'                             = @{ Name = 'Get-TCGdexRarity';           Set = 'List' }
    'GET /rarities/{rarity}'                    = @{ Name = 'Get-TCGdexRarity';           Set = 'ById' }
    'GET /regulation-marks'                     = @{ Name = 'Get-TCGdexRegulationMark';   Set = 'List' }
    'GET /regulation-marks/{regulation-mark}'   = @{ Name = 'Get-TCGdexRegulationMark';   Set = 'ById' }
    'GET /retreats'                             = @{ Name = 'Get-TCGdexRetreat';          Set = 'List' }
    'GET /retreats/{retreat}'                   = @{ Name = 'Get-TCGdexRetreat';          Set = 'ById' }
    'GET /stages'                               = @{ Name = 'Get-TCGdexStage';            Set = 'List' }
    'GET /stages/{stage}'                       = @{ Name = 'Get-TCGdexStage';            Set = 'ById' }
    'GET /suffixes'                             = @{ Name = 'Get-TCGdexSuffix';           Set = 'List' }
    'GET /suffixes/{suffix}'                    = @{ Name = 'Get-TCGdexSuffix';           Set = 'ById' }
    'GET /trainer-types'                        = @{ Name = 'Get-TCGdexTrainerType';      Set = 'List' }
    'GET /trainer-types/{trainer-type}'         = @{ Name = 'Get-TCGdexTrainerType';      Set = 'ById' }
    'GET /types'                                = @{ Name = 'Get-TCGdexType';             Set = 'List' }
    'GET /types/{type}'                         = @{ Name = 'Get-TCGdexType';             Set = 'ById' }
    'GET /variants'                             = @{ Name = 'Get-TCGdexVariant';          Set = 'List' }
    'GET /variants/{variant}'                   = @{ Name = 'Get-TCGdexVariant';          Set = 'ById' }
}

# Function aliases that keep the names of older functions working
$FunctionAliasMap = @{}

# Parameter aliases that keep the parameter names of older functions working, key = function|parameter
$ParameterAliasMap = @{}

# The PowerShell name of an API parameter, key = api name. Keeps the parameter names of the 1.x versions of the module
$ParameterNameMap = @{
    'pagination:page'           = 'Page'
    'pagination:itemsPerPage'   = 'ItemsPerPage'
    'set'                       = 'SetId'
    'cardLocalId'               = 'LocalId'
    'serie'                     = 'SeriesId'
    'hp'                        = 'HP'
}

# Descriptions for parameters that the spec does not describe, key = api name
$ParameterHelpMap = @{
    'cardId'            = 'The global ID of the card, such as swsh3-136'
    'set'               = 'The ID or name of the set, such as swsh3'
    'cardLocalId'       = 'The local ID (number) of the card in its set, such as 136'
    'serie'             = 'The ID or name of the series, such as swsh'
    'category'          = 'The category of the cards to return, such as Pokemon, Trainer, or Energy'
    'hp'                = 'The HP value of the cards to return, such as 110'
    'illustrator'       = 'The illustrator of the cards to return, such as Ken Sugimori'
    'rarity'            = 'The rarity of the cards to return, such as Rare'
    'retreat'           = 'The retreat cost of the cards to return, such as 1'
    'type'              = 'The type of the cards to return, such as Fire'
    'dexId'             = 'The Pokedex ID of the cards to return, such as 25'
    'energy-type'       = 'The energy type of the cards to return, such as Normal or Special'
    'regulation-mark'   = 'The regulation mark of the cards to return, such as D'
    'stage'             = 'The stage of the cards to return, such as Basic'
    'suffix'            = 'The suffix of the cards to return, such as V'
    'trainer-type'      = 'The trainer type of the cards to return, such as Supporter'
    'variant'           = 'The variant of the cards to return, such as holo'
}

# Values used in the help examples, key = api name. The values exist in the TCGdex database
$ExampleValueMap = @{
    'cardId'            = 'swsh3-136'
    'set'               = 'swsh3'
    'cardLocalId'       = '136'
    'serie'             = 'swsh'
    'category'          = 'Pokemon'
    'hp'                = '110'
    'illustrator'       = 'Ken Sugimori'
    'rarity'            = 'Rare'
    'retreat'           = '1'
    'type'              = 'Fire'
    'dexId'             = '25'
    'energy-type'       = 'Normal'
    'regulation-mark'   = 'D'
    'stage'             = 'Basic'
    'suffix'            = 'V'
    'trainer-type'      = 'Supporter'
    'variant'           = 'holo'
}

# Filters used in the help examples, key = endpoint path, the default filter is used for any other path
$FilterExampleMap = @{
    '/cards'    = "@{ name = 'eq:Pikachu'; hp = 'gte:60' }"
    '/sets'     = "@{ name = 'Darkness' }"
    '/series'   = "@{ name = 'Sword' }"
}
$DefaultFilterExample = "@{ name = 'Pikachu' }"

# Public functions that are used by the example scripts
$ExampleMap = @{
    'Get-TCGdexCard'    = 'Get-TCGdexCardExample'
    'Get-TCGdexSet'     = 'Get-TCGdexSetReport'
    'Get-TCGdexSeries'  = 'Get-TCGdexSetReport'
}

# The server variable of the spec that is generated as a parameter of every function, key = variable name
$ServerVariableMap = @{
    'lang' = @{ Name = 'Language'; Description = "The language of the data to return`n`nWhen not defined the module language is used, see Add-TCGdexLanguage & Get-TCGdexLanguage (default: en)" }
}

# The page size that is used by -AllResults when -ItemsPerPage is not defined
$AllResultsPageSize = 100

$PageApiName        = 'pagination:page'
$PageSizeApiName    = 'pagination:itemsPerPage'

$CommonParameters = 'Verbose','Debug','ErrorAction','WarningAction','InformationAction','ErrorVariable','WarningVariable','InformationVariable','OutVariable','OutBuffer','PipelineVariable','ProgressAction','WhatIf','Confirm','AllResults','NoCache','Language'
$AutomaticVariables = 'Input','Args','This','Error','Host','Home','Pid','Pwd','Event','Sender','Matches','Profile','ForEach','Switch','PSItem','Null','True','False','Headers','Data'

$Utf8NoBom = [System.Text.UTF8Encoding]::new($false)

#EndRegion  [ Prerequisites ]

#Region     [ Helper Functions ]

function ConvertTo-PascalCase {
    param ([string]$Text)
    $Parts = $Text -split '[^A-Za-z0-9]+' | Where-Object { $_ }
    -join ($Parts | ForEach-Object { $_.Substring(0,1).ToUpper() + $_.Substring(1) })
}

function ConvertTo-HelpText {
    param ([string]$Text)

    if (-not $Text) { return '' }

    $Text = $Text -replace '(?i)<br\s*/?>', "`n"
    $Text = $Text -replace '(?i)</?(p|li|ul|ol|div|h\d|pre|table|tr|thead|tbody)(\s[^>]*)?/?>', "`n"
    $Text = $Text -replace '(?i)</?(b|i|u|a|span|code|strong|em|td|th)(\s[^>]*)?/?>', ''
    $Text = $Text -replace '&nbsp;', ' ' -replace '&lt;', '<' -replace '&gt;', '>' -replace '&quot;', '"' -replace '&#39;', "'" -replace '&amp;', '&'
    # Typographic quotes, dashes, & accented letters (such as Pokemon) are converted to ASCII
    $Text = $Text -replace "[$([char]0x2018)$([char]0x2019)]", "'" -replace "[$([char]0x201C)$([char]0x201D)]", '"' -replace "[$([char]0x2013)$([char]0x2014)]", '-' -replace "$([char]0x2026)", '...'
    $Text = $Text -replace "[$([char]0x00E8)-$([char]0x00EB)]", 'e'
    $Text = $Text -replace '[^\x00-\x7F]', '?'
    $Text = $Text -replace '#>', '# >' -replace '<#', '< #'
    $Text = $Text -replace '`', "'"
    $Text = $Text -replace "`r", ''

    $Lines = foreach ($Line in ($Text -split "`n")) {
        $Line = $Line.TrimEnd()
        # A list item keeps its indentation, other lines are trimmed
        if ($Line -notmatch '^\s*- ') { $Line = $Line.Trim() -replace '\s{2,}', ' ' }
        else { $Line = $Line.Trim() }
        # A leading .WORD would be read as a help keyword
        $Line -replace '^\.(?=[A-Za-z])', 'Note: .'
    }

    $Result = New-Object System.Collections.Generic.List[string]
    foreach ($Line in $Lines) {
        if ($Line -eq '' -and ($Result.Count -eq 0 -or $Result[$Result.Count - 1] -eq '')) { continue }
        $Result.Add($Line)
    }
    while ($Result.Count -gt 0 -and $Result[$Result.Count - 1] -eq '') { $Result.RemoveAt($Result.Count - 1) }

    return ($Result -join "`n")
}

function Format-HelpBlock {
    param ([string]$Text, [int]$Indent = 8)
    $Pad = ' ' * $Indent
    (($Text -split "`n") | ForEach-Object { if ($_ -eq '') { '' } else { $Pad + $_ } }) -join "`n"
}

function ConvertTo-CategoryName {
    param ([string]$Tag)

    $Map = @(
        @('^cards$',    'Cards'),
        @('^sets$',     'Sets'),
        @('^series$',   'Series'),
        @('^filters$',  'Filters')
    )

    foreach ($Entry in $Map) { if ($Tag -match $Entry[0]) { return $Entry[1] } }
    return (ConvertTo-PascalCase -Text $Tag)
}

function ConvertTo-FunctionNoun {
    param (
        [string]$Path,
        [bool]$InlineParameters
    )

    $Segments = $Path.Trim('/') -split '/'

    $Parts  = [System.Collections.Generic.List[string]]::new()

    $Last   = $Segments.Count - 1
    $Index  = 0
    $Previous = ''

    foreach ($Segment in $Segments) {

        if ($Segment -match '^\{(.+)\}$') {

            $ParamName = $Matches[1]
            if ($Index -eq $Last -or $InlineParameters) {
                if ($ParamName -match '(?i)^(.*[_-])?(id|fk)$' -and $Index -eq $Last) { $Parts.Add('ById') }
                else { $Parts.Add('By' + (ConvertTo-PascalCase -Text $ParamName)) }
            }

        }
        elseif ($Segment -match '^v\d+$' -and $Index -eq 0) { }
        else {

            $Pascal = ConvertTo-PascalCase -Text ($Segment -creplace '^get(?=[A-Z])', '')
            if ($Pascal -and $Pascal -ne $Previous) { $Parts.Add($Pascal) }
            $Previous = $Pascal

        }

        $Index++

    }

    return ($Parts -join '')
}

function Get-SampleValue {
    param ($Parameter)

    if ($ExampleValueMap.ContainsKey($Parameter.ApiName)) { return "'$($ExampleValueMap[$Parameter.ApiName])'" }

    if ($Parameter.Enum) { return "'$($Parameter.Enum[0])'" }

    switch -Regex ($Parameter.PsType) {
        '^\[bool'       { return '$true' }
        '^\[int64'      { return '1' }
        '^\[double'     { return '1' }
        '^\[datetime'   { return "'2026-01-01T00:00:00Z'" }
        '^\[hashtable'  { return $DefaultFilterExample }
    }

    return "'Example'"
}

function Get-OrdinalSortedItem {
    # Culture independent sorting so that Windows, Linux, & macOS generate identical files
    param (
        [object[]]$Items,
        [scriptblock]$Key = { $_ }
    )

    if ($Items.Count -le 1) { return $Items }

    $Keys   = [string[]]@($Items | ForEach-Object { "$(& $Key)" })
    $Order  = [int[]]@(0..($Items.Count - 1))
    [System.Array]::Sort($Keys, $Order, [System.StringComparer]::Ordinal)

    return @($Order | ForEach-Object { $Items[$_] })
}

function Resolve-SchemaRef {
    # Follows a $ref (such as #/components/parameters/filter) to the object it points to
    param ($Schema)

    $Depth = 0
    while ($Schema -and $Schema -is [System.Collections.IDictionary] -and $Schema.Contains('$ref') -and $Depth -lt 10) {

        $Target = $Spec
        foreach ($Part in ($Schema['$ref'] -replace '^#/', '' -split '/')) {
            if ($Target -is [System.Collections.IDictionary] -and $Target.Contains($Part)) { $Target = $Target[$Part] } else { return $null }
        }

        $Schema = $Target
        $Depth++

    }

    return $Schema
}

function Get-SchemaType {
    # OpenAPI 3.1 allows a list of types such as [ "string", null ], the first type that is not null is used
    param ($Schema)

    $Type = $Schema.type
    if ($Type -is [System.Collections.IEnumerable] -and $Type -isnot [string]) {
        $Type = @($Type | Where-Object { $null -ne $_ -and "$_" -ne 'null' }) | Select-Object -First 1
    }

    return [string]$Type
}

function ConvertTo-PsType {
    # Converts an OpenAPI schema type to a PowerShell type
    param ($Schema)

    $Type   = Get-SchemaType -Schema $Schema
    $Format = $Schema.format
    $Items  = Resolve-SchemaRef -Schema $Schema.items

    switch ($Type) {
        'integer'   { return '[int64]' }
        'number'    { return '[double]' }
        'boolean'   { return '[bool]' }
        'object'    { return '[hashtable]' }
        'array'     {
            switch (Get-SchemaType -Schema $Items) {
                'integer'   { return '[int64[]]' }
                'number'    { return '[double[]]' }
                'boolean'   { return '[bool[]]' }
                default     { return '[string[]]' }
            }
        }
        default     { if ($Format -eq 'date-time') { return '[datetime]' } else { return '[string]' } }
    }
}

function Get-SchemaEnum {
    param ($Schema)

    $Items  = Resolve-SchemaRef -Schema $Schema.items
    $Enum   = if ((Get-SchemaType -Schema $Schema) -eq 'array') { $Items.enum } else { $Schema.enum }
    $Enum   = @($Enum | Where-Object { $null -ne $_ } | ForEach-Object { "$_" } | Select-Object -Unique)
    if ($Enum.Count -gt 0 -and ($Enum | Where-Object { $_ -match "[\r\n]" })) { $Enum = @() }

    return ,$Enum
}

function Get-ParameterModel {
    param (
        $Operation,
        [string]$Path
    )

    $Parameters = [System.Collections.Generic.List[object]]::new()

    foreach ($Parameter in @($Operation.parameters)) {

        $Parameter = Resolve-SchemaRef -Schema $Parameter
        if ($null -eq $Parameter) { continue }

        $ApiName    = $Parameter.name
        $In         = $Parameter.in
        $Schema     = Resolve-SchemaRef -Schema $Parameter.schema

        if ($In -notin 'path', 'query') {
            Write-Warning "The [ $In ] parameter [ $ApiName ] of [ $Path ] is not supported & was skipped"
            continue
        }

        $Name = if ($ParameterNameMap.ContainsKey($ApiName)) { $ParameterNameMap[$ApiName] } else { ConvertTo-PascalCase -Text $ApiName }

        if ($In -eq 'query' -and ($CommonParameters -contains $Name -or $AutomaticVariables -contains $Name)) { $Name = $Name + 'Value' }

        $PsType = ConvertTo-PsType -Schema $Schema
        $Enum   = Get-SchemaEnum -Schema $Schema

        # An object that is exploded (style form) sends every key of the hashtable as its own query parameter
        $Explode = ($In -eq 'query') -and ($PsType -eq '[hashtable]') -and ($Parameter.explode -ne $false) -and (-not $Parameter.style -or $Parameter.style -eq 'form')

        $Min = $Schema.minimum
        $Max = $Schema.maximum
        $IsInteger = ($PsType -in '[int64]','[int64[]]') -and ($null -ne $Min) -and ("$Min" -match '^-?\d+$')
        $Range = if ($IsInteger -and ($null -ne $Max) -and ("$Max" -match '^-?\d+$')) { @($Min, $Max) }
                 elseif ($IsInteger) { @($Min, '[int64]::MaxValue') }
                 else { $null }

        $Description = ConvertTo-HelpText -Text $Parameter.description
        if (-not $Description -and $ParameterHelpMap.ContainsKey($ApiName)) { $Description = $ParameterHelpMap[$ApiName] }
        if (-not $Description) { $Description = "Defines the $ApiName value" }
        if ($Explode) {
            $Description += "`n`nEvery key of the hashtable is sent as its own query parameter, such as @{ name = 'eq:Pikachu' }."
            $Description += "`nAn array value is joined with a pipe (|) to match any of the values"
        }
        if ($null -ne $Schema.default -and "$($Schema.default)" -ne '') { $Description += "`n`nDefault value: $($Schema.default)" }

        $Parameters.Add([PSCustomObject]@{
            Name        = $Name
            ApiName     = $ApiName
            In          = $In
            PsType      = $PsType
            Mandatory   = ($In -eq 'path') -or ($Parameter.required -eq $true)
            Enum        = $Enum
            Range       = $Range
            Explode     = $Explode
            Description = $Description
        })

    }

    # A path parameter that the spec does not declare
    foreach ($PathName in ([regex]::Matches($Path, '\{([^}]+)\}') | ForEach-Object { $_.Groups[1].Value })) {
        if (-not ($Parameters | Where-Object { $_.In -eq 'path' -and $_.ApiName -eq $PathName })) {
            $Parameters.Add([PSCustomObject]@{
                Name        = if ($ParameterNameMap.ContainsKey($PathName)) { $ParameterNameMap[$PathName] } else { ConvertTo-PascalCase -Text $PathName }
                ApiName     = $PathName
                In          = 'path'
                PsType      = '[string]'
                Mandatory   = $true
                Enum        = @()
                Range       = $null
                Explode     = $false
                Description = if ($ParameterHelpMap.ContainsKey($PathName)) { $ParameterHelpMap[$PathName] } else { "Defines the $PathName value" }
            })
        }
    }

    $PathParameters = @($Parameters | Where-Object In -eq 'path')

    # A query parameter that shares its name with a path parameter is renamed
    foreach ($Parameter in ($Parameters | Where-Object { $_.In -ne 'path' })) {
        if ($PathParameters | Where-Object { $_.Name -ieq $Parameter.Name }) { $Parameter.Name = $Parameter.Name + 'Filter' }
    }

    $Query = @(Get-OrdinalSortedItem -Items @($Parameters | Where-Object In -eq 'query') -Key { $_.Name.ToLowerInvariant() })

    return [PSCustomObject]@{
        PathParameters      = $PathParameters
        QueryParameters     = $Query
        ExplodeParameters   = @($Query | Where-Object Explode)
        HasPaging           = [bool]($Query | Where-Object { $_.ApiName -eq $PageApiName })
        HasPerPage          = [bool]($Query | Where-Object { $_.ApiName -eq $PageSizeApiName })
        HasFilters          = [bool]($Query | Where-Object Explode)
        RenamedParameters   = @($Query | Where-Object { -not $_.Explode -and ($_.Name.Substring(0,1).ToLowerInvariant() + $_.Name.Substring(1)) -cne $_.ApiName })
        OrderedParameters   = @(
                                $PathParameters
                                $Query | Where-Object Mandatory
                                $Query | Where-Object { -not $_.Mandatory }
                            ) | Where-Object { $_ }
    }
}

function Get-MemberCode {
    # Creates the code that builds the request for one endpoint of a function
    param (
        $Member,
        [string]$Pad
    )

    $Model      = $Member.Model
    $Endpoint   = $Member.Endpoint
    $Lines      = [System.Collections.Generic.List[string]]::new()

    $UriTemplate = $Endpoint.Path
    foreach ($PathParameter in $Model.PathParameters) {
        $UriTemplate = $UriTemplate.Replace("{$($PathParameter.ApiName)}", "`$([System.Uri]::EscapeDataString(`$$($PathParameter.Name)))")
    }
    $Lines.Add("$Pad`$ResourceUri = `"$UriTemplate`"")

    $ExcludeNames = @($Model.PathParameters + $Model.ExplodeParameters | ForEach-Object { "'$($_.Name)'" })
    $UriCall = "$Pad`$UriParameters = Get-$($Prefix)UriParameter -BoundParameter `$PSBoundParameters"
    if ($ExcludeNames.Count) { $UriCall += " -Exclude $($ExcludeNames -join ', ')" }
    if ($Model.RenamedParameters.Count) {
        $UriCall += " -NameMap @{ $(($Model.RenamedParameters | ForEach-Object { "'$($_.Name)' = '$($_.ApiName)'" }) -join '; ') }"
    }
    $Lines.Add($UriCall)

    foreach ($ExplodeParameter in $Model.ExplodeParameters) {
        $Lines.Add("${Pad}if (`$PSBoundParameters.ContainsKey('$($ExplodeParameter.Name)')) { foreach (`$Key in `$$($ExplodeParameter.Name).Keys) { `$UriParameters[`"`$Key`"] = `$$($ExplodeParameter.Name)[`$Key] } }")
    }

    if ($Model.HasPaging -and $Model.HasPerPage) {
        $PerPageName = ($Model.QueryParameters | Where-Object { $_.ApiName -eq $PageSizeApiName } | Select-Object -First 1).Name
        $Lines.Add("${Pad}if (`$AllResults -and -not `$PSBoundParameters.ContainsKey('$PerPageName')) { `$UriParameters['$PageSizeApiName'] = $AllResultsPageSize }")
    }

    return $Lines
}

#EndRegion  [ Helper Functions ]

#Region     [ Read Spec ]

Write-Verbose " - (1/5) - $(Get-Date -Format MM-dd-HH:mm) - Reading OpenAPI spec"

$Spec = Get-Content -Path $JsonSpec -Raw | ConvertFrom-Json -AsHashtable -Depth 100

# The server variables (such as lang) are parameters of every function
$ServerVariables = [System.Collections.Generic.List[object]]::new()
$Server = @($Spec.servers) | Select-Object -First 1
if ($Server -and $Server.variables) {
    foreach ($VariableName in (Get-OrdinalSortedItem -Items @($Server.variables.Keys))) {
        if (-not $ServerVariableMap.ContainsKey($VariableName)) { throw "The server variable [ $VariableName ] is not defined in the ServerVariableMap" }
        $ServerVariables.Add([PSCustomObject]@{
            ApiName     = $VariableName
            Name        = $ServerVariableMap[$VariableName].Name
            Description = $ServerVariableMap[$VariableName].Description
            Enum        = @($Server.variables[$VariableName].enum | Where-Object { $null -ne $_ } | ForEach-Object { "$_" })
            Default     = $Server.variables[$VariableName].default
        })
    }
}

# Private functions, they can not be reused as public function names
$PrivateFiles       = @(Get-OrdinalSortedItem -Items @(Get-ChildItem -Path $PrivatePath -Filter '*.ps1' -Recurse) -Key { $_.FullName -replace '\\', '/' })
$PrivateFunctions   = foreach ($File in $PrivateFiles) {
    $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
    $Defined = $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] }
    foreach ($Function in $Defined) { [PSCustomObject]@{ Name = $Function.Name; File = $File } }
}

$Endpoints          = [System.Collections.Generic.List[object]]::new()
$SkippedEndpoints   = [System.Collections.Generic.List[object]]::new()

foreach ($Path in (Get-OrdinalSortedItem -Items @($Spec.paths.Keys))) {
    foreach ($Method in 'get','post','put','patch','delete','head') {

        $Operation = $Spec.paths[$Path][$Method]
        if (-not $Operation) { continue }

        $Tag        = if ($Operation.tags) { @($Operation.tags)[0] } else { 'Other' }
        $Summary    = ((ConvertTo-HelpText -Text $Operation.summary) -split "`n")[0]
        if ($Summary) { $Summary = $Summary.Substring(0, 1).ToUpperInvariant() + $Summary.Substring(1) }

        # The module is read-only, only GET endpoints get a function
        if ($Method -ne 'get') {
            $SkippedEndpoints.Add([PSCustomObject]@{ Path = $Path; Method = $Method.ToUpper(); Category = ConvertTo-CategoryName -Tag $Tag; Summary = $Summary })
            continue
        }

        $Endpoints.Add([PSCustomObject]@{
            Path        = $Path
            Method      = 'GET'
            Operation   = $Operation
            Tag         = $Tag
            Category    = ConvertTo-CategoryName -Tag $Tag
            Summary     = $Summary
            Verb        = 'Get'
            Function    = $null
            SetName     = $null
            Mapped      = $false
        })

    }
}

foreach ($Endpoint in $Endpoints) {
    $Endpoint | Add-Member -NotePropertyName Model -NotePropertyValue (Get-ParameterModel -Operation $Endpoint.Operation -Path $Endpoint.Path)
}

#EndRegion  [ Read Spec ]

#Region     [ Function Names ]

Write-Verbose " - (2/5) - $(Get-Date -Format MM-dd-HH:mm) - Creating unique function names"

$Reserved = @($PrivateFunctions.Name)

foreach ($Endpoint in $Endpoints) { $Endpoint.Function = "$($Endpoint.Verb)-$Prefix" + (ConvertTo-FunctionNoun -Path $Endpoint.Path -InlineParameters $false) }

# Paths that only differ by a path parameter need the parameter in the name
$Duplicates = $Endpoints | Group-Object -Property Function | Where-Object { $_.Count -gt 1 -or $_.Name -in $Reserved }
foreach ($Group in $Duplicates) {
    foreach ($Endpoint in $Group.Group) { $Endpoint.Function = "$($Endpoint.Verb)-$Prefix" + (ConvertTo-FunctionNoun -Path $Endpoint.Path -InlineParameters $true) }
}

$Duplicates = $Endpoints | Group-Object -Property Function | Where-Object { $_.Count -gt 1 -or $_.Name -in $Reserved }
foreach ($Group in $Duplicates) {
    foreach ($Endpoint in $Group.Group) { $Endpoint.Function = $Endpoint.Function + (ConvertTo-PascalCase -Text $Endpoint.Tag) }
}

#EndRegion  [ Function Names ]

#Region     [ Combine Endpoints ]

Write-Verbose " - (3/5) - $(Get-Date -Format MM-dd-HH:mm) - Combining list & single item endpoints"

# Endpoints in the name map use the defined function name & parameter set
foreach ($Endpoint in $Endpoints) {
    $Key = "$($Endpoint.Method) $($Endpoint.Path)"
    if ($FunctionNameMap.ContainsKey($Key)) {
        $Endpoint.Function  = $FunctionNameMap[$Key].Name
        $Endpoint.SetName   = $FunctionNameMap[$Key].Set
        $Endpoint.Mapped    = $true
    }
}

# Any other endpoint is combined with its single item endpoint, such as /things & /things/{id}
foreach ($Endpoint in ($Endpoints | Where-Object { -not $_.Mapped -and $_.Path -notmatch '\}$' })) {

    $Child = $Endpoints | Where-Object {
        -not $_.Mapped -and -not $_.SetName -and $_.Path -match '^(?<parent>.+)/\{[^/{}]+\}$' -and $Matches['parent'] -eq $Endpoint.Path -and
        $_.Method -eq $Endpoint.Method -and $_.Category -eq $Endpoint.Category
    } | Select-Object -First 1

    if ($Child) {
        $Child.Function     = $Endpoint.Function
        $Child.SetName      = 'ById'
        $Endpoint.SetName   = 'List'
    }

}

$Duplicates = $Endpoints | Where-Object { -not $_.SetName } | Group-Object -Property Function | Where-Object { $_.Count -gt 1 -or $_.Name -in $Reserved }
if ($Duplicates) { throw "Unable to create unique function names for [ $($Duplicates.Name -join ', ') ]" }

$Units = [System.Collections.Generic.List[object]]::new()

foreach ($Group in ($Endpoints | Group-Object -Property Function)) {

    $Members = @($Group.Group | Sort-Object -Stable -Property { if ($_.SetName -eq 'List') { 0 } else { 1 } })

    if ($Members.Count -gt 1) {
        if ($Members | Where-Object { -not $_.SetName }) { throw "Every endpoint of [ $($Group.Name) ] needs a parameter set name" }
        if (($Members.SetName | Select-Object -Unique).Count -ne $Members.Count) { throw "The parameter set names of [ $($Group.Name) ] are not unique" }
        if ($Members[0].SetName -ne 'List') { throw "The combined function [ $($Group.Name) ] needs a 'List' parameter set" }
    }
    else { $Members[0].SetName = $null }

    if ($Group.Name -in $Reserved) { throw "The function name [ $($Group.Name) ] is already used by a private function" }

    $Units.Add([PSCustomObject]@{
        Function    = $Group.Name
        Method      = 'GET'
        Category    = $Members[0].Category
        Members     = @($Members | ForEach-Object { [PSCustomObject]@{ Endpoint = $_; Model = $_.Model; SetName = $_.SetName } })
        Aliases     = @($FunctionAliasMap[$Group.Name] | Where-Object { $_ })
    })

}

$Units = @(Get-OrdinalSortedItem -Items @($Units) -Key { "$($_.Category)|$($_.Function)" })

#EndRegion  [ Combine Endpoints ]

#Region     [ Generate Functions ]

Write-Verbose " - (4/5) - $(Get-Date -Format MM-dd-HH:mm) - Generating [ $($Units.Count) ] functions"

if ($PSCmdlet.ShouldProcess($PublicPath, 'Prepare the public function folder')) {
    if (-not (Test-Path -Path $PublicPath)) { New-Item -Path $PublicPath -ItemType Directory > $null }
}

$GeneratedFiles = [System.Collections.Generic.List[string]]::new()

foreach ($Unit in $Units) {

    $FunctionName   = $Unit.Function
    $Merged         = $Unit.Members.Count -gt 1
    $Members        = $Unit.Members
    $AllModels      = @($Members.Model)

    $AllNames       = @($AllModels.OrderedParameters.Name)
    $PagedMembers   = @($Members | Where-Object { $_.Model.HasPaging })
    $AnyPaging      = $PagedMembers.Count -gt 0

    #Region     [ Help ]

    $Help = [System.Collections.Generic.List[string]]::new()
    $Help.Add('<#')
    $Help.Add('    .SYNOPSIS')
    $Help.Add((Format-HelpBlock -Text (($Members | ForEach-Object { if ($_.Endpoint.Summary) { $_.Endpoint.Summary.TrimEnd('.') } else { "Calls the $($_.Endpoint.Method) method of the $($_.Endpoint.Path) endpoint" } } | Select-Object -Unique) -join ' / ')))
    $Help.Add('')
    $Help.Add('    .DESCRIPTION')

    foreach ($Member in $Members) {

        $Endpoint       = $Member.Endpoint
        $Summary        = if ($Endpoint.Summary) { $Endpoint.Summary } else { "Calls the $($Endpoint.Path) endpoint" }
        $Description    = ConvertTo-HelpText -Text $Endpoint.Operation.description

        $SetPrefix = if ($Merged) { "Parameter set [ $($Member.SetName) ] - " } else { '' }
        $Help.Add((Format-HelpBlock -Text "${SetPrefix}The $FunctionName cmdlet invokes the $($Endpoint.Method) method of the $($Endpoint.Path) endpoint ($($Summary.TrimEnd('.')))"))
        $Help.Add('')
        if ($Description) {
            $Help.Add((Format-HelpBlock -Text $Description))
            $Help.Add('')
        }

        if ($Endpoint.Operation.deprecated -eq $true -or $Endpoint.Operation.summary -match 'DEPRECATED') {
            $Help.Add('        This endpoint is deprecated by TCGdex and may be removed in a future API version')
            $Help.Add('')
        }

    }

    $Help.Add('        Responses are cached in memory for one hour, use -NoCache to send a new request')

    $Documented = @{}
    foreach ($Member in $Members) {
        foreach ($Parameter in $Member.Model.OrderedParameters) {

            if ($Documented.ContainsKey($Parameter.Name)) { continue }
            $Documented[$Parameter.Name] = $true

            $Help.Add('')
            $Help.Add("    .PARAMETER $($Parameter.Name)")
            $Help.Add((Format-HelpBlock -Text $Parameter.Description))

            if ($Parameter.Enum.Count -gt 0 -and $Parameter.Enum.Count -le 25) {
                $Help.Add('')
                $Help.Add('        Allowed values:')
                $Help.Add("        $(($Parameter.Enum | ForEach-Object { "'$_'" }) -join ', ')")
            }
            elseif ($Parameter.Enum.Count -gt 25) {
                $Help.Add('')
                $Help.Add("        Allowed values: $($Parameter.Enum.Count) values are accepted, use tab completion to view them")
            }

            if ($Parameter.PsType -like '*[[]]') {
                $Help.Add('')
                $Help.Add('        Accepts multiple values which are sent to the API as a pipe (|) separated list')
            }

        }
    }

    foreach ($ServerVariable in $ServerVariables) {
        $Help.Add('')
        $Help.Add("    .PARAMETER $($ServerVariable.Name)")
        $Help.Add((Format-HelpBlock -Text $ServerVariable.Description))
        if ($ServerVariable.Enum.Count) {
            $Help.Add('')
            $Help.Add('        Allowed values:')
            $Help.Add("        $(($ServerVariable.Enum | ForEach-Object { "'$_'" }) -join ', ')")
        }
    }

    if ($AnyPaging) {
        $Help.Add('')
        $Help.Add('    .PARAMETER AllResults')
        $Help.Add('        Returns all items from the endpoint by requesting every page of the results')
        if ($PagedMembers | Where-Object { $_.Model.HasPerPage }) {
            $Help.Add('')
            $Help.Add("        When ItemsPerPage is not defined $AllResultsPageSize items are requested with each page")
        }
    }

    $Help.Add('')
    $Help.Add('    .PARAMETER NoCache')
    $Help.Add('        Sends a new request instead of returning a cached response, the response is not cached')

    $FirstExample = $true
    foreach ($Member in $Members) {

        $Endpoint   = $Member.Endpoint
        $Model      = $Member.Model

        $MandatorySplat = ($Model.OrderedParameters | Where-Object Mandatory | ForEach-Object {
            if ($_.PsType -like '*[[]]' -and -not $_.Enum) { "-$($_.Name) $(Get-SampleValue -Parameter $_), $(Get-SampleValue -Parameter $_)" }
            else { "-$($_.Name) $(Get-SampleValue -Parameter $_)" }
        }) -join ' '

        $BaseCommand = (@($FunctionName, $MandatorySplat) | Where-Object { $_ }) -join ' '

        $Help.Add('')
        $Help.Add('    .EXAMPLE')
        $Help.Add("        $BaseCommand")
        $Help.Add('')
        $Help.Add("        Returns the result of the $($Endpoint.Path) endpoint")

        if ($FirstExample -and $ServerVariables.Count) {
            $Help.Add('')
            $Help.Add('    .EXAMPLE')
            $Help.Add("        $BaseCommand -Language 'fr'")
            $Help.Add('')
            $Help.Add("        Returns the result of the $($Endpoint.Path) endpoint in French")
            $FirstExample = $false
        }

        if ($Model.HasFilters) {
            $FilterName     = ($Model.ExplodeParameters | Select-Object -First 1).Name
            $FilterExample  = if ($FilterExampleMap.ContainsKey($Endpoint.Path)) { $FilterExampleMap[$Endpoint.Path] } else { $DefaultFilterExample }
            $Help.Add('')
            $Help.Add('    .EXAMPLE')
            $Help.Add("        $BaseCommand -$FilterName $FilterExample -SortField 'name' -SortOrder 'ASC'")
            $Help.Add('')
            $Help.Add("        Returns the filtered result of the $($Endpoint.Path) endpoint sorted by name")
        }

        if ($Model.HasPaging -and $Model.HasPerPage) {
            $Help.Add('')
            $Help.Add('    .EXAMPLE')
            $Help.Add("        $BaseCommand -Page 2 -ItemsPerPage 10")
            $Help.Add('')
            $Help.Add("        Returns the second page of 10 items from the $($Endpoint.Path) endpoint")
        }

        if ($Model.HasPaging) {
            $Help.Add('')
            $Help.Add('    .EXAMPLE')
            $Help.Add("        $BaseCommand -AllResults")
            $Help.Add('')
            $Help.Add("        Returns every item from the $($Endpoint.Path) endpoint by requesting every page of the results")
        }

    }

    $Help.Add('')
    $Help.Add('    .NOTES')

    foreach ($Member in $Members) {
        $Help.Add("        Endpoint : $($Member.Endpoint.Method) $($Member.Endpoint.Path)")
    }

    $Help.Add('')
    $Help.Add('    .LINK')
    $Help.Add("        $GithubPageUri/site/$($Unit.Category)/$FunctionName.html")
    $Help.Add('#>')

    #EndRegion  [ Help ]

    #Region     [ Code ]

    $Binding = @()
    if ($Merged) { $Binding += "DefaultParameterSetName = 'List'" }

    $Code = [System.Collections.Generic.List[string]]::new()
    $Code.Add("function $FunctionName {")
    foreach ($Line in $Help) { $Code.Add($Line) }
    $Code.Add('')
    $Code.Add("    [CmdletBinding($($Binding -join ', '))]")
    if ($Unit.Aliases.Count) { $Code.Add("    [Alias($(($Unit.Aliases | ForEach-Object { "'$_'" }) -join ', '))]") }
    $Code.Add('    param (')

    $ParamLines = [System.Collections.Generic.List[string]]::new()

    # A parameter that is in more than one parameter set is only declared once
    $Declared = [ordered]@{}
    foreach ($Member in $Members) {
        $Position = 0
        foreach ($Parameter in $Member.Model.OrderedParameters) {
            $Key = $Parameter.Name.ToLowerInvariant()
            if (-not $Declared.Contains($Key)) { $Declared[$Key] = [System.Collections.Generic.List[object]]::new() }
            $Declared[$Key].Add([PSCustomObject]@{ Member = $Member; Parameter = $Parameter; Position = $(if ($Parameter.In -eq 'path') { $Position++; $Position - 1 }) })
        }
    }

    # Path parameters are listed first
    foreach ($Entries in ($Declared.Values | Sort-Object -Stable -Property { if ($_ | Where-Object { $_.Parameter.In -eq 'path' }) { 0 } else { 1 } })) {

        $First  = $Entries[0].Parameter
        $Lines  = [System.Collections.Generic.List[string]]::new()

        if (($Entries.Parameter.PsType | Select-Object -Unique).Count -gt 1) {
            throw "The parameter [ $($First.Name) ] of [ $FunctionName ] uses different types in its parameter sets"
        }

        foreach ($Entry in $Entries) {

            $SetText = if ($Entry.Member.SetName) { ", ParameterSetName = '$($Entry.Member.SetName)'" } else { '' }

            if ($Entry.Parameter.In -eq 'path') {
                $Lines.Add("        [Parameter(Mandatory = `$true, Position = $($Entry.Position), ValueFromPipelineByPropertyName = `$true$SetText)]")
            }
            else {
                $Lines.Add("        [Parameter(Mandatory = `$$($Entry.Parameter.Mandatory.ToString().ToLower())$SetText)]")
            }

        }

        $ParameterAliases = [System.Collections.Generic.List[string]]::new()

        # The single path parameter of a parameter set can also be used as -Id (the 1.x parameter name)
        $PathEntry = $Entries | Where-Object { $_.Parameter.In -eq 'path' } | Select-Object -First 1
        if ($PathEntry) {
            $PathParameter = $PathEntry.Parameter
            if ($PathEntry.Member.Model.PathParameters.Count -eq 1 -and $PathParameter.Name -ine 'id' -and -not ($AllNames | Where-Object { $_ -ieq 'id' })) { $ParameterAliases.Add("'Id'") }
        }
        # The API name is an alias when it is a valid PowerShell parameter name
        if ($First.ApiName -and $First.Name -ine $First.ApiName -and $First.ApiName -match '^[A-Za-z][A-Za-z0-9]*$') { $ParameterAliases.Add("'$($First.ApiName)'") }
        foreach ($Alias in @($ParameterAliasMap["$FunctionName|$($First.Name)"] | Where-Object { $_ })) { $ParameterAliases.Add("'$Alias'") }
        if ($ParameterAliases.Count) { $Lines.Add("        [Alias($($ParameterAliases -join ', '))]") }

        if ($PathEntry) { $Lines.Add('        [ValidateNotNullOrEmpty()]') }
        elseif ($Entries | Where-Object { $_.Parameter.Mandatory -and $_.Parameter.PsType -in '[string]', '[string[]]' }) { $Lines.Add('        [ValidateNotNullOrEmpty()]') }

        if ($First.Enum.Count -gt 0) { $Lines.Add("        [ValidateSet($(($First.Enum | ForEach-Object { "'" + ($_ -replace "'", "''") + "'" }) -join ', '))]") }
        if ($First.Range) { $Lines.Add("        [ValidateRange($($First.Range[0]), $($First.Range[1]))]") }

        $Lines.Add("        $($First.PsType)`$$($First.Name)")
        $ParamLines.Add(($Lines -join "`n"))

    }

    foreach ($ServerVariable in $ServerVariables) {
        $Lines = [System.Collections.Generic.List[string]]::new()
        $Lines.Add('        [Parameter(Mandatory = $false)]')
        if ($ServerVariable.Enum.Count) { $Lines.Add("        [ValidateSet($(($ServerVariable.Enum | ForEach-Object { "'" + ($_ -replace "'", "''") + "'" }) -join ', '))]") }
        else { $Lines.Add('        [ValidateNotNullOrEmpty()]') }
        $Lines.Add("        [string]`$$($ServerVariable.Name)")
        $ParamLines.Add(($Lines -join "`n"))
    }

    if ($AnyPaging) {
        $Lines = foreach ($PagedMember in $PagedMembers) {
            $SetText = if ($PagedMember.SetName) { ", ParameterSetName = '$($PagedMember.SetName)'" } else { '' }
            "        [Parameter(Mandatory = `$false$SetText)]"
        }
        $ParamLines.Add((@($Lines) + "        [Alias('AllPages')]" + '        [switch]$AllResults') -join "`n")
    }

    $ParamLines.Add("        [Parameter(Mandatory = `$false)]`n        [switch]`$NoCache")

    $Code.Add(($ParamLines -join ",`n`n"))
    $Code.Add('    )')
    $Code.Add('')
    $Code.Add('    begin {')
    $Code.Add('')
    $Code.Add('        $FunctionName   = $MyInvocation.InvocationName')
    $Code.Add('        $ParameterName  = $FunctionName + ''_Parameters'' -replace ''-'',''_''')
    $Code.Add('')
    $Code.Add('    }')
    $Code.Add('')
    $Code.Add('    process {')
    $Code.Add('')
    $Code.Add('        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"')
    $Code.Add('')

    if ($Merged) {

        $Code.Add('        switch ($PSCmdlet.ParameterSetName) {')
        foreach ($Member in ($Members | Sort-Object -Stable -Property { $_.SetName -eq 'List' })) {
            $Label = if ($Member.SetName -eq 'List') { 'default' } else { "'$($Member.SetName)'" }
            $Code.Add("            $Label {")
            foreach ($Line in (Get-MemberCode -Member $Member -Pad '                ')) { $Code.Add($Line) }
            $Code.Add('            }')
        }
        $Code.Add('        }')

    }
    else {
        foreach ($Line in (Get-MemberCode -Member $Members[0] -Pad '        ')) { $Code.Add($Line) }
    }

    $Code.Add('')
    $Code.Add('        $InvokeParams = @{')
    $Code.Add("            Method      = '$($Unit.Method)'")
    $Code.Add('            ResourceURI = $ResourceUri')
    $Code.Add('            UriFilter   = $UriParameters')
    if ($AnyPaging) { $Code.Add('            AllResults  = $AllResults') }
    $Code.Add('            NoCache     = $NoCache')
    $Code.Add('        }')
    foreach ($ServerVariable in $ServerVariables) {
        $Code.Add("        if (`$PSBoundParameters.ContainsKey('$($ServerVariable.Name)')) { `$InvokeParams.$($ServerVariable.Name) = `$$($ServerVariable.Name) }")
    }

    $Code.Add('')
    $Code.Add('        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false')
    $Code.Add('')
    $Code.Add("        return Invoke-$($Prefix)Request @InvokeParams")
    $Code.Add('')
    $Code.Add('    }')
    $Code.Add('')
    $Code.Add('    end {}')
    $Code.Add('')
    $Code.Add('}')

    #EndRegion  [ Code ]

    $FolderPath = Join-Path -Path $PublicPath -ChildPath $Unit.Category
    $FilePath   = Join-Path -Path $FolderPath -ChildPath "$FunctionName.ps1"

    if ($PSCmdlet.ShouldProcess($FilePath, 'Create public function')) {
        if (-not (Test-Path -Path $FolderPath)) { New-Item -Path $FolderPath -ItemType Directory > $null }
        [System.IO.File]::WriteAllText($FilePath, (($Code -join "`n") + "`n"), $Utf8NoBom)
    }

    $GeneratedFiles.Add($FilePath)

}

# Nothing is deleted. Files that are no longer generated (such as functions of an older spec) are moved to the archive folder
# because ModuleBuilder would add every file in the Public folder to the built module
$GeneratedSet = [System.Collections.Generic.HashSet[string]]::new([string[]]@($GeneratedFiles), [System.StringComparer]::OrdinalIgnoreCase)
$StaleFiles   = @(Get-ChildItem -Path $PublicPath -Recurse -File -ErrorAction SilentlyContinue | Where-Object { -not $GeneratedSet.Contains($_.FullName) })

foreach ($StaleFile in $StaleFiles) {

    $ArchiveFile = Join-Path -Path $ArchivePath -ChildPath $StaleFile.FullName.Substring($ModulePath.Length + 1)

    if ($PSCmdlet.ShouldProcess($StaleFile.FullName, "Move to [ $ArchiveFile ]")) {
        New-Item -Path (Split-Path -Path $ArchiveFile -Parent) -ItemType Directory -Force > $null
        Move-Item -Path $StaleFile.FullName -Destination $ArchiveFile -Force
    }

}

if ($StaleFiles.Count) { Write-Verbose " -       - Moved [ $($StaleFiles.Count) ] files that are no longer generated to [ $ArchivePath ]" }

#EndRegion  [ Generate Functions ]

#Region     [ Manifest & CSV ]

Write-Verbose " - (5/5) - $(Get-Date -Format MM-dd-HH:mm) - Updating module manifest & endpoints.csv"

$ModuleFileEntries = @(
    foreach ($File in $PrivateFiles) { 'Private/' + (($File.FullName.Substring($ModulePath.Length + 1)) -replace '^Private[\\/]', '' -replace '\\', '/') }
    foreach ($File in (Get-OrdinalSortedItem -Items @($GeneratedFiles) -Key { $_ -replace '\\', '/' })) { 'Public/' + (($File.Substring($PublicPath.Length + 1)) -replace '\\', '/') }
)

$NestedModules      = ($ModuleFileEntries | ForEach-Object { "                    '$_'" }) -join ",`n"
$ExportedFunctions  = (@(Get-OrdinalSortedItem -Items @((@($PrivateFunctions.Name) + @($Units.Function) | Select-Object -Unique))) | ForEach-Object { "        '$_'" }) -join ",`n"

$PrivateAliases = foreach ($File in $PrivateFiles) {
    $Ast = [System.Management.Automation.Language.Parser]::ParseFile($File.FullName, [ref]$null, [ref]$null)
    $Defined = $Ast.EndBlock.Statements | Where-Object { $_ -is [System.Management.Automation.Language.FunctionDefinitionAst] }
    foreach ($Function in $Defined) {
        foreach ($Attribute in $Function.Body.ParamBlock.Attributes | Where-Object { $_.TypeName.Name -eq 'Alias' }) {
            foreach ($Argument in $Attribute.PositionalArguments) { $Argument.Value }
        }
    }
}

$AllAliases         = @(@($PrivateAliases) + @($Units.Aliases) | Where-Object { $_ } | Select-Object -Unique)
$ExportedAliases    = (@(Get-OrdinalSortedItem -Items $AllAliases) | ForEach-Object { "        '$_'" }) -join ",`n"

if ($PSCmdlet.ShouldProcess($ManifestPath, 'Update NestedModules, FunctionsToExport, & AliasesToExport')) {

    $Manifest = [System.IO.File]::ReadAllText($ManifestPath)

    $Manifest = [regex]::Replace($Manifest, '(?s)    NestedModules = .*?(?=\r?\n\r?\n    # Functions to export)', "    NestedModules = @(`n$NestedModules`n    )")
    $Manifest = [regex]::Replace($Manifest, '(?s)    FunctionsToExport = .*?(?=\r?\n\r?\n    # Cmdlets to export)', "    FunctionsToExport = @(`n$ExportedFunctions`n    )")
    $Manifest = [regex]::Replace($Manifest, '(?s)    AliasesToExport = .*?(?=\r?\n\r?\n    # List of all modules)', "    AliasesToExport = @(`n$ExportedAliases`n    )")

    [System.IO.File]::WriteAllText($ManifestPath, $Manifest, $Utf8NoBom)

}

# endpoints.csv
$CsvRows = [System.Collections.Generic.List[object]]::new()

foreach ($Function in (Get-OrdinalSortedItem -Items @($PrivateFunctions) -Key { $_.File.FullName -replace '\\', '/' })) {

    $Method = switch -Regex ($Function.Name) {
        '^(Get|Test|Invoke|ConvertTo|Import)-'          { 'GET' }
        '^(Remove|Clear)-'                              { 'DELETE' }
        default                                         { 'PUT' }
    }

    $CsvRows.Add([PSCustomObject]@{ Category = 'Internal'; EndpointUri = ''; Method = $Method; Function = $Function.Name; Example = 'N/A'; Complete = 'Yes'; Notes = '' })

}

# The category of a combined function (such as Get-TCGdexCard & /sets/{set}/{cardLocalId}) is the category of the function
$UnitCategory = @{}
foreach ($Unit in $Units) { $UnitCategory[$Unit.Function] = $Unit.Category }

foreach ($Endpoint in (Get-OrdinalSortedItem -Items @($Endpoints) -Key { $_.Path })) {

    $Endpoint.Category = $UnitCategory[$Endpoint.Function]

    $Notes = [System.Collections.Generic.List[string]]::new()

    if ($Endpoint.SetName) { $Notes.Add("Parameter set $($Endpoint.SetName)") }
    if ($Endpoint.Model.HasPaging) { $Notes.Add('Paged') }

    $Example = if ($ExampleMap.ContainsKey($Endpoint.Function)) { $ExampleMap[$Endpoint.Function] } else { '' }

    $CsvRows.Add([PSCustomObject]@{ Category = $Endpoint.Category; EndpointUri = $Endpoint.Path; Method = $Endpoint.Method; Function = $Endpoint.Function; Example = $Example; Complete = 'Yes'; Notes = ($Notes -join '; ') })

}

# The module is read-only, endpoints that do not use GET are tracked without a function
foreach ($Endpoint in (Get-OrdinalSortedItem -Items @($SkippedEndpoints) -Key { "$($_.Path)|$($_.Method)" })) {
    $CsvRows.Add([PSCustomObject]@{ Category = $Endpoint.Category; EndpointUri = $Endpoint.Path; Method = $Endpoint.Method; Function = ''; Example = ''; Complete = 'No'; Notes = 'Not generated (read-only module)' })
}

if ($PSCmdlet.ShouldProcess($CsvPath, 'Update endpoints.csv')) {
    # Written with LF line endings on every platform so that the generated file is identical on Windows, Linux, & macOS
    $CsvText = (@($CsvRows | ConvertTo-Csv -NoTypeInformation -UseQuotes AsNeeded) -join "`n") + "`n"
    [System.IO.File]::WriteAllText($CsvPath, $CsvText, $Utf8NoBom)
}

#EndRegion  [ Manifest & CSV ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''

$TimeToComplete = New-TimeSpan -Start $StartDate -End (Get-Date)
Write-Verbose 'Time to complete'
Write-Verbose ($TimeToComplete | Select-Object * -ExcludeProperty Ticks,Total*,Milli* | Out-String)

$MergedCount    = @($Units | Where-Object { $_.Members.Count -gt 1 }).Count

Write-Output "Generated [ $($Units.Count) ] functions ([ $MergedCount ] combined) across [ $(($Units.Category | Select-Object -Unique).Count) ] categories, tracked [ $($Endpoints.Count) ] GET endpoints & [ $($SkippedEndpoints.Count) ] other endpoints"
