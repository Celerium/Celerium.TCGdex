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
