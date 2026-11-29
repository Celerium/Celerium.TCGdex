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
