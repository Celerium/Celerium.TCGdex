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
