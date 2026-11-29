<#
.NOTES
    Copyright 1990-2027 Celerium

    NAME: Save-TCGdexCardImage.ps1
    Type: PowerShell

        AUTHOR:  David Schulte
        DATE:    2026-11-21
        EMAIL:   celerium@Celerium.org

.SYNOPSIS
    Saves the images of TCGdex cards to a local folder

.DESCRIPTION
    The Save-TCGdexCardImage script saves the image of a card (-CardId) or the images of
    every card of a set (-SetId) to a local folder

    The card data is read with read-only GET requests, the images are downloaded from the
    TCGdex asset server (the image url of each card). Existing files are skipped unless -Overwrite is used

.PARAMETER CardId
    The global ID of the card, such as swsh3-136

.PARAMETER SetId
    Saves the image of every card of the set, such as swsh3

.PARAMETER Quality
    The image quality

    Allowed values: high, low

    Default value: high

.PARAMETER Extension
    The image format

    Allowed values: png, webp, jpg

    Default value: png

.PARAMETER Language
    The language of the card images

    By default the module language is used (en)

.PARAMETER OutputFolder
    The folder to save the images in

    Default value: .\Images (in the examples folder)

.PARAMETER Overwrite
    Replaces images that already exist

.EXAMPLE
    .\Save-TCGdexCardImage.ps1 -CardId 'swsh3-136'

    Saves the high quality PNG image of the card

.EXAMPLE
    .\Save-TCGdexCardImage.ps1 -SetId 'swsh3' -Quality low -Extension webp -WhatIf

    Shows which images of the set would be saved without downloading them

.INPUTS
    N/A

.OUTPUTS
    System.IO.FileInfo

.LINK
    https://github.com/Celerium/Celerium.TCGdex

#>

#Requires -Version 5.1

#Region     [ Parameters ]

    [CmdletBinding(DefaultParameterSetName = 'Card', SupportsShouldProcess = $true)]
    param (
        [Parameter(Mandatory = $true, ParameterSetName = 'Card')]
        [ValidateNotNullOrEmpty()]
        [string]$CardId,

        [Parameter(Mandatory = $true, ParameterSetName = 'Set')]
        [ValidateNotNullOrEmpty()]
        [string]$SetId,

        [Parameter()]
        [ValidateSet('high', 'low')]
        [string]$Quality = 'high',

        [Parameter()]
        [ValidateSet('png', 'webp', 'jpg')]
        [string]$Extension = 'png',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$Language,

        [Parameter()]
        [string]$OutputFolder = (Join-Path -Path $PSScriptRoot -ChildPath 'Images'),

        [Parameter()]
        [switch]$Overwrite
    )

#EndRegion  [ Parameters ]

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

    $Cards = if ($PSCmdlet.ParameterSetName -eq 'Set') { @((Get-TCGdexSet -SetId $SetId @LanguageParameter).cards) }
             else { @(Get-TCGdexCard -CardId $CardId @LanguageParameter) }

    if (-not (Test-Path -Path $OutputFolder -PathType Container)) {
        if ($PSCmdlet.ShouldProcess($OutputFolder, 'Create the image folder')) { New-Item -Path $OutputFolder -ItemType Directory -Force > $null }
    }

    foreach ($Card in $Cards) {

        if (-not $Card.image) {
            Write-Warning "The card [ $($Card.id) ] does not have an image"
            continue
        }

        $SafeId         = $Card.id -replace '[^A-Za-z0-9._-]', '_'
        $Destination    = Join-Path -Path $OutputFolder -ChildPath "$SafeId-$Quality.$Extension"

        if ((Test-Path -LiteralPath $Destination) -and -not $Overwrite) {
            Write-Verbose "Skipping the existing image [ $Destination ]"
            continue
        }

        if ($PSCmdlet.ShouldProcess($Destination, "Save the image of [ $($Card.id) ]")) {
            Invoke-WebRequest -Uri "$($Card.image)/$Quality.$Extension" -Method Get -OutFile $Destination -UseBasicParsing -ErrorAction Stop
            Get-Item -LiteralPath $Destination
        }

    }

#EndRegion  [ Cards ]
