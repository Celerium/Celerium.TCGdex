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
