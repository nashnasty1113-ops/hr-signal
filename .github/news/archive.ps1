function Get-ArchiveArticles {
    $indexPath = Join-Path $PSScriptRoot '../../index.html'
    $reader = Get-Content -LiteralPath $indexPath -Raw -Encoding utf8
    if ($reader -notmatch 'databaseURL\s*:\s*["''](https://[^"'']+)') { throw 'Published edition endpoint is unavailable' }
    $endpoint = $Matches[1].TrimEnd('/') + '/editions.json'
    $data = Invoke-RestMethod -Uri $endpoint -TimeoutSec 20
    $knownCategories = @($categoryRules.Keys)
    foreach ($entry in $data.PSObject.Properties) {
        $edition = $entry.Value
        $period = $edition.period_start
        if ($period -notmatch '^\d{4}-\d{2}-\d{2}$') { $period = $edition.date }
        if ($period -notmatch '^\d{4}-\d{2}-\d{2}$') { continue }
        foreach ($section in $edition.sections) {
            foreach ($article in $section.articles) {
                if (!$article.title) { continue }
                $category = if ($article.category) { $article.category } else { $section.title }
                if ($category -notin $knownCategories) { continue }
                $link = [string]$article.url
                $link = $link -replace '#.*$' -replace '([?&])(?:utm_[^=]*|fbclid|gclid)=[^&]*', '$1' -replace '\?&', '?' -replace '[?&]+$', ''
                [pscustomobject]@{
                    title = [string]$article.title
                    summary = [string]($article.summary, $article.sub -join ' ')
                    url = $link
                    category = $category
                    period = [string]$period
                }
            }
        }
    }
}

