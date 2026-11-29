---
title: Tracking CSV
parent: Home
nav_order: 2
---

# Tracking CSV

When updating the documentation for this project, the tracking CSV plays a huge part in organizing of the markdown documents. Any new functions or endpoints should be added to the tracking CSV when publishing an updated module or documentation version

{: .warning }
I recommend downloading the CSV from the link provided rather then viewing the table below

[Tracking CSV](https://github.com/Celerium/Celerium.TCGdex/blob/main/docs/endpoints.csv)

---

## CSV markdown table

|Category|EndpointUri|Method|Function|Example|Complete|Notes|
|--------|-----------|------|--------|-------|--------|-----|
|Internal||DELETE|Clear-TCGdexCache|N/A|Yes||
|Internal||GET|ConvertTo-TCGdexQueryString|N/A|Yes||
|Internal||GET|Get-TCGdexCachedResponse|N/A|Yes||
|Internal||GET|Get-TCGdexUriParameter|N/A|Yes||
|Internal||GET|Invoke-TCGdexRequest|N/A|Yes||
|Internal||PUT|Set-TCGdexCachedResponse|N/A|Yes||
|Internal||PUT|Add-TCGdexBaseURI|N/A|Yes||
|Internal||GET|Get-TCGdexBaseURI|N/A|Yes||
|Internal||DELETE|Remove-TCGdexBaseURI|N/A|Yes||
|Internal||PUT|Add-TCGdexLanguage|N/A|Yes||
|Internal||GET|Get-TCGdexAvailableLanguages|N/A|Yes||
|Internal||GET|Get-TCGdexLanguage|N/A|Yes||
|Internal||PUT|Export-TCGdexModuleSettings|N/A|Yes||
|Internal||GET|Get-TCGdexModuleSettings|N/A|Yes||
|Internal||GET|Import-TCGdexModuleSettings|N/A|Yes||
|Internal||DELETE|Remove-TCGdexModuleSettings|N/A|Yes||
|Cards|/cards|GET|Get-TCGdexCard|Get-TCGdexCardExample|Yes|Parameter set List; Paged|
|Cards|/cards/{cardId}|GET|Get-TCGdexCard|Get-TCGdexCardExample|Yes|Parameter set ById|
|Filters|/categories|GET|Get-TCGdexCategory||Yes|Parameter set List; Paged|
|Filters|/categories/{category}|GET|Get-TCGdexCategory||Yes|Parameter set ById; Paged|
|Filters|/dex-ids|GET|Get-TCGdexDexId||Yes|Parameter set List; Paged|
|Filters|/dex-ids/{dexId}|GET|Get-TCGdexDexId||Yes|Parameter set ById; Paged|
|Filters|/energy-types|GET|Get-TCGdexEnergyType||Yes|Parameter set List; Paged|
|Filters|/energy-types/{energy-type}|GET|Get-TCGdexEnergyType||Yes|Parameter set ById; Paged|
|Filters|/hp|GET|Get-TCGdexHP||Yes|Parameter set List; Paged|
|Filters|/hp/{hp}|GET|Get-TCGdexHP||Yes|Parameter set ById; Paged|
|Filters|/illustrators|GET|Get-TCGdexIllustrator||Yes|Parameter set List; Paged|
|Filters|/illustrators/{illustrator}|GET|Get-TCGdexIllustrator||Yes|Parameter set ById; Paged|
|Filters|/rarities|GET|Get-TCGdexRarity||Yes|Parameter set List; Paged|
|Filters|/rarities/{rarity}|GET|Get-TCGdexRarity||Yes|Parameter set ById; Paged|
|Filters|/regulation-marks|GET|Get-TCGdexRegulationMark||Yes|Parameter set List; Paged|
|Filters|/regulation-marks/{regulation-mark}|GET|Get-TCGdexRegulationMark||Yes|Parameter set ById; Paged|
|Filters|/retreats|GET|Get-TCGdexRetreat||Yes|Parameter set List; Paged|
|Filters|/retreats/{retreat}|GET|Get-TCGdexRetreat||Yes|Parameter set ById; Paged|
|Series|/series|GET|Get-TCGdexSeries|Get-TCGdexSetReport|Yes|Parameter set List; Paged|
|Series|/series/{serie}|GET|Get-TCGdexSeries|Get-TCGdexSetReport|Yes|Parameter set ById|
|Sets|/sets|GET|Get-TCGdexSet|Get-TCGdexSetReport|Yes|Parameter set List; Paged|
|Sets|/sets/{set}|GET|Get-TCGdexSet|Get-TCGdexSetReport|Yes|Parameter set ById|
|Cards|/sets/{set}/{cardLocalId}|GET|Get-TCGdexCard|Get-TCGdexCardExample|Yes|Parameter set BySet|
|Filters|/stages|GET|Get-TCGdexStage||Yes|Parameter set List; Paged|
|Filters|/stages/{stage}|GET|Get-TCGdexStage||Yes|Parameter set ById; Paged|
|Filters|/suffixes|GET|Get-TCGdexSuffix||Yes|Parameter set List; Paged|
|Filters|/suffixes/{suffix}|GET|Get-TCGdexSuffix||Yes|Parameter set ById; Paged|
|Filters|/trainer-types|GET|Get-TCGdexTrainerType||Yes|Parameter set List; Paged|
|Filters|/trainer-types/{trainer-type}|GET|Get-TCGdexTrainerType||Yes|Parameter set ById; Paged|
|Filters|/types|GET|Get-TCGdexType||Yes|Parameter set List; Paged|
|Filters|/types/{type}|GET|Get-TCGdexType||Yes|Parameter set ById; Paged|
|Filters|/variants|GET|Get-TCGdexVariant||Yes|Parameter set List; Paged|
|Filters|/variants/{variant}|GET|Get-TCGdexVariant||Yes|Parameter set ById; Paged|
