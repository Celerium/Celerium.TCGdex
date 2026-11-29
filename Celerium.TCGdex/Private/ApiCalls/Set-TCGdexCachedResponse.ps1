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
