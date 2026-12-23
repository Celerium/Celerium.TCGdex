---
document type: cmdlet
external help file: Celerium.TCGdex-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexLanguage.html
Locale: en-US
Module Name: Celerium.TCGdex
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-TCGdexLanguage
---

# Get-TCGdexLanguage

## SYNOPSIS

Shows the language of the data returned by the TCGdex API

## SYNTAX

### __AllParameterSets

```
Get-TCGdexLanguage [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-TCGdexLanguage cmdlet shows the language which is added to the
base URI of every API call (set by Add-TCGdexLanguage)

When no language is set the TCGdex default language (en) is returned

## EXAMPLES

### EXAMPLE 1

```powershell
Get-TCGdexLanguage
```

Shows the current TCGdex API language code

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

- [](https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexLanguage.html)
