---
document type: cmdlet
external help file: Celerium.TCGdex-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexAvailableLanguages.html
Locale: en-US
Module Name: Celerium.TCGdex
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-TCGdexAvailableLanguages
---

# Get-TCGdexAvailableLanguages

## SYNOPSIS

Lists the languages supported by the TCGdex API

## SYNTAX

### __AllParameterSets

```
Get-TCGdexAvailableLanguages [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-TCGdexAvailableLanguages cmdlet lists the language codes that can be used
with Add-TCGdexLanguage & the -Language parameter of the public functions

The languages come from the lang server variable of the TCGdex OpenAPI spec, which the
public functions are generated from (the allowed values of their -Language parameter)

## EXAMPLES

### EXAMPLE 1

```powershell
Get-TCGdexAvailableLanguages
```

Lists every language code supported by the TCGdex API

## PARAMETERS

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

### System.String

{{ Fill in the Description }}

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexAvailableLanguages.html)
