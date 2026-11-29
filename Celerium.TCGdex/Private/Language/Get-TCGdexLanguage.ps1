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
