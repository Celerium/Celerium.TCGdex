<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-TCGdexSetReport.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-21
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Creates a report of the sets of a TCGdex series

.DESCRIPTION
    The Get-TCGdexSetReport script gets a series (/series/{serie}) and the details of each of its
    sets (/sets/{set}) to report the release date, the number of cards, & the legal formats of each set

    Every request is a read-only GET request, the TCGdex API does not use an API key

.PARAMETER SeriesId
    The ID of the series to report on, use Get-TCGdexSeries to list the series

    Default value: swsh

.PARAMETER Language
    The language of the data to return

    By default the module language is used (en)

.PARAMETER Path
    Saves the report to the defined CSV file

.EXAMPLE
    .\Get-TCGdexSetReport.ps1

    Returns a report of the sets of the Sword & Shield series

.EXAMPLE
    .\Get-TCGdexSetReport.ps1 -SeriesId 'sv' -Path .\ScarletViolet.csv -Verbose

    Returns a report of the sets of the Scarlet & Violet series & saves it to a CSV file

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
        [string]$SeriesId = 'swsh',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$Language,

        [Parameter()]
        [string]$Path
    )

#EndRegion  [ Parameters ]

    Write-Verbose ''
    Write-Verbose "START - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
    Write-Verbose ''

#Region     [ Prerequisites ]

    # Uses the module of this repository when it exists, otherwise the installed module
    if (-not (Get-Module -Name Celerium.TCGdex | Where-Object { $_.Version -ge [version]'2.0.0' })) {
        $LocalModule = Join-Path -Path (Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'Celerium.TCGdex') -ChildPath 'Celerium.TCGdex.psd1'
        if (Test-Path -Path $LocalModule) { Import-Module -Name $LocalModule -Force -Verbose:$false }
        else { Import-Module -Name Celerium.TCGdex -MinimumVersion 2.0.0 -Verbose:$false }
    }

    $LanguageParameter = @{}
    if ($Language) { $LanguageParameter.Language = $Language }

#EndRegion  [ Prerequisites ]

#Region     [ Sets ]

    Write-Verbose " - (1/2) - $(Get-Date -Format MM-dd-HH:mm) - Getting the series [ $SeriesId ]"

    $Series = Get-TCGdexSeries -SeriesId $SeriesId @LanguageParameter
    $Sets   = @($Series.sets)

    Write-Verbose " - (2/2) - $(Get-Date -Format MM-dd-HH:mm) - Getting the details of [ $($Sets.Count) ] sets"

    $Report = foreach ($Set in $Sets) {

        $Detail = Get-TCGdexSet -SetId $Set.id @LanguageParameter

        [PSCustomObject]@{
            Series          = $Series.name
            SetId           = $Detail.id
            Name            = $Detail.name
            ReleaseDate     = $Detail.releaseDate
            OfficialCards   = $Detail.cardCount.official
            TotalCards      = $Detail.cardCount.total
            Standard        = $Detail.legal.standard
            Expanded        = $Detail.legal.expanded
            Logo            = if ($Detail.logo) { "$($Detail.logo).png" } else { $null }
        }

    }

#EndRegion  [ Sets ]

#Region     [ Output ]

    $Report = @($Report | Sort-Object -Property ReleaseDate, SetId)

    if ($Path) { $Report | Export-Csv -Path $Path -NoTypeInformation }

    $Report

#EndRegion  [ Output ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''
