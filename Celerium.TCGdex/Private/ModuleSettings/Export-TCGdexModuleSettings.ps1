function Export-TCGdexModuleSettings {
<#
    .SYNOPSIS
        Exports the TCGdex BaseURI, language, & JSON configuration information to file

    .DESCRIPTION
        The Export-TCGdexModuleSettings cmdlet exports the TCGdex BaseURI, language, & JSON
        configuration information to file

        The TCGdex API does not use an API key, so no secrets are stored in the file

    .PARAMETER TCGdexConfigPath
        Define the location to store the TCGdex configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER TCGdexConfigFile
        Define the name of the TCGdex configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Export-TCGdexModuleSettings

        Validates that the BaseURI, language, and JSON depth are set then exports their values
        to the current user's TCGdex configuration file located at:
            $env:USERPROFILE\Celerium.TCGdex\config.psd1

    .EXAMPLE
        Export-TCGdexModuleSettings -TCGdexConfigPath C:\Celerium.TCGdex -TCGdexConfigFile MyConfig.psd1

        Validates that the BaseURI, language, and JSON depth are set then exports their values
        to the current user's TCGdex configuration file located at:
            C:\Celerium.TCGdex\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Export-TCGdexModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    param (
        [Parameter()]
        [Alias('ConfigPath', 'TCGdexConfPath')]
        [string]$TCGdexConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.TCGdex"}else{".Celerium.TCGdex"}) ),

        [Parameter()]
        [Alias('ConfigFile', 'TCGdexConfFile')]
        [string]$TCGdexConfigFile = 'config.psd1'
    )

    begin {}

    process {

        $TCGdexConfig = Join-Path -Path $TCGdexConfigPath -ChildPath $TCGdexConfigFile

        $GlobalModuleVariables = @('TCGdexModuleBaseUri', 'TCGdexModuleJSONConversionDepth')

        $MissingVariables = foreach ($GlobalVariable in $GlobalModuleVariables) {
            if (-not (Get-Variable -Name $GlobalVariable -ErrorAction SilentlyContinue)) { $GlobalVariable }
        }

        if ($MissingVariables) {
            throw "Failed to export TCGdex Module settings, the required module variables [ $($MissingVariables -join ', ') ] are not set"
        }

        $Language = Get-TCGdexLanguage

        if ($IsWindows -or $PSEdition -eq 'Desktop') {
            New-Item -Path $TCGdexConfigPath -ItemType Directory -Force | ForEach-Object { $_.Attributes = $_.Attributes -bor "Hidden" }
        }
        else {
            New-Item -Path $TCGdexConfigPath -ItemType Directory -Force > $null
        }

@"
@{
    TCGdexModuleBaseUri             = '$($TCGdexModuleBaseUri -replace "'","''")'
    TCGdexModuleLanguage            = '$($Language -replace "'","''")'
    TCGdexModuleJSONConversionDepth = '$TCGdexModuleJSONConversionDepth'
}
"@ | Out-File -FilePath $TCGdexConfig -Force

    }

    end {}

}
