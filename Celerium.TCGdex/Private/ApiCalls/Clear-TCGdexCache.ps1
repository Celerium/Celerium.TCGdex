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
