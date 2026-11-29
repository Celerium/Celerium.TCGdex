function Get-TCGdexSet {
<#
    .SYNOPSIS
        Get all sets / Find set by ID

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexSet cmdlet invokes the GET method of the /sets endpoint (Get all sets)

        Lists all Pokemon TCG sets with basic information, with support for filtering, sorting, and pagination

        Parameter set [ ById ] - The Get-TCGdexSet cmdlet invokes the GET method of the /sets/{set} endpoint (Find set by ID)

        Returns detailed information about a specific set, including its card list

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

    .PARAMETER SetId
        ID of set to return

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
        Get-TCGdexSet

        Returns the result of the /sets endpoint

    .EXAMPLE
        Get-TCGdexSet -Language 'fr'

        Returns the result of the /sets endpoint in French

    .EXAMPLE
        Get-TCGdexSet -Filters @{ name = 'Darkness' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /sets endpoint sorted by name

    .EXAMPLE
        Get-TCGdexSet -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /sets endpoint

    .EXAMPLE
        Get-TCGdexSet -AllResults

        Returns every item from the /sets endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexSet -SetId 'swsh3'

        Returns the result of the /sets/{set} endpoint

    .NOTES
        Endpoint : GET /sets
        Endpoint : GET /sets/{set}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Sets/Get-TCGdexSet.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id', 'set')]
        [ValidateNotNullOrEmpty()]
        [string]$SetId,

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
                $ResourceUri = "/sets/$([System.Uri]::EscapeDataString($SetId))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'SetId'
            }
            default {
                $ResourceUri = "/sets"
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
