---
document type: cmdlet
external help file: Celerium.TCGdex-Help.xml
grand_parent: Sets
HelpUri: https://celerium.github.io/Celerium.TCGdex/site/Sets/Get-TCGdexSet.html
Locale: en-US
Module Name: Celerium.TCGdex
parent: GET
PlatyPS schema version: 2024-05-01
title: Get-TCGdexSet
---

# Get-TCGdexSet

## SYNOPSIS

Get all sets / Find set by ID

## SYNTAX

### List (Default)

```
Get-TCGdexSet [-Filters <hashtable>] [-ItemsPerPage <long>] [-Page <long>] [-SortField <string>]
 [-SortOrder <string>] [-Language <string>] [-AllResults] [-NoCache] [<CommonParameters>]
```

### ById

```
Get-TCGdexSet [-SetId] <string> [-Language <string>] [-NoCache] [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

Parameter set [ List ] - The Get-TCGdexSet cmdlet invokes the GET method of the /sets endpoint (Get all sets)

Lists all Pokemon TCG sets with basic information, with support for filtering, sorting, and pagination

Parameter set [ ById ] - The Get-TCGdexSet cmdlet invokes the GET method of the /sets/{set} endpoint (Find set by ID)

Returns detailed information about a specific set, including its card list

Responses are cached in memory for one hour, use -NoCache to send a new request

## EXAMPLES

### EXAMPLE 1

```powershell
Get-TCGdexSet
```

Returns the result of the /sets endpoint

### EXAMPLE 2

```powershell
Get-TCGdexSet -Language 'fr'
```

Returns the result of the /sets endpoint in French

### EXAMPLE 3

```powershell
Get-TCGdexSet -Filters @{ name = 'Darkness' } -SortField 'name' -SortOrder 'ASC'
```

Returns the filtered result of the /sets endpoint sorted by name

### EXAMPLE 4

```powershell
Get-TCGdexSet -Page 2 -ItemsPerPage 10
```

Returns the second page of 10 items from the /sets endpoint

### EXAMPLE 5

```powershell
Get-TCGdexSet -AllResults
```

Returns every item from the /sets endpoint by requesting every page of the results

### EXAMPLE 6

```powershell
Get-TCGdexSet -SetId 'swsh3'
```

Returns the result of the /sets/{set} endpoint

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

### -ItemsPerPage

Number of items per page (applied when pagination:page is used)

Default value: 100

```yaml
Type: System.Int64
DefaultValue: 0
SupportsWildcards: false
Aliases: []
ParameterSets:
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

### -SetId

ID of set to return

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases:
- Id
- set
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

### -SortField

Field to sort results by (overrides default sorting)

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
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

Endpoint : GET /sets
Endpoint : GET /sets/{set}


## RELATED LINKS

- [](https://celerium.github.io/Celerium.TCGdex/site/Sets/Get-TCGdexSet.html)
