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
