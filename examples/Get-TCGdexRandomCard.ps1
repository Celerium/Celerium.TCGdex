<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-TCGdexRandomCard.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-21
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Returns random TCGdex cards

.DESCRIPTION
    The Get-TCGdexRandomCard script gets one random page of cards (/cards) and returns
    random cards from that page

    When no language is defined a random language is used (Get-TCGdexAvailableLanguages)

    Every request is a read-only GET request, the TCGdex API does not use an API key

.PARAMETER Language
    The language of the data to return

    By default a random language is used

.PARAMETER Count
    The number of random cards to return

    Default value: 1

.EXAMPLE
    .\Get-TCGdexRandomCard.ps1 -Count 3

    Returns 3 random cards in a random language

.EXAMPLE
    .\Get-TCGdexRandomCard.ps1 -Language ja -Count 3

    Returns 3 random cards in Japanese

.INPUTS
    N/A

.OUTPUTS
    PSCustomObject

.LINK
    https://github.com/Celerium/Celerium.TCGdex

#>

#Requires -Version 5.1

#Region     [ Parameters ]

    [CmdletBinding()]
    param (
        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$Language,

        [Parameter()]
        [ValidateRange(1, 100)]
        [int]$Count = 1
    )

#EndRegion  [ Parameters ]

#Region     [ Prerequisites ]

    # Uses the module of this repository when it exists, otherwise the installed module
    if (-not (Get-Module -Name Celerium.TCGdex | Where-Object { $_.Version -ge [version]'2.0.0' })) {
        $LocalModule = Join-Path -Path (Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'Celerium.TCGdex') -ChildPath 'Celerium.TCGdex.psd1'
        if (Test-Path -Path $LocalModule) { Import-Module -Name $LocalModule -Force -Verbose:$false }
        else { Import-Module -Name Celerium.TCGdex -MinimumVersion 2.0.0 -Verbose:$false }
    }

    if (-not $Language) {
        $Language = Get-TCGdexAvailableLanguages | Get-Random
        Write-Verbose "Using the randomly selected language [ $Language ]"
    }

#EndRegion  [ Prerequisites ]

#Region     [ Cards ]

    # A random page of 100 cards from the first 10 pages
    $Page   = Get-Random -Minimum 1 -Maximum 11
    $Cards  = @(Get-TCGdexCard -Page $Page -ItemsPerPage 100 -Language $Language)

    if ($Cards.Count -eq 0) {
        $Cards = @(Get-TCGdexCard -ItemsPerPage 100 -Language $Language)
    }

    if ($Cards.Count -eq 0) {
        Write-Warning "TCGdex returned no cards for the language [ $Language ]"
        return
    }

    $Cards | Get-Random -Count ([Math]::Min($Count, $Cards.Count))

#EndRegion  [ Cards ]
