---
document type: cmdlet
external help file: Celerium.TCGdex-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexBaseURI.html
Locale: en-US
Module Name: Celerium.TCGdex
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-TCGdexBaseURI
---

# Get-TCGdexBaseURI

## SYNOPSIS

Shows the TCGdex base URI

## SYNTAX

### Index (Default)

```
Get-TCGdexBaseURI [-AndLanguage] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-TCGdexBaseURI cmdlet shows the TCGdex base URI from
the global variable

## EXAMPLES

### EXAMPLE 1

```powershell
Get-TCGdexBaseURI
```

Shows the TCGdex base URI value defined in the global variable

### EXAMPLE 2

```powershell
Get-TCGdexBaseURI -AndLanguage
```

Shows the TCGdex base URI value with the language that is added to every request

## PARAMETERS

### -AndLanguage

Also include the language that is added to every request

Such as https://api.tcgdex.net/v2/en

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexBaseURI.html)
