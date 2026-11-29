---
document type: module
Help Version: 1.0.0.0
HelpInfoUri: 
Locale: en-US
Module Guid: c128ddb9-781d-4746-991c-92dcd14b861a
Module Name: Celerium.TCGdex
PlatyPS schema version: 2024-05-01
title: Celerium.TCGdex Module
parent: Home
---

# Celerium.TCGdex Module

## Description

This module provides a PowerShell wrapper for the public TCGdex REST API (v2), a multilingual Pokemon Trading Card Game (TCG) database of cards, sets, series, & card attributes. Every endpoint has a Get-TCGdex* function that supports the TCGdex filtering, sorting, pagination, & language options. The API is read-only & does not use an API key

## Celerium.TCGdex

### [Add-TCGdexBaseURI](site/Internal/Add-TCGdexBaseURI.md)

Sets the base URI for the TCGdex API connection

### [Add-TCGdexLanguage](site/Internal/Add-TCGdexLanguage.md)

Sets the language of the data returned by the TCGdex API

### [Clear-TCGdexCache](site/Internal/Clear-TCGdexCache.md)

Clears the cached TCGdex API responses

### [ConvertTo-TCGdexQueryString](site/Internal/ConvertTo-TCGdexQueryString.md)

Converts uri filter parameters into a query string

### [Export-TCGdexModuleSettings](site/Internal/Export-TCGdexModuleSettings.md)

Exports the TCGdex BaseURI, language, & JSON configuration information to file

### [Get-TCGdexAvailableLanguages](site/Internal/Get-TCGdexAvailableLanguages.md)

Lists the languages supported by the TCGdex API

### [Get-TCGdexBaseURI](site/Internal/Get-TCGdexBaseURI.md)

Shows the TCGdex base URI

### [Get-TCGdexCachedResponse](site/Internal/Get-TCGdexCachedResponse.md)

Gets one cached TCGdex response or lists all unexpired cached responses

### [Get-TCGdexCard](site/Cards/Get-TCGdexCard.md)

Fetch the list of cards / Find card by ID / Find card by set and local ID

### [Get-TCGdexCategory](site/Filters/Get-TCGdexCategory.md)

Get all categories / Get cards by category

### [Get-TCGdexDexId](site/Filters/Get-TCGdexDexId.md)

Get all Pokedex IDs / Get cards by Pokedex ID

### [Get-TCGdexEnergyType](site/Filters/Get-TCGdexEnergyType.md)

Get all energy types / Get cards by energy type

### [Get-TCGdexHP](site/Filters/Get-TCGdexHP.md)

Get all HP values / Get cards by HP value

### [Get-TCGdexIllustrator](site/Filters/Get-TCGdexIllustrator.md)

Get all illustrators / Get cards by illustrator

### [Get-TCGdexLanguage](site/Internal/Get-TCGdexLanguage.md)

Shows the language of the data returned by the TCGdex API

### [Get-TCGdexModuleSettings](site/Internal/Get-TCGdexModuleSettings.md)

Gets the saved TCGdex configuration settings

### [Get-TCGdexRarity](site/Filters/Get-TCGdexRarity.md)

Get all rarities / Get cards by rarity

### [Get-TCGdexRegulationMark](site/Filters/Get-TCGdexRegulationMark.md)

Get all regulation marks / Get cards by regulation mark

### [Get-TCGdexRetreat](site/Filters/Get-TCGdexRetreat.md)

Get all retreat costs / Get cards by retreat cost

### [Get-TCGdexSeries](site/Series/Get-TCGdexSeries.md)

Get all series / Find series by ID

### [Get-TCGdexSet](site/Sets/Get-TCGdexSet.md)

Get all sets / Find set by ID

### [Get-TCGdexStage](site/Filters/Get-TCGdexStage.md)

Get all Pokemon stages / Get cards by stage

### [Get-TCGdexSuffix](site/Filters/Get-TCGdexSuffix.md)

Get all card suffixes / Get cards by suffix

### [Get-TCGdexTrainerType](site/Filters/Get-TCGdexTrainerType.md)

Get all trainer types / Get cards by trainer type

### [Get-TCGdexType](site/Filters/Get-TCGdexType.md)

Get all types / Get cards by type

### [Get-TCGdexUriParameter](site/Internal/Get-TCGdexUriParameter.md)

Gets the query string parameters from a public function

### [Get-TCGdexVariant](site/Filters/Get-TCGdexVariant.md)

Get all card variants / Get cards by variant

### [Import-TCGdexModuleSettings](site/Internal/Import-TCGdexModuleSettings.md)

Imports the TCGdex BaseURI, language, & JSON configuration information to the current session

### [Invoke-TCGdexRequest](site/Internal/Invoke-TCGdexRequest.md)

Makes an API request to the TCGdex API

### [Remove-TCGdexBaseURI](site/Internal/Remove-TCGdexBaseURI.md)

Removes the TCGdex base URI global variable

### [Remove-TCGdexModuleSettings](site/Internal/Remove-TCGdexModuleSettings.md)

Removes the stored TCGdex configuration folder

### [Set-TCGdexCachedResponse](site/Internal/Set-TCGdexCachedResponse.md)

Stores a TCGdex response in the in-memory cache
