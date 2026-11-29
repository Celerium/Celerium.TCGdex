function Invoke-TCGdexRequest {
<#
    .SYNOPSIS
        Makes an API request to the TCGdex API

    .DESCRIPTION
        The Invoke-TCGdexRequest cmdlet invokes an API request to the TCGdex API

        This is an internal function that is used by all public functions

        The TCGdex API is a public read-only API, only GET requests are sent and no API key is used.
        The request uri is built from the base URI, the language, & the resource uri:

            <BaseURI>/<Language>/<ResourceURI>?<UriFilter>
            https://api.tcgdex.net/v2/en/cards?name=eq%3APikachu

        Successful responses are cached in memory for one hour by request uri, use -NoCache to
        neither read from nor write to the cache. Failed requests (429 & 5xx) are retried

    .PARAMETER Method
        Defines the type of API method to use

        Allowed values:
        'GET'

    .PARAMETER ResourceURI
        Defines the resource uri (url) path to use when creating the API call

        The path is appended to the base URI & language, such as /cards or /sets/swsh3

    .PARAMETER UriFilter
        Hashtable of query string parameters to append to the resource uri

        Use the API names of the parameters, such as name, sort:field, or pagination:page.
        Arrays are joined with a pipe (|) which TCGdex uses to match any of the values

    .PARAMETER Language
        Defines the language of the data to return

        When not defined the language set by Add-TCGdexLanguage (default: en) is used

    .PARAMETER AllResults
        Returns all items from an endpoint by requesting every page (pagination:page) of the results

        When pagination:itemsPerPage is not defined 100 items are requested with each page

    .PARAMETER NoCache
        Neither reads from nor writes to the in-memory response cache

    .EXAMPLE
        Invoke-TCGdexRequest -ResourceURI '/cards' -UriFilter @{ name = 'eq:Pikachu' }

        Returns the cards named Pikachu

    .EXAMPLE
        Invoke-TCGdexRequest -ResourceURI '/sets' -UriFilter @{ 'pagination:itemsPerPage' = 50 } -AllResults

        Returns every set by requesting every page of the results

    .EXAMPLE
        Invoke-TCGdexRequest -ResourceURI '/cards/swsh3-136' -Language 'fr' -NoCache

        Returns the French data of a card without using the response cache

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Invoke-TCGdexRequest.html
#>

    [CmdletBinding()]
    [Alias('Get-TCGdexResource')]
    param (
        [Parameter()]
        [ValidateSet('GET')]
        [string]$Method = 'GET',

        [Parameter(Mandatory = $true)]
        [Alias('Resource')]
        [ValidateNotNullOrEmpty()]
        [string]$ResourceURI,

        [Parameter()]
        [Alias('Filters')]
        [hashtable]$UriFilter,

        [Parameter()]
        [ValidatePattern('^[A-Za-z]{2,3}(-[A-Za-z]{2,4})?$')]
        [string]$Language,

        [Parameter()]
        [Alias('AllPages')]
        [switch]$AllResults,

        [Parameter()]
        [switch]$NoCache
    )

    begin {

        $FunctionName   = $MyInvocation.InvocationName
        $ParameterName  = $FunctionName + '_Parameters' -replace '-','_'

        $PageKey        = 'pagination:page'
        $PageSizeKey    = 'pagination:itemsPerPage'
        $DefaultSize    = 100
        $MaxPages       = 10000

        $BaseUri = Get-TCGdexBaseURI -WarningAction SilentlyContinue
        if (-not $BaseUri) {
            throw "No base uri found, please run Add-TCGdexBaseURI to continue"
        }

        if (-not $Language) {
            $Language = if ($TCGdexModuleLanguage) { $TCGdexModuleLanguage } else { 'en' }
        }

        # Windows PowerShell does not always negotiate TLS 1.2 by default
        if ($PSEdition -eq 'Desktop') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        }

        $ResourceURI = '/' + $ResourceURI.TrimStart('/')

        if ($null -eq (Get-Variable -Name 'TCGdexModuleResponseCache' -Scope Global -ErrorAction SilentlyContinue)) {
            Set-Variable -Name 'TCGdexModuleResponseCache' -Value @{} -Scope Global -Force
        }

        function Get-PageItem {
            # A collection endpoint returns an array, the string endpoints (such as /types/{type}) return the matching cards in a cards property
            param ($Response)

            if ($Response -is [System.Management.Automation.PSCustomObject] -and $Response.PSObject.Properties['cards']) { return ,@($Response.cards) }
            return ,@($Response)
        }

    }

    process {

        Write-Verbose "[ $FunctionName ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        $AllItems       = [System.Collections.Generic.List[object]]::new()
        $LastResponse   = $null
        $PreviousFirst  = $null
        $MorePages      = $false
        $PageCount      = 0

        $Filter = @{}
        foreach ($Key in $UriFilter.Keys) { $Filter[$Key] = $UriFilter[$Key] }

        if ($AllResults -and -not $Filter[$PageSizeKey]) { $Filter[$PageSizeKey] = $DefaultSize }

        # The page size is only applied when a page is requested
        if ($Filter.ContainsKey($PageSizeKey) -and -not $Filter.ContainsKey($PageKey)) { $Filter[$PageKey] = 1 }

        $Page       = if ($Filter[$PageKey]) { [int]$Filter[$PageKey] } else { 1 }
        $PageSize   = if ($Filter[$PageSizeKey]) { [int]$Filter[$PageSizeKey] } else { $DefaultSize }

        do {

            if ($AllResults) { $Filter[$PageKey] = $Page }

            $QueryString    = ConvertTo-TCGdexQueryString -UriFilter $Filter
            $TargetUri      = $BaseUri + '/' + [System.Uri]::EscapeDataString($Language) + $ResourceURI
            if ($QueryString) { $TargetUri = $TargetUri + '?' + $QueryString }

            $InvokeParams = @{
                Method          = $Method
                Uri             = $TargetUri
                Headers         = @{ 'Accept' = 'application/json' }
                UserAgent       = $TCGdexModuleUserAgent
                UseBasicParsing = $true
                ErrorAction     = 'Stop'
            }

            Set-Variable -Name $ParameterName -Value $InvokeParams -Scope Global -Force -Confirm:$false

            $CacheEntry = if ($NoCache) { $null } else { Get-TCGdexCachedResponse -Uri $TargetUri }

            if ($null -ne $CacheEntry) {
                Write-Verbose "[ $FunctionName ] - Returning the cached response for [ $TargetUri ]"
                $Response = $CacheEntry.Response
            }
            else {

                $RetryCount = 0
                $RetryMax   = 3
                $Response   = $null
                $Received   = $false

                while (-not $Received) {

                    try {
                        $WebResponse    = Invoke-WebRequest @InvokeParams
                        $Bytes          = $WebResponse.RawContentStream.ToArray()
                        $ContentType    = "$($WebResponse.Headers['Content-Type'])"

                        # Windows PowerShell decodes responses without a charset as ISO-8859-1
                        $Content = [System.Text.Encoding]::UTF8.GetString($Bytes)

                        if ($ContentType -match 'json' -or $Content.TrimStart() -match '^[\{\[]') {
                            if ($Content.Trim()) { $Response = $Content | ConvertFrom-Json }

                            # An array with zero or one item is not returned as an array when it is converted from JSON
                            if ($Content.TrimStart().StartsWith('[')) { $Response = @($Response | Where-Object { $null -ne $_ }) }
                        }
                        else { $Response = $Content }

                        $Received = $true
                    }
                    catch {

                        $ErrorRecord    = $_
                        $StatusCode     = $null
                        $RetryAfter     = $null

                        if ($ErrorRecord.Exception.Response) {
                            $StatusCode = [int]$ErrorRecord.Exception.Response.StatusCode
                            try {
                                $ResponseHeaders = $ErrorRecord.Exception.Response.Headers
                                if ($ResponseHeaders.GetType().Name -eq 'HttpResponseHeaders') {
                                    if ($ResponseHeaders.RetryAfter.Delta) { $RetryAfter = [int]$ResponseHeaders.RetryAfter.Delta.TotalSeconds }
                                }
                                elseif ($ResponseHeaders['Retry-After']) { $RetryAfter = [int]$ResponseHeaders['Retry-After'] }
                            }
                            catch { Write-Verbose "[ $FunctionName ] - Unable to read the Retry-After header" }
                        }

                        # TCGdex returns RFC 9457 problem details (title & detail)
                        $Detail = $ErrorRecord.Exception.Message
                        if ($ErrorRecord.ErrorDetails.Message) {
                            try {
                                $ApiError = $ErrorRecord.ErrorDetails.Message | ConvertFrom-Json -ErrorAction Stop
                                if ($ApiError.detail)       { $Detail = "$($ApiError.detail)" }
                                elseif ($ApiError.title)    { $Detail = "$($ApiError.title)" }
                                elseif ($ApiError.message)  { $Detail = "$($ApiError.message)" }
                                elseif ($ApiError.error)    { $Detail = "$($ApiError.error)" }
                                else                        { $Detail = $ErrorRecord.ErrorDetails.Message }
                            }
                            catch { $Detail = $ErrorRecord.ErrorDetails.Message }
                        }

                        $Retryable = ( $null -eq $StatusCode ) -or ( $StatusCode -in 429, 500, 502, 503, 504 )

                        if (-not $Retryable) {
                            Write-Warning 'The [ Invoke_TCGdexRequest_Parameters & CmdletName_Parameters ] variables can provide extra details'
                            switch ($StatusCode) {
                                404     { throw "Invoke-TCGdexRequest : [ 404 ] Not found, $Detail - [ $ResourceURI ]" }
                                default { throw "Invoke-TCGdexRequest : [ $StatusCode ] $Detail - [ $ResourceURI ]" }
                            }
                        }

                        $RetryCount++
                        if ($RetryCount -ge $RetryMax) {
                            throw "Invoke-TCGdexRequest : Maximum retry attempts reached [ $RetryCount/$RetryMax ] - [ $StatusCode ] $Detail - [ $ResourceURI ]"
                        }

                        $WaitTime = [Math]::Min( [Math]::Pow(2, $RetryCount) + (Get-Random -Minimum 0 -Maximum 5), 60 )
                        if ($RetryAfter) { $WaitTime = [Math]::Min($RetryAfter, 120) }

                        Write-Warning "Invoke-TCGdexRequest : [ $StatusCode ] Retrying request [ $ResourceURI ] in [ $WaitTime ] seconds - Attempt [ $RetryCount/$RetryMax ]"
                        Start-Sleep -Seconds $WaitTime

                    }

                }

                if (-not $NoCache) { Set-TCGdexCachedResponse -Uri $TargetUri -Response $Response -Confirm:$false -WhatIf:$false }

            }

            $LastResponse   = $Response
            $MorePages      = $false

            if ($AllResults) {

                $Items = Get-PageItem -Response $Response
                $PageCount++
                Write-Verbose "[ $FunctionName ] - Processing page [ $Page ] with [ $($Items.Count) ] items"

                # Stops when the API ignores the page number & returns the same page again
                $First = if ($Items.Count) { ConvertTo-Json -InputObject $Items[0] -Depth 5 -Compress } else { $null }
                if ($null -ne $PreviousFirst -and $First -eq $PreviousFirst) { break }
                $PreviousFirst = $First

                foreach ($Item in $Items) { if ($null -ne $Item) { $AllItems.Add($Item) } }

                if ($Items.Count -ge $PageSize -and $Items.Count -gt 0 -and $PageCount -lt $MaxPages) {
                    $Page++
                    $MorePages = $true
                }

            }

        } while ($MorePages)

        if ($AllResults) {

            # A string endpoint returns its name & every matching card
            if ($LastResponse -is [System.Management.Automation.PSCustomObject] -and $LastResponse.PSObject.Properties['cards']) {
                $Result = $LastResponse.PSObject.Copy()
                $Result.cards = $AllItems.ToArray()
                return $Result
            }

            return $AllItems.ToArray()

        }

        return $LastResponse

    }

    end {}

}
