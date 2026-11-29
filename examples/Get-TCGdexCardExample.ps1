<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Get-TCGdexCardExample.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-21
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Finds TCGdex cards by name & returns a summary of each card

.DESCRIPTION
    The Get-TCGdexCardExample script finds the cards with the defined name (a filter on the /cards endpoint)
    and gets the details of each card (/cards/{cardId}) to return a summary with the set, rarity, & HP

    Every request is a read-only GET request, the TCGdex API does not use an API key

.PARAMETER Name
    The name of the cards to find, the TCGdex filter operators can be used (eq:Pikachu, like:Pika)

    Default value: eq:Pikachu

.PARAMETER Language
    The language of the data to return

    By default the module language is used (en)

.PARAMETER MaximumCards
    The maximum number of cards to return

    Default value: 10

.PARAMETER Path
    Saves the summary to the defined CSV file

.EXAMPLE
    .\Get-TCGdexCardExample.ps1

    Returns a summary of the first 10 cards named Pikachu

.EXAMPLE
    .\Get-TCGdexCardExample.ps1 -Name 'eq:Furret' -Language fr -Path .\Furret.csv -Verbose

    Returns a summary of the cards named Furret with the French data & saves it to a CSV file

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
        [string]$Name = 'eq:Pikachu',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$Language,

        [Parameter()]
        [ValidateRange(1, 100)]
        [int]$MaximumCards = 10,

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

#Region     [ Cards ]

    Write-Verbose " - (1/2) - $(Get-Date -Format MM-dd-HH:mm) - Finding the cards named [ $Name ]"

    $Cards = @(Get-TCGdexCard -Filters @{ name = $Name } -SortField 'id' -SortOrder 'ASC' -ItemsPerPage $MaximumCards @LanguageParameter)

    Write-Verbose " - (2/2) - $(Get-Date -Format MM-dd-HH:mm) - Getting the details of [ $($Cards.Count) ] cards"

    $Summary = foreach ($Card in $Cards) {

        $Detail = Get-TCGdexCard -CardId $Card.id @LanguageParameter

        [PSCustomObject]@{
            Id          = $Detail.id
            Name        = $Detail.name
            Set         = $Detail.set.name
            Number      = $Detail.localId
            Category    = $Detail.category
            Rarity      = $Detail.rarity
            HP          = $Detail.hp
            Types       = (@($Detail.types) -join ', ')
            Illustrator = $Detail.illustrator
            Image       = if ($Detail.image) { "$($Detail.image)/high.png" } else { $null }
        }

    }

#EndRegion  [ Cards ]

#Region     [ Output ]

    if ($Path) { $Summary | Export-Csv -Path $Path -NoTypeInformation }

    $Summary

#EndRegion  [ Output ]

Write-Verbose ''
Write-Verbose "END - $(Get-Date -Format yyyy-MM-dd-HH:mm)"
Write-Verbose ''
