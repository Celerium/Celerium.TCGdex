---
document type: cmdlet
external help file: Celerium.TCGdex-Help.xml
grand_parent: Filters
HelpUri: https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexIllustrator.html
Locale: en-US
Module Name: Celerium.TCGdex
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-TCGdexIllustrator
---

# Get-TCGdexIllustrator

## SYNOPSIS

Get all illustrators / Get cards by illustrator

## SYNTAX

### List (Default)

```
Get-TCGdexIllustrator [-ItemsPerPage <long>] [-Page <long>] [-SortField <string>]
 [-SortOrder <string>] [-Language <string>] [-AllResults] [-NoCache] [<CommonParameters>]
```

### ById

```
Get-TCGdexIllustrator [-Illustrator] <string> [-ItemsPerPage <long>] [-Page <long>]
 [-SortField <string>] [-SortOrder <string>] [-Filters <hashtable>] [-Language <string>]
 [-AllResults] [-NoCache] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

Parameter set [ List ] - The Get-TCGdexIllustrator cmdlet invokes the GET method of the /illustrators endpoint (Get all illustrators)

Returns a list of all card illustrators, with support for sorting and pagination

Parameter set [ ById ] - The Get-TCGdexIllustrator cmdlet invokes the GET method of the /illustrators/{illustrator} endpoint (Get cards by illustrator)

Returns cards by the specified illustrator, with support for filtering, sorting, and pagination

Responses are cached in memory for one hour, use -NoCache to send a new request

## EXAMPLES

### EXAMPLE 1

```powershell
Get-TCGdexIllustrator
```

Returns the result of the /illustrators endpoint

### EXAMPLE 2

```powershell
Get-TCGdexIllustrator -Language 'fr'
```

Returns the result of the /illustrators endpoint in French

### EXAMPLE 3

```powershell
Get-TCGdexIllustrator -Page 2 -ItemsPerPage 10
```

Returns the second page of 10 items from the /illustrators endpoint

### EXAMPLE 4

```powershell
Get-TCGdexIllustrator -AllResults
```

Returns every item from the /illustrators endpoint by requesting every page of the results

### EXAMPLE 5

```powershell
Get-TCGdexIllustrator -Illustrator 'Ken Sugimori'
```

Returns the result of the /illustrators/{illustrator} endpoint

### EXAMPLE 6

```powershell
Get-TCGdexIllustrator -Illustrator 'Ken Sugimori' -Filters @{ name = 'Pikachu' } -SortField 'name' -SortOrder 'ASC'
```

Returns the filtered result of the /illustrators/{illustrator} endpoint sorted by name

### EXAMPLE 7

```powershell
Get-TCGdexIllustrator -Illustrator 'Ken Sugimori' -Page 2 -ItemsPerPage 10
```

Returns the second page of 10 items from the /illustrators/{illustrator} endpoint

### EXAMPLE 8

```powershell
Get-TCGdexIllustrator -Illustrator 'Ken Sugimori' -AllResults
```

Returns every item from the /illustrators/{illustrator} endpoint by requesting every page of the results

## PARAMETERS

### -AllResults

Returns all items from the endpoint by requesting every page of the results

When ItemsPerPage is not defined 100 items are requested with each page

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases:
- AllPages
ParameterSets:
- Name: ById
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Filters

Filter results by field value.

Supports various operators:
- Default/'like:' - Laxist equality (contains, case insensitive)
- 'not:'/'notlike:' - Laxist inequality
- 'eq:' - Strict equality
- 'neq:' - Strict inequality
- 'gte:' - Greater than or equal (numbers)
- 'lte:' - Less than or equal (numbers)
- 'gt:' - Greater than (numbers)
- 'lt:' - Less than (numbers)
- 'null:' - Field is null
- 'notnull:' - Field is not null
- Multiple values with '|' (e.g., 'name=eq:Furret|Pikachu')

Every key of the hashtable is sent as its own query parameter, such as @{ name = 'eq:Pikachu' }.
An array value is joined with a pipe (|) to match any of the values

```yaml
Type: System.Collections.Hashtable
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ById
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Illustrator

The illustrator of the cards to return, such as Ken Sugimori

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases:
- Id
ParameterSets:
- Name: ById
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ItemsPerPage

Number of items per page (applied when pagination:page is used)

Default value: 100

```yaml
Type: System.Int64
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ById
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Language

The language of the data to return

When not defined the module language is used, see Add-TCGdexLanguage & Get-TCGdexLanguage (default: en)

Allowed values:
'en', 'fr', 'es', 'es-mx', 'it', 'pt', 'pt-br', 'pt-pt', 'zh-cn', 'zh-tw', 'ja', 'ko', 'th'

```yaml
Type: System.String
DefaultValue: ''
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

### -NoCache

Sends a new request instead of returning a cached response, the response is not cached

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

### -Page

Page number for paginated results

Default value: 1

```yaml
Type: System.Int64
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ById
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -SortField

Field to sort results by (overrides default sorting)

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ById
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -SortOrder

Order to sort results (ASC or DESC)

Allowed values:
'ASC', 'DESC'

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ById
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
- Name: List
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

### System.String

{{ Fill in the Description }}

## OUTPUTS

## NOTES

Endpoint : GET /illustrators
Endpoint : GET /illustrators/{illustrator}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.TCGdex/site/Filters/Get-TCGdexIllustrator.html)
