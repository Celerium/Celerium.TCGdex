function Remove-TCGdexModuleSettings {
<#
    .SYNOPSIS
        Removes the stored TCGdex configuration folder

    .DESCRIPTION
        The Remove-TCGdexModuleSettings cmdlet removes the TCGdex folder and its files
        This cmdlet also has the option to remove the TCGdex variables as well

        By default configuration files are stored in the following location and will be removed:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER TCGdexConfigPath
        Define the location of the TCGdex configuration folder

        By default the configuration folder is located at:
            $env:USERPROFILE\Celerium.TCGdex

    .PARAMETER AndVariables
        Define if the TCGdex base URI & language variables should be removed as well

        By default the variables are not removed

    .EXAMPLE
        Remove-TCGdexModuleSettings

        Checks to see if the default configuration folder exists and removes it if it does

        The default location of the TCGdex configuration folder is:
            $env:USERPROFILE\Celerium.TCGdex

    .EXAMPLE
        Remove-TCGdexModuleSettings -TCGdexConfigPath C:\Celerium.TCGdex -AndVariables

        Checks to see if the defined configuration folder exists and removes it if it does
        If the TCGdex variables exist then they are removed as well

        The location of the TCGdex configuration folder in this example is:
            C:\Celerium.TCGdex

    .NOTES
        N/A

    .LINK
        https://celerium.github.io/Celerium.TCGdex/site/Internal/Remove-TCGdexModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Destroy', SupportsShouldProcess, ConfirmImpact = 'None')]
    param (
        [Parameter()]
        [Alias('ConfigPath', 'TCGdexConfPath')]
        [string]$TCGdexConfigPath = $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.TCGdex"}else{".Celerium.TCGdex"}) ),

        [Parameter()]
        [switch]$AndVariables
    )

    begin {}

    process {

        if (Test-Path $TCGdexConfigPath) {

            if ($PSCmdlet.ShouldProcess($TCGdexConfigPath, 'Remove the Celerium.TCGdex configuration folder')) {

                try {
                    Remove-Item -Path $TCGdexConfigPath -Recurse -Force -ErrorAction Stop
                }
                catch {
                    Write-Error "The Celerium.TCGdex configuration folder could not be removed from [ $TCGdexConfigPath ]: $($_.Exception.Message)"
                    return
                }

                if ($AndVariables) {
                    Remove-TCGdexBaseURI -Confirm:$false
                    Remove-Variable -Name 'TCGdexModuleLanguage' -Scope Global -Force -ErrorAction SilentlyContinue
                }

                if (-not (Test-Path $TCGdexConfigPath)) {
                    Write-Output "The Celerium.TCGdex configuration folder has been removed successfully from [ $TCGdexConfigPath ]"
                }
                else {
                    Write-Error "The Celerium.TCGdex configuration folder could not be removed from [ $TCGdexConfigPath ]"
                }

            }

        }
        else {
            Write-Warning "No configuration folder found at [ $TCGdexConfigPath ]"
        }

    }

    end {}

}
