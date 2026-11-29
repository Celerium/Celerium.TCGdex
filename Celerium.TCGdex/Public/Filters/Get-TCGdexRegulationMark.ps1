function Get-TCGdexRegulationMark {
<#
    .SYNOPSIS
        Get all regulation marks / Get cards by regulation mark

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexRegulationMark cmdlet invokes the GET method of the /regulation-marks endpoint (Get all regulation marks)

        Returns a list of all regulation marks on cards, with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexRegulationMark cmdlet invokes the GET method of the /regulation-marks/{regulation-mark} endpoint (Get cards by regulation mark)

        Returns cards with the specified regulation mark, with support for filtering, sorting, and pagination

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

    .PARAMETER RegulationMark
        The regulation mark of the cards to return, such as D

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
        Get-TCGdexRegulationMark

        Returns the result of the /regulation-marks endpoint

    .EXAMPLE
        Get-TCGdexRegulationMark -Language 'fr'

        Returns the result of the /regulation-marks endpoint in French

    .EXAMPLE
        Get-TCGdexRegulationMark -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /regulation-marks endpoint

    .EXAMPLE
        Get-TCGdexRegulationMark -AllResults

        Returns every item from the /regulation-marks endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexRegulationMark -RegulationMark 'D'

        Returns the result of the /regulation-marks/{regulation-mark} endpoint

    .EXAMPLE
        Get-TCGdexRegulationMark -RegulationMark 'D' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /regulation-marks/{regulation-mark} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexRegulationMark -RegulationMark 'D' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /regulation-marks/{regulation-mark} endpoint

    .EXAMPLE
        Get-TCGdexRegulationMark -RegulationMark 'D' -AllResults

        Returns every item from the /regulation-marks/{regulation-mark} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /regulation-marks
        Endpoint : GET /regulation-marks/{regulation-mark}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexRegulationMark.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$RegulationMark,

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
                $ResourceUri = "/regulation-marks/$([System.Uri]::EscapeDataString($RegulationMark))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'RegulationMark', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/regulation-marks"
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
