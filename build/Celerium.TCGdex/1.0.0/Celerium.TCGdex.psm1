#Region '.\Private\ApiCalls\Clear-TCGdexCache.ps1' -1

function Clear-TCGdexCache {
<#
    .SYNOPSIS
        Clears the cached TCGdex API responses

    .DESCRIPTION
        The Clear-TCGdexCache cmdlet removes every response stored in the
        in-memory response cache of the module

        Responses are cached by Invoke-TCGdexRequest for one hour by request uri

    .EXAMPLE
        Clear-TCGdexCache

        Clears every cached TCGdex response

    .EXAMPLE
        Clear-TCGdexCache -WhatIf

        Shows what would happen without clearing the cache

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Clear-TCGdexCache.html
#>

    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    param ()

    begin {}

    process {

        if ($PSCmdlet.ShouldProcess('TCGdex response cache', 'Clear')) {
            Set-Variable -Name 'TCGdexModuleResponseCache' -Value @{} -Scope Global -Force -WhatIf:$false
        }

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\Clear-TCGdexCache.ps1' 45
#Region '.\Private\ApiCalls\ConvertTo-TCGdexQueryString.ps1' -1

function ConvertTo-TCGdexQueryString {
<#
    .SYNOPSIS
        Converts uri filter parameters into a query string

    .DESCRIPTION
        The ConvertTo-TCGdexQueryString cmdlet converts & formats a hashtable
        of parameters into a url encoded query string that is later appended to
        the resource uri of an API call

        This is an internal helper function that is used by Invoke-TCGdexRequest

        Conversion rules:
            - $null values are skipped
            - Keys are sorted (ordinal) so that the same request always creates the same uri
            - Arrays are joined with a pipe (|), which TCGdex uses to match any of the values
            - Dates are converted to UTC and formatted as yyyy-MM-ddTHH:mm:ss.fffZ
            - Booleans are sent as lowercase true\false

    .PARAMETER UriFilter
        Hashtable of query string parameters

    .EXAMPLE
        ConvertTo-TCGdexQueryString -UriFilter @{ name = 'eq:Pikachu'; 'pagination:page' = 2 }

        Returns 'name=eq%3APikachu&pagination%3Apage=2'

    .EXAMPLE
        ConvertTo-TCGdexQueryString -UriFilter @{ name = 'eq:Furret', 'Pikachu' }

        Returns 'name=eq%3AFurret%7CPikachu'

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/ConvertTo-TCGdexQueryString.html
#>

    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [hashtable]$UriFilter
    )

    begin {

        function ConvertTo-QueryValue {
            param ($Value)

            if ($Value -is [bool]) { return $Value.ToString().ToLowerInvariant() }

            if ($Value -is [datetime]) {
                return $Value.ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ', [System.Globalization.CultureInfo]::InvariantCulture)
            }

            return [System.Convert]::ToString($Value, [System.Globalization.CultureInfo]::InvariantCulture)
        }

    }

    process {

        if (-not $UriFilter -or $UriFilter.Count -eq 0) { return '' }

        $Keys = [string[]]@($UriFilter.Keys)
        [System.Array]::Sort($Keys, [System.StringComparer]::Ordinal)

        $Pairs = foreach ($Key in $Keys) {

            $Value = $UriFilter[$Key]
            if ($null -eq $Value) { continue }

            $EncodedKey = [System.Uri]::EscapeDataString($Key)

            if ($Value -is [System.Collections.IEnumerable] -and $Value -isnot [string] -and $Value -isnot [System.Collections.IDictionary]) {

                $Items = @($Value | Where-Object { $null -ne $_ } | ForEach-Object { ConvertTo-QueryValue -Value $_ })
                if ($Items.Count -eq 0) { continue }

                "$EncodedKey=$([System.Uri]::EscapeDataString($Items -join '|'))"

            }
            else {
                "$EncodedKey=$([System.Uri]::EscapeDataString( (ConvertTo-QueryValue -Value $Value) ))"
            }

        }

        return (@($Pairs) -join '&')

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\ConvertTo-TCGdexQueryString.ps1' 98
#Region '.\Private\ApiCalls\Get-TCGdexCachedResponse.ps1' -1

function Get-TCGdexCachedResponse {
<#
    .SYNOPSIS
        Gets one cached TCGdex response or lists all unexpired cached responses

    .DESCRIPTION
        The Get-TCGdexCachedResponse cmdlet retrieves a cached response by request uri

        When Uri is not defined every unexpired cached response is returned. Cached responses
        expire after one hour, an expired response is removed from the cache when it is read

    .PARAMETER Uri
        The full request uri used as the cache key

        When not defined every unexpired cached response is returned

    .EXAMPLE
        Get-TCGdexCachedResponse

        Lists every unexpired cached response

    .EXAMPLE
        Get-TCGdexCachedResponse -Uri 'https://api.tcgdex.net/v2/en/cards/swsh3-136'

        Gets the cached response for the defined request uri

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexCachedResponse.html
#>

    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Uri
    )

    begin {

        $MaximumAge = [TimeSpan]::FromHours(1)

        if ($null -eq (Get-Variable -Name 'TCGdexModuleResponseCache' -Scope Global -ErrorAction SilentlyContinue)) {
            Set-Variable -Name 'TCGdexModuleResponseCache' -Value @{} -Scope Global -Force
        }

    }

    process {

        $Cache = Get-Variable -Name 'TCGdexModuleResponseCache' -Scope Global -ValueOnly

        if (-not $PSBoundParameters.ContainsKey('Uri')) {

            $CachedResponses = foreach ($CacheUri in @($Cache.Keys)) {
                $CacheEntry = Get-TCGdexCachedResponse -Uri $CacheUri
                if ($null -ne $CacheEntry) {
                    [PSCustomObject]@{
                        Uri         = $CacheUri
                        CachedAtUtc = $CacheEntry.CachedAtUtc
                        Response    = $CacheEntry.Response
                    }
                }
            }

            return @($CachedResponses)

        }

        if (-not $Cache.ContainsKey($Uri)) { return $null }

        $CacheEntry = $Cache[$Uri]
        if (([DateTime]::UtcNow - $CacheEntry.CachedAtUtc) -ge $MaximumAge) {
            $Cache.Remove($Uri)
            return $null
        }

        return $CacheEntry

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\Get-TCGdexCachedResponse.ps1' 87
#Region '.\Private\ApiCalls\Get-TCGdexUriParameter.ps1' -1

function Get-TCGdexUriParameter {
<#
    .SYNOPSIS
        Gets the query string parameters from a public function

    .DESCRIPTION
        The Get-TCGdexUriParameter cmdlet filters the bound parameters of a public
        function down to only the ones that are sent as query string parameters

        PowerShell common parameters, module parameters (AllResults, Language, & NoCache), and any
        parameter used elsewhere in the request (such as path parameters) are removed

        This is an internal helper function that is used by all public functions

    .PARAMETER BoundParameter
        The $PSBoundParameters hashtable of the calling function

    .PARAMETER Exclude
        Names of parameters that are not query string parameters

    .PARAMETER NameMap
        Hashtable that maps a PowerShell parameter name to the API parameter name

        Parameters without a mapping are sent using their PascalCase name with the first letter lowercased (Filter = filter)

    .EXAMPLE
        Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'SetId'

        Returns a hashtable of all bound parameters except common parameters & SetId

    .EXAMPLE
        Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'Page' = 'pagination:page' }

        Returns a hashtable of all bound parameters where the Page parameter is sent as pagination:page

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexUriParameter.html
#>

    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$BoundParameter,

        [Parameter(Mandatory = $false)]
        [string[]]$Exclude = @(),

        [Parameter(Mandatory = $false)]
        [hashtable]$NameMap = @{}
    )

    begin {

        $ExcludedParameters = @(
            'Debug', 'ErrorAction', 'ErrorVariable', 'InformationAction', 'InformationVariable', 'OutBuffer', 'OutVariable',
            'PipelineVariable', 'ProgressAction', 'Verbose', 'WarningAction', 'WarningVariable', 'WhatIf', 'Confirm',
            'AllResults', 'Language', 'NoCache'
        ) + $Exclude

    }

    process {

        $UriFilter = @{}

        foreach ($Key in $BoundParameter.Keys) {

            if ($ExcludedParameters -contains $Key) { continue }

            $ApiName = if ($NameMap.ContainsKey($Key)) { $NameMap[$Key] } else { $Key.Substring(0,1).ToLowerInvariant() + $Key.Substring(1) }
            $UriFilter[$ApiName] = $BoundParameter[$Key]

        }

        return $UriFilter

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\Get-TCGdexUriParameter.ps1' 86
#Region '.\Private\ApiCalls\Invoke-TCGdexRequest.ps1' -1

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
#EndRegion '.\Private\ApiCalls\Invoke-TCGdexRequest.ps1' 319
#Region '.\Private\ApiCalls\Set-TCGdexCachedResponse.ps1' -1

function Set-TCGdexCachedResponse {
<#
    .SYNOPSIS
        Stores a TCGdex response in the in-memory cache

    .DESCRIPTION
        The Set-TCGdexCachedResponse cmdlet associates a response with its request uri

        Cached responses expire after one hour. Invoke-TCGdexRequest uses this cmdlet to
        cache every successful response unless -NoCache is used

    .PARAMETER Uri
        The full request uri used as the cache key

    .PARAMETER Response
        The API response to cache

    .EXAMPLE
        Set-TCGdexCachedResponse -Uri 'https://api.tcgdex.net/v2/en/cards/swsh3-136' -Response $Card

        Caches the card response for its request uri

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Set-TCGdexCachedResponse.html
#>

    [CmdletBinding(SupportsShouldProcess = $true)]
    param (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Uri,

        [Parameter(Mandatory = $true)]
        [AllowNull()]
        [object]$Response
    )

    begin {

        if ($null -eq (Get-Variable -Name 'TCGdexModuleResponseCache' -Scope Global -ErrorAction SilentlyContinue)) {
            Set-Variable -Name 'TCGdexModuleResponseCache' -Value @{} -Scope Global -Force -WhatIf:$false
        }

    }

    process {

        if ($PSCmdlet.ShouldProcess($Uri, 'Cache TCGdex response')) {
            $Cache = Get-Variable -Name 'TCGdexModuleResponseCache' -Scope Global -ValueOnly
            $Cache[$Uri] = [PSCustomObject]@{
                CachedAtUtc = [DateTime]::UtcNow
                Response    = $Response
            }
        }

    }

    end {}

}
#EndRegion '.\Private\ApiCalls\Set-TCGdexCachedResponse.ps1' 64
#Region '.\Private\BaseUri\Add-TCGdexBaseURI.ps1' -1

function Add-TCGdexBaseURI {
<#
    .SYNOPSIS
        Sets the base URI for the TCGdex API connection

    .DESCRIPTION
        The Add-TCGdexBaseURI cmdlet sets the base URI which is used
        to construct the full URI for all API calls

        The language is not part of the base URI, every request adds the language
        (Add-TCGdexLanguage or the -Language parameter of a function) to the base URI:

            <BaseURI>/<Language>/<Endpoint>
            https://api.tcgdex.net/v2/en/cards

        A base URI that ends with a language, such as the 1.x style https://api.tcgdex.net/v2/en,
        is also accepted. The language is removed from the base URI & used as the module language

    .PARAMETER BaseURI
        Sets the base URI for the TCGdex API connection

        The URL must use https

        Default value: https://api.tcgdex.net/v2

    .PARAMETER Language
        Also sets the language for the TCGdex API connection, see Add-TCGdexLanguage

        Use Get-TCGdexAvailableLanguages to list the languages

    .EXAMPLE
        Add-TCGdexBaseURI

        The base URI will use the default value https://api.tcgdex.net/v2

    .EXAMPLE
        Add-TCGdexBaseURI -BaseURI 'https://gateway.celerium.org/v2' -Language fr

        The base URI will use https://gateway.celerium.org/v2 & the data is returned in French

    .EXAMPLE
        'https://gateway.celerium.org/v2' | Add-TCGdexBaseURI

        The base URI is passed in from the pipeline and will use https://gateway.celerium.org/v2

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Add-TCGdexBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'CustomUri')]
    [Alias('Set-TCGdexBaseURI')]
    param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseURI = 'https://api.tcgdex.net/v2',

        [Parameter(Mandatory = $false)]
        [ValidateNotNullOrEmpty()]
        [string]$Language
    )

    begin {}

    process {

        $ParsedUri = $null
        if (-not [System.Uri]::TryCreate($BaseURI.Trim(), [System.UriKind]::Absolute, [ref]$ParsedUri) -or $ParsedUri.Scheme -ne 'https') {
            throw "The base URI [ $BaseURI ] is not valid, it must be an absolute https url such as https://api.tcgdex.net/v2"
        }

        $Segments = @($ParsedUri.AbsolutePath.Trim('/').Split('/') | Where-Object { $_ })

        # A 1.x style base URI includes the language as the last segment (https://api.tcgdex.net/v2/en)
        if ($Segments.Count -ge 2 -and $Segments[$Segments.Count - 1] -in @(Get-TCGdexAvailableLanguages)) {
            if (-not $Language) { $Language = $Segments[$Segments.Count - 1] }
            $Segments = @($Segments[0..($Segments.Count - 2)])
        }

        $NormalizedUri = $ParsedUri.GetLeftPart([System.UriPartial]::Authority)
        if ($Segments.Count) { $NormalizedUri = $NormalizedUri + '/' + ($Segments -join '/') }

        Write-Verbose "Using URI: [ $NormalizedUri ]"
        Set-Variable -Name 'TCGdexModuleBaseUri' -Value $NormalizedUri -Option ReadOnly -Scope Global -Force

        if ($Language) { Add-TCGdexLanguage -Language $Language }

    }

    end {}

}
#EndRegion '.\Private\BaseUri\Add-TCGdexBaseURI.ps1' 95
#Region '.\Private\BaseUri\Get-TCGdexBaseURI.ps1' -1

function Get-TCGdexBaseURI {
<#
    .SYNOPSIS
        Shows the TCGdex base URI

    .DESCRIPTION
        The Get-TCGdexBaseURI cmdlet shows the TCGdex base URI from
        the global variable

    .PARAMETER AndLanguage
        Also include the language that is added to every request

        Such as https://api.tcgdex.net/v2/en

    .EXAMPLE
        Get-TCGdexBaseURI

        Shows the TCGdex base URI value defined in the global variable

    .EXAMPLE
        Get-TCGdexBaseURI -AndLanguage

        Shows the TCGdex base URI value with the language that is added to every request

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    param (
        [Parameter(Mandatory = $false)]
        [switch]$AndLanguage
    )

    begin {}

    process {

        if ([bool]$TCGdexModuleBaseUri) {
            if ($AndLanguage) { $TCGdexModuleBaseUri + '/' + (Get-TCGdexLanguage) }
            else { $TCGdexModuleBaseUri }
        }
        else { Write-Warning "The TCGdex base URI is not set. Run Add-TCGdexBaseURI to set the base URI." }

    }

    end {}

}
#EndRegion '.\Private\BaseUri\Get-TCGdexBaseURI.ps1' 53
#Region '.\Private\BaseUri\Remove-TCGdexBaseURI.ps1' -1

function Remove-TCGdexBaseURI {
<#
    .SYNOPSIS
        Removes the TCGdex base URI global variable

    .DESCRIPTION
        The Remove-TCGdexBaseURI cmdlet removes the TCGdex base URI from
        the global variable

        Run Add-TCGdexBaseURI to set the default base URI again

    .EXAMPLE
        Remove-TCGdexBaseURI

        Removes the TCGdex base URI value from the global variable

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Remove-TCGdexBaseURI.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    param ()

    begin {}

    process {

        switch ([bool]$TCGdexModuleBaseUri) {

            $true   {
                if ($PSCmdlet.ShouldProcess('TCGdexModuleBaseUri')) {
                    Remove-Variable -Name 'TCGdexModuleBaseUri' -Scope Global -Force
                }
            }
            $false  { Write-Warning "The TCGdex base URI variable is not set. Nothing to remove" }

        }

    }

    end {}

}
#EndRegion '.\Private\BaseUri\Remove-TCGdexBaseURI.ps1' 47
#Region '.\Private\Language\Add-TCGdexLanguage.ps1' -1

function Add-TCGdexLanguage {
<#
    .SYNOPSIS
        Sets the language of the data returned by the TCGdex API

    .DESCRIPTION
        The Add-TCGdexLanguage cmdlet sets the language which is added to the
        base URI of every API call (<BaseURI>/<Language>/<Endpoint>)

        The -Language parameter of a public function overrides this value for one request

    .PARAMETER Language
        The language code to use

        Use Get-TCGdexAvailableLanguages to list the languages

        Default value: en

    .EXAMPLE
        Add-TCGdexLanguage

        The data is returned in English (en)

    .EXAMPLE
        Add-TCGdexLanguage -Language fr

        The data is returned in French

    .EXAMPLE
        Set-TCGdexLanguage -Language ja

        Uses the Set-TCGdexLanguage alias, the data is returned in Japanese

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Add-TCGdexLanguage.html
#>

    [CmdletBinding()]
    [Alias('Set-TCGdexLanguage')]
    param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$Language = 'en'
    )

    begin {}

    process {

        $Languages  = @(Get-TCGdexAvailableLanguages)

        # A loop instead of Select-Object -First, which adds an error record while the module is imported in Windows PowerShell
        $Match = $null
        foreach ($Item in $Languages) { if ($Item -eq $Language) { $Match = $Item; break } }

        if (-not $Match) {
            throw "The language [ $Language ] is not valid, use one of the following languages: $($Languages -join ', ')"
        }

        Write-Verbose "Using language: [ $Match ]"
        Set-Variable -Name 'TCGdexModuleLanguage' -Value $Match -Scope Global -Force

    }

    end {}

}
#EndRegion '.\Private\Language\Add-TCGdexLanguage.ps1' 71
#Region '.\Private\Language\Get-TCGdexAvailableLanguages.ps1' -1

function Get-TCGdexAvailableLanguages {
<#
    .SYNOPSIS
        Lists the languages supported by the TCGdex API

    .DESCRIPTION
        The Get-TCGdexAvailableLanguages cmdlet lists the language codes that can be used
        with Add-TCGdexLanguage & the -Language parameter of the public functions

        The languages come from the lang server variable of the TCGdex OpenAPI spec, which the
        public functions are generated from (the allowed values of their -Language parameter)

    .EXAMPLE
        Get-TCGdexAvailableLanguages

        Lists every language code supported by the TCGdex API

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexAvailableLanguages.html
#>

    [CmdletBinding()]
    [OutputType([string])]
    param ()

    begin {

        # Used while the module is imported, before the public functions are loaded
        $DefaultLanguages = @('en', 'fr', 'es', 'es-mx', 'it', 'pt', 'pt-br', 'pt-pt', 'zh-cn', 'zh-tw', 'ja', 'ko', 'th')

    }

    process {

        $Command = $ExecutionContext.SessionState.InvokeCommand.GetCommand('Get-TCGdexCard', [System.Management.Automation.CommandTypes]::Function)

        $ValidateSet = $null
        if ($Command -and $Command.Parameters.ContainsKey('Language')) {
            foreach ($Attribute in $Command.Parameters['Language'].Attributes) {
                if ($Attribute -is [System.Management.Automation.ValidateSetAttribute]) { $ValidateSet = $Attribute; break }
            }
        }

        if ($ValidateSet) { return [string[]]@($ValidateSet.ValidValues) }

        return [string[]]$DefaultLanguages

    }

    end {}

}
#EndRegion '.\Private\Language\Get-TCGdexAvailableLanguages.ps1' 56
#Region '.\Private\Language\Get-TCGdexLanguage.ps1' -1

function Get-TCGdexLanguage {
<#
    .SYNOPSIS
        Shows the language of the data returned by the TCGdex API

    .DESCRIPTION
        The Get-TCGdexLanguage cmdlet shows the language which is added to the
        base URI of every API call (set by Add-TCGdexLanguage)

        When no language is set the TCGdex default language (en) is returned

    .EXAMPLE
        Get-TCGdexLanguage

        Shows the current TCGdex API language code

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexLanguage.html
#>

    [CmdletBinding()]
    [OutputType([string])]
    param ()

    begin {}

    process {

        if ($TCGdexModuleLanguage) { return [string]$TCGdexModuleLanguage }

        return 'en'

    }

    end {}

}
#EndRegion '.\Private\Language\Get-TCGdexLanguage.ps1' 41
#Region '.\Private\ModuleSettings\Export-TCGdexModuleSettings.ps1' -1

function Export-TCGdexModuleSettings {
<#
    .SYNOPSIS
        Exports the TCGdex BaseURI, language, & JSON configuration information to file

    .DESCRIPTION
        The Export-TCGdexModuleSettings cmdlet exports the TCGdex BaseURI, language, & JSON
        configuration information to file

        The TCGdex API does not use an API key, so no secrets are stored in the file

    .PARAMETER TCGdexConfigPath
        Define the location to store the TCGdex configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER TCGdexConfigFile
        Define the name of the TCGdex configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Export-TCGdexModuleSettings

        Validates that the BaseURI, language, and JSON depth are set then exports their values
        to the current user's TCGdex configuration file located at:
            $env:USERPROFILE\Celerium.TCGdex\config.psd1

    .EXAMPLE
        Export-TCGdexModuleSettings -TCGdexConfigPath C:\Celerium.TCGdex -TCGdexConfigFile MyConfig.psd1

        Validates that the BaseURI, language, and JSON depth are set then exports their values
        to the current user's TCGdex configuration file located at:
            C:\Celerium.TCGdex\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Export-TCGdexModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    param (
        [Parameter()]
        [Alias('ConfigPath', 'TCGdexConfPath')]
        [string]$TCGdexConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.TCGdex"}else{".Celerium.TCGdex"}) ),

        [Parameter()]
        [Alias('ConfigFile', 'TCGdexConfFile')]
        [string]$TCGdexConfigFile = 'config.psd1'
    )

    begin {}

    process {

        $TCGdexConfig = Join-Path -Path $TCGdexConfigPath -ChildPath $TCGdexConfigFile

        $GlobalModuleVariables = @('TCGdexModuleBaseUri', 'TCGdexModuleJSONConversionDepth')

        $MissingVariables = foreach ($GlobalVariable in $GlobalModuleVariables) {
            if (-not (Get-Variable -Name $GlobalVariable -ErrorAction SilentlyContinue)) { $GlobalVariable }
        }

        if ($MissingVariables) {
            throw "Failed to export TCGdex Module settings, the required module variables [ $($MissingVariables -join ', ') ] are not set"
        }

        $Language = Get-TCGdexLanguage

        if ($IsWindows -or $PSEdition -eq 'Desktop') {
            New-Item -Path $TCGdexConfigPath -ItemType Directory -Force | ForEach-Object { $_.Attributes = $_.Attributes -bor "Hidden" }
        }
        else {
            New-Item -Path $TCGdexConfigPath -ItemType Directory -Force > $null
        }

@"
@{
    TCGdexModuleBaseUri             = '$($TCGdexModuleBaseUri -replace "'","''")'
    TCGdexModuleLanguage            = '$($Language -replace "'","''")'
    TCGdexModuleJSONConversionDepth = '$TCGdexModuleJSONConversionDepth'
}
"@ | Out-File -FilePath $TCGdexConfig -Force

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Export-TCGdexModuleSettings.ps1' 94
#Region '.\Private\ModuleSettings\Get-TCGdexModuleSettings.ps1' -1

function Get-TCGdexModuleSettings {
<#
    .SYNOPSIS
        Gets the saved TCGdex configuration settings

    .DESCRIPTION
        The Get-TCGdexModuleSettings cmdlet gets the saved TCGdex configuration settings
        from the local system

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER TCGdexConfigPath
        Define the location to store the TCGdex configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER TCGdexConfigFile
        Define the name of the TCGdex configuration file

        By default the configuration file is named:
            config.psd1

    .PARAMETER OpenConfigFile
        Opens the TCGdex configuration file

    .EXAMPLE
        Get-TCGdexModuleSettings

        Gets the contents of the configuration file that was created with the
        Export-TCGdexModuleSettings

        The default location of the TCGdex configuration file is:
            $env:USERPROFILE\Celerium.TCGdex\config.psd1

    .EXAMPLE
        Get-TCGdexModuleSettings -TCGdexConfigPath C:\Celerium.TCGdex -TCGdexConfigFile MyConfig.psd1 -OpenConfigFile

        Opens the configuration file from the defined location in the default editor

        The location of the TCGdex configuration file in this example is:
            C:\Celerium.TCGdex\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    param (
        [Parameter()]
        [Alias('ConfigPath', 'TCGdexConfPath')]
        [string]$TCGdexConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.TCGdex"}else{".Celerium.TCGdex"}) ),

        [Parameter()]
        [Alias('ConfigFile', 'TCGdexConfFile')]
        [string]$TCGdexConfigFile = 'config.psd1',

        [Parameter()]
        [Alias('OpenConfFile')]
        [switch]$OpenConfigFile
    )

    begin {
        $TCGdexConfig = Join-Path -Path $TCGdexConfigPath -ChildPath $TCGdexConfigFile
    }

    process {

        if (Test-Path -Path $TCGdexConfig) {

            if ($OpenConfigFile) {
                Invoke-Item -Path $TCGdexConfig
            }
            else {
                Import-PowerShellDataFile -Path $TCGdexConfig
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $TCGdexConfig ]"
        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Get-TCGdexModuleSettings.ps1' 92
#Region '.\Private\ModuleSettings\Import-TCGdexModuleSettings.ps1' -1

function Import-TCGdexModuleSettings {
<#
    .SYNOPSIS
        Imports the TCGdex BaseURI, language, & JSON configuration information to the current session

    .DESCRIPTION
        The Import-TCGdexModuleSettings cmdlet imports the TCGdex BaseURI, language, & JSON configuration
        information stored in the TCGdex configuration file to the users current session

        When no configuration file exists the default base URI (https://api.tcgdex.net/v2) & language (en)
        are used, the TCGdex API does not need an API key so the module works right after it is imported

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.TCGdex

        The TCGDEX_BASE_URI & TCGDEX_LANGUAGE environment variables are also supported and take
        precedence over the values stored in the configuration file

    .PARAMETER TCGdexConfigPath
        Define the location to store the TCGdex configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER TCGdexConfigFile
        Define the name of the TCGdex configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Import-TCGdexModuleSettings

        Validates that the configuration file created with the Export-TCGdexModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The default location of the TCGdex configuration file is:
            $env:USERPROFILE\Celerium.TCGdex\config.psd1

    .EXAMPLE
        Import-TCGdexModuleSettings -TCGdexConfigPath C:\Celerium.TCGdex -TCGdexConfigFile MyConfig.psd1

        Validates that the configuration file created with the Export-TCGdexModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The location of the TCGdex configuration file in this example is:
            C:\Celerium.TCGdex\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Import-TCGdexModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    param (
        [Parameter()]
        [Alias('ConfigPath', 'TCGdexConfPath')]
        [string]$TCGdexConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.TCGdex"}else{".Celerium.TCGdex"}) ),

        [Parameter()]
        [Alias('ConfigFile', 'TCGdexConfFile')]
        [string]$TCGdexConfigFile = 'config.psd1'
    )

    begin {

        $TCGdexConfig = Join-Path -Path $TCGdexConfigPath -ChildPath $TCGdexConfigFile

        $ModuleVersion = if ($MyInvocation.MyCommand.Version) { $MyInvocation.MyCommand.Version.ToString() } else { '2.0.0' }

        switch ($PSVersionTable.PSEdition){
            'Core'      { $UserAgent = "Celerium.TCGdex/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.Platform) $($PSVersionTable.OS))" }
            'Desktop'   { $UserAgent = "Celerium.TCGdex/$ModuleVersion - WindowsPowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.BuildVersion))" }
            default     { $UserAgent = "Celerium.TCGdex/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion)" }
        }

    }

    process {

        Set-Variable -Name 'TCGdexModuleUserAgent'           -Value $UserAgent -Scope Global -Force
        Set-Variable -Name 'TCGdexModuleJSONConversionDepth' -Value 100 -Scope Global -Force

        # The TCGdex API is public, the default base uri & language are always set
        Add-TCGdexBaseURI
        Add-TCGdexLanguage

        if (Test-Path -Path $TCGdexConfig) {

            try {
                $TempConfig = Import-PowerShellDataFile -Path $TCGdexConfig -ErrorAction Stop

                if ($TempConfig.TCGdexModuleBaseUri) { Add-TCGdexBaseURI -BaseURI $TempConfig.TCGdexModuleBaseUri }
                if ($TempConfig.TCGdexModuleLanguage) { Add-TCGdexLanguage -Language $TempConfig.TCGdexModuleLanguage }

                if ($TempConfig.TCGdexModuleJSONConversionDepth) {
                    Set-Variable -Name 'TCGdexModuleJSONConversionDepth' -Value ([int]$TempConfig.TCGdexModuleJSONConversionDepth) -Scope Global -Force
                }

                Write-Verbose "Celerium.TCGdex Module configuration loaded successfully from [ $TCGdexConfig ]"
            }
            catch {
                Write-Warning "The Celerium.TCGdex Module configuration at [ $TCGdexConfig ] could not be loaded - $($_.Exception.Message)"
            }
            finally {
                Remove-Variable -Name 'TempConfig' -ErrorAction SilentlyContinue
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $TCGdexConfig ], using the default base uri & language"
        }

        # Environment variables take precedence & are the recommended method for CI\CD
        if ($env:TCGDEX_BASE_URI) {
            try { Add-TCGdexBaseURI -BaseURI $env:TCGDEX_BASE_URI }
            catch { Write-Warning "The TCGDEX_BASE_URI environment variable is not valid - $($_.Exception.Message)" }
        }

        if ($env:TCGDEX_LANGUAGE) {
            try { Add-TCGdexLanguage -Language $env:TCGDEX_LANGUAGE }
            catch { Write-Warning "The TCGDEX_LANGUAGE environment variable is not valid - $($_.Exception.Message)" }
        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Import-TCGdexModuleSettings.ps1' 132
#Region '.\Private\ModuleSettings\Initialize-TCGdexModuleSettings.ps1' -1

#Used to auto load either baseline settings or saved configurations when the module is imported
Import-TCGdexModuleSettings -Verbose:$false

#In-memory response cache used by Invoke-TCGdexRequest
Set-Variable -Name 'TCGdexModuleResponseCache' -Value @{} -Scope Global -Force
#EndRegion '.\Private\ModuleSettings\Initialize-TCGdexModuleSettings.ps1' 6
#Region '.\Private\ModuleSettings\Remove-TCGdexModuleSettings.ps1' -1

function Remove-TCGdexModuleSettings {
<#
    .SYNOPSIS
        Removes the stored TCGdex configuration folder

    .DESCRIPTION
        The Remove-TCGdexModuleSettings cmdlet removes the TCGdex folder and its files
        This cmdlet also has the option to remove the TCGdex variables as well

        By default configuration files are stored in the following location and will be removed:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER TCGdexConfigPath
        Define the location of the TCGdex configuration folder

        By default the configuration folder is located at:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER AndVariables
        Define if the TCGdex base URI & language variables should be removed as well

        By default the variables are not removed

    .EXAMPLE
        Remove-TCGdexModuleSettings

        Checks to see if the default configuration folder exists and removes it if it does

        The default location of the TCGdex configuration folder is:
            $env:USERPROFILE\Celerium.TCGdex

    .EXAMPLE
        Remove-TCGdexModuleSettings -TCGdexConfigPath C:\Celerium.TCGdex -AndVariables

        Checks to see if the defined configuration folder exists and removes it if it does
        If the TCGdex variables exist then they are removed as well

        The location of the TCGdex configuration folder in this example is:
            C:\Celerium.TCGdex

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Remove-TCGdexModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    param (
        [Parameter()]
        [Alias('ConfigPath', 'TCGdexConfPath')]
        [string]$TCGdexConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.TCGdex"}else{".Celerium.TCGdex"}) ),

        [Parameter()]
        [switch]$AndVariables
    )

    begin {}

    process {

        if (Test-Path $TCGdexConfigPath) {

            Remove-Item -Path $TCGdexConfigPath -Recurse -Force -WhatIf:$WhatIfPreference

            if ($AndVariables -and -not $WhatIfPreference) {
                Remove-TCGdexBaseURI -Confirm:$false
                Remove-Variable -Name 'TCGdexModuleLanguage' -Scope Global -Force -ErrorAction SilentlyContinue
            }

            if ($WhatIfPreference -eq $false) {

                if (-not (Test-Path $TCGdexConfigPath)) {
                    Write-Output "The Celerium.TCGdex configuration folder has been removed successfully from [ $TCGdexConfigPath ]"
                }
                else {
                    Write-Error "The Celerium.TCGdex configuration folder could not be removed from [ $TCGdexConfigPath ]"
                }

            }

        }
        else {
            Write-Warning "No configuration folder found at [ $TCGdexConfigPath ]"
        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Remove-TCGdexModuleSettings.ps1' 92
#Region '.\Public\Cards\Get-TCGdexCard.ps1' -1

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
#EndRegion '.\Public\Cards\Get-TCGdexCard.ps1' 221
#Region '.\Public\Filters\Get-TCGdexCategory.ps1' -1

function Get-TCGdexCategory {
<#
    .SYNOPSIS
        Get all categories / Get cards by category

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexCategory cmdlet invokes the GET method of the /categories endpoint (Get all categories)

        Returns a list of all available card categories, with support for filtering, sorting, and pagination

        Parameter set [ ById ] - The Get-TCGdexCategory cmdlet invokes the GET method of the /categories/{category} endpoint (Get cards by category)

        Returns cards matching the specified category, with support for filtering, sorting, and pagination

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

    .PARAMETER Category
        The category of the cards to return, such as Pokemon, Trainer, or Energy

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
        Get-TCGdexCategory

        Returns the result of the /categories endpoint

    .EXAMPLE
        Get-TCGdexCategory -Language 'fr'

        Returns the result of the /categories endpoint in French

    .EXAMPLE
        Get-TCGdexCategory -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /categories endpoint

    .EXAMPLE
        Get-TCGdexCategory -AllResults

        Returns every item from the /categories endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexCategory -Category 'Pokemon'

        Returns the result of the /categories/{category} endpoint

    .EXAMPLE
        Get-TCGdexCategory -Category 'Pokemon' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /categories/{category} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexCategory -Category 'Pokemon' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /categories/{category} endpoint

    .EXAMPLE
        Get-TCGdexCategory -Category 'Pokemon' -AllResults

        Returns every item from the /categories/{category} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /categories
        Endpoint : GET /categories/{category}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexCategory.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$Category,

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
                $ResourceUri = "/categories/$([System.Uri]::EscapeDataString($Category))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'Category', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/categories"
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
#EndRegion '.\Public\Filters\Get-TCGdexCategory.ps1' 207
#Region '.\Public\Filters\Get-TCGdexDexId.ps1' -1

function Get-TCGdexDexId {
<#
    .SYNOPSIS
        Get all Pokedex IDs / Get cards by Pokedex ID

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexDexId cmdlet invokes the GET method of the /dex-ids endpoint (Get all Pokedex IDs)

        Returns a list of all Pokedex ID numbers, with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexDexId cmdlet invokes the GET method of the /dex-ids/{dexId} endpoint (Get cards by Pokedex ID)

        Returns cards with the specified Pokedex ID, with support for filtering, sorting, and pagination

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

    .PARAMETER DexId
        The Pokedex ID of the cards to return, such as 25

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
        Get-TCGdexDexId

        Returns the result of the /dex-ids endpoint

    .EXAMPLE
        Get-TCGdexDexId -Language 'fr'

        Returns the result of the /dex-ids endpoint in French

    .EXAMPLE
        Get-TCGdexDexId -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /dex-ids endpoint

    .EXAMPLE
        Get-TCGdexDexId -AllResults

        Returns every item from the /dex-ids endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexDexId -DexId '25'

        Returns the result of the /dex-ids/{dexId} endpoint

    .EXAMPLE
        Get-TCGdexDexId -DexId '25' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /dex-ids/{dexId} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexDexId -DexId '25' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /dex-ids/{dexId} endpoint

    .EXAMPLE
        Get-TCGdexDexId -DexId '25' -AllResults

        Returns every item from the /dex-ids/{dexId} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /dex-ids
        Endpoint : GET /dex-ids/{dexId}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexDexId.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$DexId,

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
                $ResourceUri = "/dex-ids/$([System.Uri]::EscapeDataString($DexId))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'DexId', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/dex-ids"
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
#EndRegion '.\Public\Filters\Get-TCGdexDexId.ps1' 207
#Region '.\Public\Filters\Get-TCGdexEnergyType.ps1' -1

function Get-TCGdexEnergyType {
<#
    .SYNOPSIS
        Get all energy types / Get cards by energy type

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexEnergyType cmdlet invokes the GET method of the /energy-types endpoint (Get all energy types)

        Returns a list of all energy card types, with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexEnergyType cmdlet invokes the GET method of the /energy-types/{energy-type} endpoint (Get cards by energy type)

        Returns cards with the specified energy type, with support for filtering, sorting, and pagination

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

    .PARAMETER EnergyType
        The energy type of the cards to return, such as Normal or Special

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
        Get-TCGdexEnergyType

        Returns the result of the /energy-types endpoint

    .EXAMPLE
        Get-TCGdexEnergyType -Language 'fr'

        Returns the result of the /energy-types endpoint in French

    .EXAMPLE
        Get-TCGdexEnergyType -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /energy-types endpoint

    .EXAMPLE
        Get-TCGdexEnergyType -AllResults

        Returns every item from the /energy-types endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexEnergyType -EnergyType 'Normal'

        Returns the result of the /energy-types/{energy-type} endpoint

    .EXAMPLE
        Get-TCGdexEnergyType -EnergyType 'Normal' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /energy-types/{energy-type} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexEnergyType -EnergyType 'Normal' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /energy-types/{energy-type} endpoint

    .EXAMPLE
        Get-TCGdexEnergyType -EnergyType 'Normal' -AllResults

        Returns every item from the /energy-types/{energy-type} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /energy-types
        Endpoint : GET /energy-types/{energy-type}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexEnergyType.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$EnergyType,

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
                $ResourceUri = "/energy-types/$([System.Uri]::EscapeDataString($EnergyType))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'EnergyType', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/energy-types"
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
#EndRegion '.\Public\Filters\Get-TCGdexEnergyType.ps1' 207
#Region '.\Public\Filters\Get-TCGdexHP.ps1' -1

function Get-TCGdexHP {
<#
    .SYNOPSIS
        Get all HP values / Get cards by HP value

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexHP cmdlet invokes the GET method of the /hp endpoint (Get all HP values)

        Returns a list of all available HP values for Pokemon cards, with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexHP cmdlet invokes the GET method of the /hp/{hp} endpoint (Get cards by HP value)

        Returns cards with the specified HP value, with support for filtering, sorting, and pagination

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

    .PARAMETER HP
        The HP value of the cards to return, such as 110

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
        Get-TCGdexHP

        Returns the result of the /hp endpoint

    .EXAMPLE
        Get-TCGdexHP -Language 'fr'

        Returns the result of the /hp endpoint in French

    .EXAMPLE
        Get-TCGdexHP -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /hp endpoint

    .EXAMPLE
        Get-TCGdexHP -AllResults

        Returns every item from the /hp endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexHP -HP '110'

        Returns the result of the /hp/{hp} endpoint

    .EXAMPLE
        Get-TCGdexHP -HP '110' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /hp/{hp} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexHP -HP '110' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /hp/{hp} endpoint

    .EXAMPLE
        Get-TCGdexHP -HP '110' -AllResults

        Returns every item from the /hp/{hp} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /hp
        Endpoint : GET /hp/{hp}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexHP.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$HP,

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
                $ResourceUri = "/hp/$([System.Uri]::EscapeDataString($HP))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'HP', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/hp"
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
#EndRegion '.\Public\Filters\Get-TCGdexHP.ps1' 207
#Region '.\Public\Filters\Get-TCGdexIllustrator.ps1' -1

function Get-TCGdexIllustrator {
<#
    .SYNOPSIS
        Get all illustrators / Get cards by illustrator

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexIllustrator cmdlet invokes the GET method of the /illustrators endpoint (Get all illustrators)

        Returns a list of all card illustrators, with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexIllustrator cmdlet invokes the GET method of the /illustrators/{illustrator} endpoint (Get cards by illustrator)

        Returns cards by the specified illustrator, with support for filtering, sorting, and pagination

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

    .PARAMETER Illustrator
        The illustrator of the cards to return, such as Ken Sugimori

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
        Get-TCGdexIllustrator

        Returns the result of the /illustrators endpoint

    .EXAMPLE
        Get-TCGdexIllustrator -Language 'fr'

        Returns the result of the /illustrators endpoint in French

    .EXAMPLE
        Get-TCGdexIllustrator -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /illustrators endpoint

    .EXAMPLE
        Get-TCGdexIllustrator -AllResults

        Returns every item from the /illustrators endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexIllustrator -Illustrator 'Ken Sugimori'

        Returns the result of the /illustrators/{illustrator} endpoint

    .EXAMPLE
        Get-TCGdexIllustrator -Illustrator 'Ken Sugimori' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /illustrators/{illustrator} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexIllustrator -Illustrator 'Ken Sugimori' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /illustrators/{illustrator} endpoint

    .EXAMPLE
        Get-TCGdexIllustrator -Illustrator 'Ken Sugimori' -AllResults

        Returns every item from the /illustrators/{illustrator} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /illustrators
        Endpoint : GET /illustrators/{illustrator}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexIllustrator.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$Illustrator,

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
                $ResourceUri = "/illustrators/$([System.Uri]::EscapeDataString($Illustrator))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'Illustrator', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/illustrators"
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
#EndRegion '.\Public\Filters\Get-TCGdexIllustrator.ps1' 207
#Region '.\Public\Filters\Get-TCGdexRarity.ps1' -1

function Get-TCGdexRarity {
<#
    .SYNOPSIS
        Get all rarities / Get cards by rarity

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexRarity cmdlet invokes the GET method of the /rarities endpoint (Get all rarities)

        Returns a list of all card rarity types, with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexRarity cmdlet invokes the GET method of the /rarities/{rarity} endpoint (Get cards by rarity)

        Returns cards with the specified rarity, with support for filtering, sorting, and pagination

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

    .PARAMETER Rarity
        The rarity of the cards to return, such as Rare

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
        Get-TCGdexRarity

        Returns the result of the /rarities endpoint

    .EXAMPLE
        Get-TCGdexRarity -Language 'fr'

        Returns the result of the /rarities endpoint in French

    .EXAMPLE
        Get-TCGdexRarity -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /rarities endpoint

    .EXAMPLE
        Get-TCGdexRarity -AllResults

        Returns every item from the /rarities endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexRarity -Rarity 'Rare'

        Returns the result of the /rarities/{rarity} endpoint

    .EXAMPLE
        Get-TCGdexRarity -Rarity 'Rare' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /rarities/{rarity} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexRarity -Rarity 'Rare' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /rarities/{rarity} endpoint

    .EXAMPLE
        Get-TCGdexRarity -Rarity 'Rare' -AllResults

        Returns every item from the /rarities/{rarity} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /rarities
        Endpoint : GET /rarities/{rarity}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexRarity.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$Rarity,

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
                $ResourceUri = "/rarities/$([System.Uri]::EscapeDataString($Rarity))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'Rarity', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/rarities"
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
#EndRegion '.\Public\Filters\Get-TCGdexRarity.ps1' 207
#Region '.\Public\Filters\Get-TCGdexRegulationMark.ps1' -1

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
#EndRegion '.\Public\Filters\Get-TCGdexRegulationMark.ps1' 207
#Region '.\Public\Filters\Get-TCGdexRetreat.ps1' -1

function Get-TCGdexRetreat {
<#
    .SYNOPSIS
        Get all retreat costs / Get cards by retreat cost

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexRetreat cmdlet invokes the GET method of the /retreats endpoint (Get all retreat costs)

        Returns a list of all available retreat cost values, with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexRetreat cmdlet invokes the GET method of the /retreats/{retreat} endpoint (Get cards by retreat cost)

        Returns cards with the specified retreat cost, with support for filtering, sorting, and pagination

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

    .PARAMETER Retreat
        The retreat cost of the cards to return, such as 1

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
        Get-TCGdexRetreat

        Returns the result of the /retreats endpoint

    .EXAMPLE
        Get-TCGdexRetreat -Language 'fr'

        Returns the result of the /retreats endpoint in French

    .EXAMPLE
        Get-TCGdexRetreat -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /retreats endpoint

    .EXAMPLE
        Get-TCGdexRetreat -AllResults

        Returns every item from the /retreats endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexRetreat -Retreat '1'

        Returns the result of the /retreats/{retreat} endpoint

    .EXAMPLE
        Get-TCGdexRetreat -Retreat '1' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /retreats/{retreat} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexRetreat -Retreat '1' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /retreats/{retreat} endpoint

    .EXAMPLE
        Get-TCGdexRetreat -Retreat '1' -AllResults

        Returns every item from the /retreats/{retreat} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /retreats
        Endpoint : GET /retreats/{retreat}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexRetreat.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$Retreat,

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
                $ResourceUri = "/retreats/$([System.Uri]::EscapeDataString($Retreat))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'Retreat', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/retreats"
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
#EndRegion '.\Public\Filters\Get-TCGdexRetreat.ps1' 207
#Region '.\Public\Filters\Get-TCGdexStage.ps1' -1

function Get-TCGdexStage {
<#
    .SYNOPSIS
        Get all Pokemon stages / Get cards by stage

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexStage cmdlet invokes the GET method of the /stages endpoint (Get all Pokemon stages)

        Returns a list of all Pokemon evolution stages, with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexStage cmdlet invokes the GET method of the /stages/{stage} endpoint (Get cards by stage)

        Returns cards with the specified evolution stage, with support for filtering, sorting, and pagination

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

    .PARAMETER Stage
        The stage of the cards to return, such as Basic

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
        Get-TCGdexStage

        Returns the result of the /stages endpoint

    .EXAMPLE
        Get-TCGdexStage -Language 'fr'

        Returns the result of the /stages endpoint in French

    .EXAMPLE
        Get-TCGdexStage -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /stages endpoint

    .EXAMPLE
        Get-TCGdexStage -AllResults

        Returns every item from the /stages endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexStage -Stage 'Basic'

        Returns the result of the /stages/{stage} endpoint

    .EXAMPLE
        Get-TCGdexStage -Stage 'Basic' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /stages/{stage} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexStage -Stage 'Basic' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /stages/{stage} endpoint

    .EXAMPLE
        Get-TCGdexStage -Stage 'Basic' -AllResults

        Returns every item from the /stages/{stage} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /stages
        Endpoint : GET /stages/{stage}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexStage.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$Stage,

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
                $ResourceUri = "/stages/$([System.Uri]::EscapeDataString($Stage))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'Stage', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/stages"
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
#EndRegion '.\Public\Filters\Get-TCGdexStage.ps1' 207
#Region '.\Public\Filters\Get-TCGdexSuffix.ps1' -1

function Get-TCGdexSuffix {
<#
    .SYNOPSIS
        Get all card suffixes / Get cards by suffix

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexSuffix cmdlet invokes the GET method of the /suffixes endpoint (Get all card suffixes)

        Returns a list of all card suffixes (EX, GX, V, etc.), with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexSuffix cmdlet invokes the GET method of the /suffixes/{suffix} endpoint (Get cards by suffix)

        Returns cards with the specified suffix, with support for filtering, sorting, and pagination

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

    .PARAMETER Suffix
        The suffix of the cards to return, such as V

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
        Get-TCGdexSuffix

        Returns the result of the /suffixes endpoint

    .EXAMPLE
        Get-TCGdexSuffix -Language 'fr'

        Returns the result of the /suffixes endpoint in French

    .EXAMPLE
        Get-TCGdexSuffix -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /suffixes endpoint

    .EXAMPLE
        Get-TCGdexSuffix -AllResults

        Returns every item from the /suffixes endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexSuffix -Suffix 'V'

        Returns the result of the /suffixes/{suffix} endpoint

    .EXAMPLE
        Get-TCGdexSuffix -Suffix 'V' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /suffixes/{suffix} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexSuffix -Suffix 'V' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /suffixes/{suffix} endpoint

    .EXAMPLE
        Get-TCGdexSuffix -Suffix 'V' -AllResults

        Returns every item from the /suffixes/{suffix} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /suffixes
        Endpoint : GET /suffixes/{suffix}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexSuffix.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$Suffix,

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
                $ResourceUri = "/suffixes/$([System.Uri]::EscapeDataString($Suffix))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'Suffix', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/suffixes"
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
#EndRegion '.\Public\Filters\Get-TCGdexSuffix.ps1' 207
#Region '.\Public\Filters\Get-TCGdexTrainerType.ps1' -1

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
#EndRegion '.\Public\Filters\Get-TCGdexTrainerType.ps1' 207
#Region '.\Public\Filters\Get-TCGdexType.ps1' -1

function Get-TCGdexType {
<#
    .SYNOPSIS
        Get all types / Get cards by type

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexType cmdlet invokes the GET method of the /types endpoint (Get all types)

        Returns a list of all Pokemon card types, with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexType cmdlet invokes the GET method of the /types/{type} endpoint (Get cards by type)

        Returns cards of the specified type, with support for filtering, sorting, and pagination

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

    .PARAMETER Type
        The type of the cards to return, such as Fire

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
        Get-TCGdexType

        Returns the result of the /types endpoint

    .EXAMPLE
        Get-TCGdexType -Language 'fr'

        Returns the result of the /types endpoint in French

    .EXAMPLE
        Get-TCGdexType -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /types endpoint

    .EXAMPLE
        Get-TCGdexType -AllResults

        Returns every item from the /types endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexType -Type 'Fire'

        Returns the result of the /types/{type} endpoint

    .EXAMPLE
        Get-TCGdexType -Type 'Fire' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /types/{type} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexType -Type 'Fire' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /types/{type} endpoint

    .EXAMPLE
        Get-TCGdexType -Type 'Fire' -AllResults

        Returns every item from the /types/{type} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /types
        Endpoint : GET /types/{type}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexType.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$Type,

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
                $ResourceUri = "/types/$([System.Uri]::EscapeDataString($Type))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'Type', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/types"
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
#EndRegion '.\Public\Filters\Get-TCGdexType.ps1' 207
#Region '.\Public\Filters\Get-TCGdexVariant.ps1' -1

function Get-TCGdexVariant {
<#
    .SYNOPSIS
        Get all card variants / Get cards by variant

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexVariant cmdlet invokes the GET method of the /variants endpoint (Get all card variants)

        Returns a list of all card variant types (normal, holo, reverse, etc.), with support for sorting and pagination

        Parameter set [ ById ] - The Get-TCGdexVariant cmdlet invokes the GET method of the /variants/{variant} endpoint (Get cards by variant)

        Returns cards with the specified variant, with support for filtering, sorting, and pagination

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

    .PARAMETER Variant
        The variant of the cards to return, such as holo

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
        Get-TCGdexVariant

        Returns the result of the /variants endpoint

    .EXAMPLE
        Get-TCGdexVariant -Language 'fr'

        Returns the result of the /variants endpoint in French

    .EXAMPLE
        Get-TCGdexVariant -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /variants endpoint

    .EXAMPLE
        Get-TCGdexVariant -AllResults

        Returns every item from the /variants endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexVariant -Variant 'holo'

        Returns the result of the /variants/{variant} endpoint

    .EXAMPLE
        Get-TCGdexVariant -Variant 'holo' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /variants/{variant} endpoint sorted by name

    .EXAMPLE
        Get-TCGdexVariant -Variant 'holo' -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /variants/{variant} endpoint

    .EXAMPLE
        Get-TCGdexVariant -Variant 'holo' -AllResults

        Returns every item from the /variants/{variant} endpoint by requesting every page of the results

    .NOTES
        Endpoint : GET /variants
        Endpoint : GET /variants/{variant}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexVariant.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$Variant,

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
                $ResourceUri = "/variants/$([System.Uri]::EscapeDataString($Variant))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'Variant', 'Filters' -NameMap @{ 'ItemsPerPage' = 'pagination:itemsPerPage'; 'Page' = 'pagination:page'; 'SortField' = 'sort:field'; 'SortOrder' = 'sort:order' }
                if ($PSBoundParameters.ContainsKey('Filters')) { foreach ($Key in $Filters.Keys) { $UriParameters["$Key"] = $Filters[$Key] } }
                if ($AllResults -and -not $PSBoundParameters.ContainsKey('ItemsPerPage')) { $UriParameters['pagination:itemsPerPage'] = 100 }
            }
            default {
                $ResourceUri = "/variants"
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
#EndRegion '.\Public\Filters\Get-TCGdexVariant.ps1' 207
#Region '.\Public\Series\Get-TCGdexSeries.ps1' -1

function Get-TCGdexSeries {
<#
    .SYNOPSIS
        Get all series / Find series by ID

    .DESCRIPTION
        Parameter set [ List ] - The Get-TCGdexSeries cmdlet invokes the GET method of the /series endpoint (Get all series)

        Returns a list of all available Pokemon TCG series, with support for filtering, sorting, and pagination

        Parameter set [ ById ] - The Get-TCGdexSeries cmdlet invokes the GET method of the /series/{serie} endpoint (Find series by ID)

        Returns detailed information about a specific series, including all sets in that series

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

    .PARAMETER SeriesId
        ID of serie to return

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
        Get-TCGdexSeries

        Returns the result of the /series endpoint

    .EXAMPLE
        Get-TCGdexSeries -Language 'fr'

        Returns the result of the /series endpoint in French

    .EXAMPLE
        Get-TCGdexSeries -Filters @{ name = 'Sword' } -SortField 'name' -SortOrder 'ASC'

        Returns the filtered result of the /series endpoint sorted by name

    .EXAMPLE
        Get-TCGdexSeries -Page 2 -ItemsPerPage 10

        Returns the second page of 10 items from the /series endpoint

    .EXAMPLE
        Get-TCGdexSeries -AllResults

        Returns every item from the /series endpoint by requesting every page of the results

    .EXAMPLE
        Get-TCGdexSeries -SeriesId 'swsh'

        Returns the result of the /series/{serie} endpoint

    .NOTES
        Endpoint : GET /series
        Endpoint : GET /series/{serie}

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Series/Get-TCGdexSeries.html
#>

    [CmdletBinding(DefaultParameterSetName = 'List')]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [Alias('Id', 'serie')]
        [ValidateNotNullOrEmpty()]
        [string]$SeriesId,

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
                $ResourceUri = "/series/$([System.Uri]::EscapeDataString($SeriesId))"
                $UriParameters = Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'SeriesId'
            }
            default {
                $ResourceUri = "/series"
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
#EndRegion '.\Public\Series\Get-TCGdexSeries.ps1' 191
#Region '.\Public\Sets\Get-TCGdexSet.ps1' -1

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
#EndRegion '.\Public\Sets\Get-TCGdexSet.ps1' 191

