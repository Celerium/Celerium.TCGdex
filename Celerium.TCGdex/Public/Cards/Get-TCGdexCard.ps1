function Get-TCGdexCard {
<#
    .SYNOPSIS
        Fetch the list of cards / Find card by ID / Find card by set and local ID

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexCard cmdlet invokes the GET method of the /cards endpoint (Fetch the list of cards)

        Returns a list of all cards, with support for filtering, sorting, and pagination

        Parameter set [ ById ] - The Get-TCGdexCard cmdlet invokes the GET method of the /cards/{cardId} endpoint (Find card by ID)

        Returns detailed information about a specified card

        Parameter set [ BySet ] - The Get-TCGdexCard cmdlet invokes the GET method of the /sets/{set}/{cardLocalId} endpoint (Find card by set and local ID)

        Returns detailed information about a specific card identified by its set and local ID within that set

        Responses are cached in memory for one hour, use -NoCache to send a new request

    .PARAMETER Filters
        Filter results by field value.

        Supports various operators:
        - Default/'like:' - Laxist equality (contains, case insensitive)
        - 'not:'/'notlike:' - Laxist inequality
        - 'eq:' - Strict equality
        - 'neq:' - Strict inequality
        - 'gte:' - Greater than or equal (numbers)
        - 'lte:' - Less than or equal (numbers)
        - 'gt:' - Greater than (numbers)
        - 'lt:' - Less than (numbers)
        - 'null:' - Field is null
        - 'notnull:' - Field is not null
        - Multiple values with '|' (e.g., 'name=eq:Furret|Pikachu')

        Every key of the hashtable is sent as its own query parameter, such as @{ name = 'eq:Pikachu' }.
        An array value is joined with a pipe (|) to match any of the values

    .PARAMETER ItemsPerPage
        Number of items per page (applied when pagination:page is used)

        Default value: 100

    .PARAMETER Page
        Page number for paginated results

        Default value: 1

    .PARAMETER SortField
        Field to sort results by (overrides default sorting)

    .PARAMETER SortOrder
        Order to sort results (ASC or DESC)

        Allowed values:
        'ASC', 'DESC'

    .PARAMETER CardId
        ID of card to return

    .PARAMETER SetId
        The ID or name of the set, such as swsh3

    .PARAMETER LocalId
        The local ID (number) of the card in its set, such as 136

    .PARAMETER Language
        The language of the data to return

        When not defined the module language is used, see Add-TCGdexLanguage & Get-TCGdexLanguage (default: en)

        Allowed values:
        'en', 'fr', 'es', 'es-mx', 'it', 'pt', 'pt-br', 'pt-pt', 'zh-cn', 'zh-tw', 'ja', 'ko', 'th'

    .PARAMETER AllResults
        Returns all items from the endpoint by requesting every page of the results

        When ItemsPerPage is not defined 100 items are requested with each page

    .PARAMETER NoCache
        Sends a new request instead of returning a cached response, the response is not cached

    .EXAMPLE
        Get-TCGdexCard

        Returns the result of the /cards endpoint

    .EXAMPLE
        Get-TCGdexCard -Language 'fr'

        Returns the result of the /cards endpoint in French

    .EXAMPLE
        Get-TCGdexCard -Filters @{ name = 'eq:Pikachu'; hp = 'gte:60' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /cards endpoint sorted by name

    .EXAMPLE
        Get-TCGdexCard -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /cards endpoint

    .EXAMPLE
        Get-TCGdexCard -AllResults

        Returns every item from the /cards endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexCard -CardId 'swsh3-136'

        Returns the result of the /cards/{cardId} endpoint

    .EXAMPLE
        Get-TCGdexCard -SetId 'swsh3' -LocalId '136'

        Returns the result of the /sets/{set}/{cardLocalId} endpoint

    .NOTES
        Endpoint : GET /cards
        Endpoint : GET /cards/{cardId}
        Endpoint : GET /sets/{set}/{cardLocalId}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Cards/Get-TCGdexCard.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$CardId,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'BySet')]
        [Alias('set')]
        [ValidateNotNullOrEmpty()]
        [string]$SetId,

        [Parameter(Mandatory = $true, Position = 1, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'BySet')]
        [Alias('cardLocalId')]
        [ValidateNotNullOrEmpty()]
        [string]$LocalId,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [hashtable]$Filters,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$ItemsPerPage,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [string]$SortField,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [ValidateSet('ASC', 'DESC')]
        [string]$SortOrder,

        [Parameter(Mandatory = $false)]
        [ValidateSet('en', 'fr', 'es', 'es-mx', 'it', 'pt', 'pt-br', 'pt-pt', 'zh-cn', 'zh-tw', 'ja', 'ko', 'th')]
        [string]$Language,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [Alias('AllPages')]
        [switch]$AllResults,

        [Parameter(Mandatory = $false)]
        [switch]$NoCache
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        switch ($PSCmdlet.ParameterSetName) {
            'ById' {
                $ResourceUri = "/cards/$([System.Uri]::EscapeDataString($CardId))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'CardId'
            }
            'BySet' {
                $ResourceUri = "/sets/$([System.Uri]::EscapeDataString($SetId))/$([System.Uri]::EscapeDataString($LocalId))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'SetId', 'LocalId'
            }
            default {
                $ResourceUri = "/cards"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
        }

        $InvokeParams = @{
            Method      = 'GET'
            ResourceURI = $ResourceUri
            UriFilter   = $UriParameters
            AllResults  = $AllResults
            NoCache     = $NoCache
        }
        if ($PSBoundParameters.ContainsKey('Language')) { $InvokeParams.Language = $Language }

        Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false -WhatIf:$false

        return Invoke-TCGdexRequest @InvokeParams

    }

    end {}

}
