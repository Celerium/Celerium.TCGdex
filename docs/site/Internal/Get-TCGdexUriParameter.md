---
document type: cmdlet
external help file: Celerium.TCGdex-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexUriParameter.html
Locale: en-US
Module Name: Celerium.TCGdex
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-TCGdexUriParameter
---

# Get-TCGdexUriParameter

## SYNOPSIS

Gets the query string parameters from a public function

## SYNTAX

### __AllParameterSets

```
Get-TCGdexUriParameter [-BoundParameter] <hashtable> [[-Exclude] <string[]>]
 [[-NameMap] <hashtable>] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Get-TCGdexUriParameter cmdlet filters the bound parameters of a public
function down to only the ones that are sent as query string parameters

PowerShell common parameters, module parameters (AllResults, Language, & NoCache), and any
parameter used elsewhere in the request (such as path parameters) are removed

This is an internal helper function that is used by all public functions

## EXAMPLES

### EXAMPLE 1

```powershell
Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -Exclude 'SetId'
```

Returns a hashtable of all bound parameters except common parameters & SetId

### EXAMPLE 2

```powershell
Get-TCGdexUriParameter -BoundParameter $PSBoundParameters -NameMap @{ 'Page' = 'pagination:page' }
```

Returns a hashtable of all bound parameters where the Page parameter is sent as pagination:page

## PARAMETERS

### -BoundParameter

The $PSBoundParameters hashtable of the calling function

```yaml
Type: System.Collections.Hashtable
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Exclude

Names of parameters that are not query string parameters

```yaml
Type: System.String[]
DefaultValue: '@()'
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -NameMap

Hashtable that maps a PowerShell parameter name to the API parameter name

Parameters without a mapping are sent using their PascalCase name with the first letter lowercased (Filter = filter)

```yaml
Type: System.Collections.Hashtable
DefaultValue: '@{}'
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 2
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

### System.Collections.Hashtable

{{ Fill in the Description }}

## NOTES

N/A


## RELATED LINKS

- [](https://celerium.github.io/Celerium.TCGdex/site/Internal/Get-TCGdexUriParameter.html)
