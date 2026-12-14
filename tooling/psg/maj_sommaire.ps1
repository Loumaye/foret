# Lot G86 : met à jour le sommaire (champ TOC) d'un .docx avec Word, s'il est installé sur le PC. Aucun autre changement.
param([string]$Path)
$ErrorActionPreference = "Stop"
$w = New-Object -ComObject Word.Application
$w.Visible = $false
$w.DisplayAlerts = 0
try {
  $d = $w.Documents.Open($Path, $false, $false, $false)
  foreach ($t in $d.TablesOfContents) { $t.Update() }
  $d.Save()
  $d.Close($false)
} finally { $w.Quit() }
