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
