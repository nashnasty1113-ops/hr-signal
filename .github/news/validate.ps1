$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'classify.ps1')
. (Join-Path $PSScriptRoot 'archive.ps1')

$rows = @(Get-ArchiveArticles)
foreach ($row in $rows) {
    $classification = Get-ArticleClassification $row.title
    Add-Member -InputObject $row -NotePropertyMembers @{
        ruleCategory = $classification.category
        reviewNeeded = $classification.reviewNeeded
    }
}
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
$OutputEncoding = [Text.UTF8Encoding]::new($false)
$payload = @{archive=$rows} | ConvertTo-Json -Depth 5 -Compress
$payload | node (Join-Path $PSScriptRoot 'classify-history.cjs') validate
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

