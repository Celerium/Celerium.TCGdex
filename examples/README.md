<h1 align="center">
  <br>
  <a href="http://Celerium.org"><img src="https://raw.githubusercontent.com/Celerium/Celerium.TCGdex/refs/heads/main/.github/images/PoSHGallery_Celerium.TCGdex.png" alt="_CeleriumDemo" width="200"></a>
  <br>
  Celerium.TCGdex_Examples
  <br>
</h1>

---

## Examples

- :book: Project documentation can be found on [Github Pages](https://celerium.github.io/Celerium.TCGdex/)
- :book: TCGdex's REST API documentation can be found on [tcgdex.dev](https://tcgdex.dev/)

Every example only uses read-only (GET) requests to the public TCGdex API (no API key is needed) and needs version 2.0.0 or later of the module. When the examples are run from this repository the module in the repository is used.

|Script                                                |Description                                                                          |
|------------------------------------------------------|-------------------------------------------------------------------------------------|
|[Get-TCGdexCardExample.ps1](Get-TCGdexCardExample.ps1)|Finds cards by name & returns a summary with the set, rarity, HP, & image url of each |
|[Get-TCGdexSetReport.ps1](Get-TCGdexSetReport.ps1)    |Creates a report of the sets of a series with their release date & card counts       |
|[Get-TCGdexRandomCard.ps1](Get-TCGdexRandomCard.ps1)  |Returns random cards, in a random language unless one is defined                     |
|[Save-TCGdexCardImage.ps1](Save-TCGdexCardImage.ps1)  |Saves the image of a card or of every card of a set to a local folder                |

```posh
.\Get-TCGdexCardExample.ps1 -Name 'eq:Furret' -Language fr -Verbose

.\Get-TCGdexSetReport.ps1 -SeriesId 'swsh' -Path .\SwordShield.csv

.\Get-TCGdexRandomCard.ps1 -Language ja -Count 3

# -WhatIf shows which images would be saved without downloading them
.\Save-TCGdexCardImage.ps1 -SetId 'swsh3' -Quality low -Extension webp -WhatIf
.\Save-TCGdexCardImage.ps1 -CardId 'swsh3-136'
```

:warning: Please note that the following examples are provided **"AS IS"** and only serve as a proof of concept to show possible uses of the [Celerium.TCGdex](https://github.com/Celerium/Celerium.TCGdex) PowerShell wrapper

---

## Buy me a coffee

Whether you use this project, have learned something from it, or just like it, please consider supporting it by buying me a coffee, so I can dedicate more time on open-source projects like this :)

<a href="https://www.buymeacoffee.com/Celerium" target="_blank"><img src="https://www.buymeacoffee.com/assets/img/guidelines/download-assets-sm-2.svg" alt="Buy Me A Coffee" style="width:150px;height:50px;"></a>
