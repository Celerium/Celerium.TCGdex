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
