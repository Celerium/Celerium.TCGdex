function Get-TCGdexTrainerType {
<#
    .SYNOPSIS
        Get all trainer types / Get cards by trainer type

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexTrainerType cmdlet invokes the GET method of the /trainer-types endpoint (Get all trainer types)

        Returns a list of all trainer card types, with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexTrainerType cmdlet invokes the GET method of the /trainer-types/{trainer-type} endpoint (Get cards by trainer type)

        Returns cards with the specified trainer type, with support for filtering, sorting, and pagination

        Responses are cached in memory for one hour, use -NoCache to send a new request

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

    .PARAMETER TrainerType
        The trainer type of the cards to return, such as Supporter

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
        Get-TCGdexTrainerType

        Returns the result of the /trainer-types endpoint

    .EXAMPLE
        Get-TCGdexTrainerType -Language 'fr'

        Returns the result of the /trainer-types endpoint in French

    .EXAMPLE
        Get-TCGdexTrainerType -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /trainer-types endpoint

    .EXAMPLE
        Get-TCGdexTrainerType -AllResults

        Returns every item from the /trainer-types endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexTrainerType -TrainerType 'Supporter'

        Returns the result of the /trainer-types/{trainer-type} endpoint

    .EXAMPLE
        Get-TCGdexTrainerType -TrainerType 'Supporter' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /trainer-types/{trainer-type} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexTrainerType -TrainerType 'Supporter' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /trainer-types/{trainer-type} endpoint

    .EXAMPLE
        Get-TCGdexTrainerType -TrainerType 'Supporter' -AllResults

        Returns every item from the /trainer-types/{trainer-type} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /trainer-types
        Endpoint : GET /trainer-types/{trainer-type}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexTrainerType.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$TrainerType,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$ItemsPerPage,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
        [ValidateRange(1, [int64]::MaxValue)]
        [int64]$Page,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
        [string]$SortField,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
        [ValidateSet('ASC', 'DESC')]
        [string]$SortOrder,

        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
        [hashtable]$Filters,

        [Parameter(Mandatory = $false)]
        [ValidateSet('en', 'fr', 'es', 'es-mx', 'it', 'pt', 'pt-br', 'pt-pt', 'zh-cn', 'zh-tw', 'ja', 'ko', 'th')]
        [string]$Language,

        [Parameter(Mandatory = $false, ParameterSetName = 'List')]
        [Parameter(Mandatory = $false, ParameterSetName = 'ById')]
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
                $ResourceUri = "/trainer-types/$([System.Uri]::EscapeDataString($TrainerType))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'TrainerType', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/trainer-types"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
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
