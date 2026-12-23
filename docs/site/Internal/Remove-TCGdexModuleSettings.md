---
document type: cmdlet
external help file: Celerium.TCGdex-Help.xml
grand_parent: Internal
HelpUri: https://celerium.github.io/Celerium.TCGdex/site/Internal/Remove-TCGdexModuleSettings.html
Locale: en-US
Module Name: Celerium.TCGdex
parent: DELETE
PlatyPS schema version: 2024-05-01
title: Remove-TCGdexModuleSettings
---

# Remove-TCGdexModuleSettings

## SYNOPSIS

Removes the stored TCGdex configuration folder

## SYNTAX

### Destroy (Default)

```
Remove-TCGdexModuleSettings [[-TCGdexConfigPath] <string>] [-AndVariables] [-WhatIf] [-Confirm]
 [<CommonParameters>]
```

## ALIASES

This cmdlet has the following aliases,
  - None

## DESCRIPTION

The Remove-TCGdexModuleSettings cmdlet removes the TCGdex folder and its files
This cmdlet also has the option to remove the TCGdex variables as well

By default configuration files are stored in the following location and will be removed:
    $env:USERPROFILE\Celerium.TCGdex

## EXAMPLES

### EXAMPLE 1

```powershell
Remove-TCGdexModuleSettings
```

Checks to see if the default configuration folder exists and removes it if it does

The default location of the TCGdex configuration folder is:
    $env:USERPROFILE\Celerium.TCGdex

### EXAMPLE 2

```powershell
Remove-TCGdexModuleSettings -TCGdexConfigPath C:\Celerium.TCGdex -AndVariables
```

Checks to see if the defined configuration folder exists and removes it if it does
If the TCGdex variables exist then they are removed as well

The location of the TCGdex configuration folder in this example is:
    C:\Celerium.TCGdex

## PARAMETERS

### -AndVariables

Define if the TCGdex base URI & language variables should be removed as well

By default the variables are not removed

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

### -Confirm

Prompts you for confirmation before running the cmdlet.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- cf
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

### -TCGdexConfigPath

Define the location of the TCGdex configuration folder

By default the configuration folder is located at:
    $env:USERPROFILE\Celerium.TCGdex

```yaml
Type: System.String
DefaultValue: $(Join-Path -Path $home -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop') {"Celerium.TCGdex"}else{".Celerium.TCGdex"}) )
SupportsWildcards: false
Aliases:
- ConfigPath
- TCGdexConfPath
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -WhatIf

Runs the command in a mode that only reports what would happen without performing the actions.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- wi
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

- [](https://celerium.github.io/Celerium.TCGdex/site/Internal/Remove-TCGdexModuleSettings.html)
