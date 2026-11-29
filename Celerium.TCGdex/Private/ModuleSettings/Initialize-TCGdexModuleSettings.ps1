#Used to auto load either baseline settings or saved configurations when the module is imported
Import-TCGdexModuleSettings -Verbose:$false

#In-memory response cache used by Invoke-TCGdexRequest
Set-Variable -Name 'TCGdexModuleResponseCache' -Value @{} -Scope Global -Force
