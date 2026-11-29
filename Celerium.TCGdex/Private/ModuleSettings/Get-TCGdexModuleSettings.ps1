function Get-TCGdexModuleSettings {
<#
    .SYNOPSIS
        Gets the saved TCGdex configuration settings

    .DESCRIPTION
        The Get-TCGdexModuleSettings cmdlet gets the saved TCGdex configuration settings
        from the local system

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER TCGdexConfigPath
        Define the location to store the TCGdex configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER TCGdexConfigFile
        Define the name of the TCGdex configuration file

        By default the configuration file is named:
            config.psd1

    .PARAMETER OpenConfigFile
        Opens the TCGdex configuration file

    .EXAMPLE
        Get-TCGdexModuleSettings

        Gets the contents of the configuration file that was created with the
        Export-TCGdexModuleSettings

        The default location of the TCGdex configuration file is:
            $env:USERPROFILE\Celerium.TCGdex\config.psd1

    .EXAMPLE
        Get-TCGdexModuleSettings -TCGdexConfigPath C:\Celerium.TCGdex -TCGdexConfigFile MyConfig.psd1 -OpenConfigFile

        Opens the configuration file from the defined location in the default editor

        The location of the TCGdex configuration file in this example is:
            C:\Celerium.TCGdex\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    param (
        [Parameter()]
        [Alias('ConfigPath', 'TCGdexConfPath')]
        [string]$TCGdexConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.TCGdex"}else{".Celerium.TCGdex"}) ),

        [Parameter()]
        [Alias('ConfigFile', 'TCGdexConfFile')]
        [string]$TCGdexConfigFile = 'config.psd1',

        [Parameter()]
        [Alias('OpenConfFile')]
        [switch]$OpenConfigFile
    )

    begin {
        $TCGdexConfig = Join-Path -Path $TCGdexConfigPath -ChildPath $TCGdexConfigFile
    }

    process {

        if (Test-Path -Path $TCGdexConfig) {

            if ($OpenConfigFile) {
                Invoke-Item -Path $TCGdexConfig
            }
            else {
                Import-PowerShellDataFile -Path $TCGdexConfig
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $TCGdexConfig ]"
        }

    }

    end {}

}
