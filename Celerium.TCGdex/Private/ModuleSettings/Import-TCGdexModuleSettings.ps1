function Import-TCGdexModuleSettings {
<#
    .SYNOPSIS
        Imports the TCGdex BaseURI, language, & JSON configuration information to the current session

    .DESCRIPTION
        The Import-TCGdexModuleSettings cmdlet imports the TCGdex BaseURI, language, & JSON configuration
        information stored in the TCGdex configuration file to the users current session

        When no configuration file exists the default base URI (https://api.tcgdex.net/v2) & language (en)
        are used, the TCGdex API does not need an API key so the module works right after it is imported

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.TCGdex

        The TCGDEX_BASE_URI & TCGDEX_LANGUAGE environment variables are also supported and take
        precedence over the values stored in the configuration file

    .PARAMETER TCGdexConfigPath
        Define the location to store the TCGdex configuration file

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER TCGdexConfigFile
        Define the name of the TCGdex configuration file

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Import-TCGdexModuleSettings

        Validates that the configuration file created with the Export-TCGdexModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The default location of the TCGdex configuration file is:
            $env:USERPROFILE\Celerium.TCGdex\config.psd1

    .EXAMPLE
        Import-TCGdexModuleSettings -TCGdexConfigPath C:\Celerium.TCGdex -TCGdexConfigFile MyConfig.psd1

        Validates that the configuration file created with the Export-TCGdexModuleSettings cmdlet exists
        then imports the stored data into the current users session

        The location of the TCGdex configuration file in this example is:
            C:\Celerium.TCGdex\MyConfig.psd1

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Import-TCGdexModuleSettings.html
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

    begin {

        $TCGdexConfig = Join-Path -Path $TCGdexConfigPath -ChildPath $TCGdexConfigFile

        $ModuleVersion = if ($MyInvocation.MyCommand.Version) { $MyInvocation.MyCommand.Version.ToString() } else { '2.0.0' }

        switch ($PSVersionTable.PSEdition){
            'Core'      { $UserAgent = "Celerium.TCGdex/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.Platform) $($PSVersionTable.OS))" }
            'Desktop'   { $UserAgent = "Celerium.TCGdex/$ModuleVersion - WindowsPowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.BuildVersion))" }
            default     { $UserAgent = "Celerium.TCGdex/$ModuleVersion - PowerShell/$($PSVersionTable.PSVersion)" }
        }

    }

    process {

        Set-Variable -Name 'TCGdexModuleUserAgent'           -Value $UserAgent -Scope Global -Force
        Set-Variable -Name 'TCGdexModuleJSONConversionDepth' -Value 100 -Scope Global -Force

        # The TCGdex API is public, the default base uri & language are always set
        Add-TCGdexBaseURI
        Add-TCGdexLanguage

        if (Test-Path -Path $TCGdexConfig) {

            try {
                $TempConfig = Import-PowerShellDataFile -Path $TCGdexConfig -ErrorAction Stop

                if ($TempConfig.TCGdexModuleBaseUri) { Add-TCGdexBaseURI -BaseURI $TempConfig.TCGdexModuleBaseUri }
                if ($TempConfig.TCGdexModuleLanguage) { Add-TCGdexLanguage -Language $TempConfig.TCGdexModuleLanguage }

                if ($TempConfig.TCGdexModuleJSONConversionDepth) {
                    Set-Variable -Name 'TCGdexModuleJSONConversionDepth' -Value ([int]$TempConfig.TCGdexModuleJSONConversionDepth) -Scope Global -Force
                }

                Write-Verbose "Celerium.TCGdex Module configuration loaded successfully from [ $TCGdexConfig ]"
            }
            catch {
                Write-Warning "The Celerium.TCGdex Module configuration at [ $TCGdexConfig ] could not be loaded - $($_.Exception.Message)"
            }
            finally {
                Remove-Variable -Name 'TempConfig' -ErrorAction SilentlyContinue
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $TCGdexConfig ], using the default base uri & language"
        }

        # Environment variables take precedence & are the recommended method for CI\CD
        if ($env:TCGDEX_BASE_URI) {
            try { Add-TCGdexBaseURI -BaseURI $env:TCGDEX_BASE_URI }
            catch { Write-Warning "The TCGDEX_BASE_URI environment variable is not valid - $($_.Exception.Message)" }
        }

        if ($env:TCGDEX_LANGUAGE) {
            try { Add-TCGdexLanguage -Language $env:TCGDEX_LANGUAGE }
            catch { Write-Warning "The TCGDEX_LANGUAGE environment variable is not valid - $($_.Exception.Message)" }
        }

    }

    end {}

}
