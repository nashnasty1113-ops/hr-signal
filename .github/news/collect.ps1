param(
    [Parameter(Mandatory)][string]$OutputPath,
    [string]$PublisherFeedsEnabled = $env:HR_SIGNAL_PUBLISHER_RSS
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'classify.ps1')
. (Join-Path $PSScriptRoot 'rss-keywords.ps1')
$keywordSettings = Read-KeywordSettings (Join-Path $PSScriptRoot '../../rss-keywords.json')
$standardFeeds = @(
    @{ Id='moel-policy'; Source='고용노동부'; Url='https://www.moel.go.kr/rss/policy.do'; Topic='hr'; Section='정책자료' }
    @{ Id='labortoday'; Source='매일노동뉴스'; Url='https://www.labortoday.co.kr/rss/allArticle.xml'; Topic='hr'; Section='전체 기사' }
    @{ Id='newswire-appointments'; Source='뉴스와이어'; Url='https://api.newswire.co.kr/rss/theme/105'; Topic='hr'; Section='인사' }
    @{ Id='newswire-culture'; Source='뉴스와이어'; Url='https://api.newswire.co.kr/rss/theme/108'; Topic='hr'; Section='기업문화' }
    @{ Id='newswire-hiring'; Source='뉴스와이어'; Url='https://api.newswire.co.kr/rss/theme/115'; Topic='hr'; Section='채용' }
    @{ Id='etnews-ai'; Source='전자신문'; Url='https://rss.etnews.com/04046.xml'; Topic='it'; Section='AI' }
    @{ Id='etnews-software'; Source='전자신문'; Url='https://rss.etnews.com/04043.xml'; Topic='it'; Section='소프트웨어' }
    @{ Id='foodbank'; Source='식품외식경제'; Url='https://www.foodbank.co.kr/rss/allArticle.xml'; Topic='hr'; Section='전체 기사'; KeywordFilter=$true }
    @{ Id='moel-legislation'; Source='고용노동부'; Url='https://www.moel.go.kr/rss/lawinfo.do'; Topic='hr'; Section='입법·행정예고'; KeywordFilter=$true }
)
$publisherFeeds = @(
    @{ Id='asiae'; Source='아시아경제'; Url='https://view.asiae.co.kr/rss/industry-IT.htm'; Topic='hr'; Section='산업·IT'; KeywordFilter=$true; CompanyHr=$true }
    @{ Id='sedaily'; Source='서울경제'; Url='https://www.sedaily.com/RSS/Economy'; Topic='hr'; Section='경제'; KeywordFilter=$true; CompanyHr=$true }
    @{ Id='hankyung'; Source='한국경제'; Url='https://www.hankyung.com/feed/all-news'; Topic='hr'; Section='전체 뉴스'; KeywordFilter=$true; CompanyHr=$true }
    @{ Id='mk'; Source='매일경제'; Url='https://www.mk.co.kr/rss/50100032/'; Topic='hr'; Section='기업·경영'; KeywordFilter=$true; CompanyHr=$true }
)
$publisherAllowed = @($PublisherFeedsEnabled -split '[,\s]+' | Where-Object { $_ })
$sourceCatalog = @($standardFeeds + $publisherFeeds)
$sourceSelection = if ($keywordSettings.ContainsKey('EnabledSources')) { $keywordSettings.EnabledSources } else { $sourceCatalog.Id }
foreach ($id in $sourceSelection) {
    if ($id -notin $sourceCatalog.Id) { throw "Unknown RSS source ID: $id" }
}
$feeds = @($sourceCatalog | Where-Object { $_.Id -in $sourceSelection -and (!$_.CompanyHr -or $_.Id -in $publisherAllowed) })
$enabledPublishers = @($feeds | Where-Object CompanyHr | ForEach-Object Id)

function Get-ArticleKey([string]$Link) {
    $uri = $null
    if (![uri]::TryCreate($Link, [UriKind]::Absolute, [ref]$uri) -or
        $uri.Scheme -notin @('http', 'https') -or $uri.UserInfo) { return }
    $builder = [UriBuilder]::new($uri)
    $builder.Fragment = ''
    $builder.Query = ($uri.Query.TrimStart('?').Split('&', [StringSplitOptions]::RemoveEmptyEntries) |
        Where-Object { $_ -notmatch '^(utm_[^=]*|fbclid|gclid)=' } | Sort-Object) -join '&'
    $builder.Uri.AbsoluteUri
}

function Get-FeedText($Node, [string]$Name) {
    $element = $Node.ChildNodes | Where-Object { $_.LocalName -eq $Name } | Select-Object -First 1
    if ($element) { $element.InnerText.Trim() }
}

function Read-Feed($Feed, [DateTimeOffset]$Now) {
    $response = Invoke-WebRequest -Uri $Feed.Url -TimeoutSec 12 -MaximumRedirection 4
    if ($response.RawContentStream.Length -gt 2MB) { throw 'RSS response is too large' }
    $settings = [System.Xml.XmlReaderSettings]::new()
    $settings.DtdProcessing = [System.Xml.DtdProcessing]::Prohibit
    $settings.MaxCharactersInDocument = 2MB
    $response.RawContentStream.Position = 0
    $reader = [System.Xml.XmlReader]::Create($response.RawContentStream, $settings)
    try {
        $xml = [System.Xml.XmlDocument]::new()
        $xml.Load($reader)
    } finally { $reader.Dispose() }
    if ($xml.DocumentElement.LocalName -notin @('rss','RDF','feed')) { throw 'Expected RSS or Atom' }

    $since = $Now.ToOffset([TimeSpan]::FromHours(9)).Date.AddDays(-6)
    foreach ($item in $xml.SelectNodes("//*[local-name()='item' or local-name()='entry']")) {
        $title = [string][Net.WebUtility]::HtmlDecode((Get-FeedText $item 'title'))
        $title = ($title -replace '<[^>]*>', '' -replace '\s+', ' ').Trim()
        $link = Get-FeedText $item 'link'
        if (!$link) {
            $atomLink = $item.SelectSingleNode("./*[local-name()='link' and (not(@rel) or @rel='alternate')]")
            if ($atomLink) { $link = $atomLink.GetAttribute('href') }
        }
        $key = Get-ArticleKey $link
        if (!$key -or !$title -or $title.Length -gt 300 -or $key.Length -gt 2000) { continue }

        $published = $Now
        $hasDate = $false
        foreach ($field in @('pubDate','published','updated','date')) {
            $rawDate = Get-FeedText $item $field
            $parsed = [DateTimeOffset]::MinValue
            if ($rawDate -and [DateTimeOffset]::TryParse($rawDate, [Globalization.CultureInfo]::InvariantCulture,
                    [Globalization.DateTimeStyles]::AssumeUniversal, [ref]$parsed)) {
                $published = $parsed
                $hasDate = $true
                break
            }
        }
        if ($Feed.KeywordFilter -and (!$hasDate -or $published.ToOffset([TimeSpan]::FromHours(9)).Date -lt $since -or $published -gt $Now)) { continue }
        $summary = Get-FeedText $item 'description'
        if (!$summary) { $summary = Get-FeedText $item 'summary' }
        $summary = ([string][Net.WebUtility]::HtmlDecode($summary) -replace '<[^>]*>', ' ' -replace '\s+', ' ').Trim()
        if ($summary.Length -gt 1600) { $summary = $summary.Substring(0,1600) }
        if ($Feed.KeywordFilter -and !(Test-HrKeyword $title $summary $keywordSettings)) { continue }
        $isChoInsight = $false
        if ($Feed.Id -eq 'hankyung') {
            foreach ($category in $item.SelectNodes("./*[local-name()='category']")) {
                if ("$($category.InnerText) $($category.GetAttribute('term'))" -match '(?i)CHO\s*(?:Insight|인사이트)') {
                    $isChoInsight = $true
                    break
                }
            }
        }
        if ($Feed.CompanyHr -and !$isChoInsight -and !(Test-CompanyHrArticle $title $summary $keywordSettings)) { continue }
        $classification = Get-ArticleClassification $title $summary $Feed.Source
        $article = [ordered]@{
            title=$title; url=$key; source=$Feed.Source; topic=$Feed.Topic; category=$classification.category
            reviewNeeded=$classification.reviewNeeded
            classificationReason=$classification.classificationReason; generalIt=$classification.generalIt
            date=$published.ToOffset([TimeSpan]::FromHours(9)).ToString('yyyy-MM-dd')
        }
        if ($Feed.CompanyHr) { $article.publisherFeed = $Feed.Id }
        if ($isChoInsight) { $article.source = '한경 CHO Insight' }
        [pscustomobject]$article
    }
}

function Get-TitleFingerprint([string]$Title) {
    $words = [regex]::Matches($Title.Normalize([Text.NormalizationForm]::FormKC).ToLowerInvariant(), '[가-힣a-z0-9]+') |
        ForEach-Object Value
    $compact = $words -join ''
    $grams = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    for ($i=0; $i -le $compact.Length-3; $i++) { [void]$grams.Add($compact.Substring($i,3)) }
    $numbers = [regex]::Matches($compact, '\d+') | ForEach-Object Value | Sort-Object -Unique
    [pscustomobject]@{ Text=$compact; Grams=$grams; Numbers=$numbers -join ',' }
}

function Test-SameIssue($First, $Second) {
    if ($First.Text -eq $Second.Text) { return $true }
    if ($First.Numbers -ne $Second.Numbers -or !$First.Grams.Count -or !$Second.Grams.Count) { return $false }
    $shared = 0
    foreach ($gram in $First.Grams) { if ($Second.Grams.Contains($gram)) { $shared++ } }
    $shared -ge 8 -and (2 * $shared / ($First.Grams.Count + $Second.Grams.Count)) -ge 0.55
}

function Group-WeeklyArticles($Articles) {
    $weeks = @{}
    foreach ($article in $Articles | Sort-Object @{Expression='date';Descending=$true}, url) {
        $date = [datetime]::ParseExact($article.date, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture)
        $week = $date.AddDays(-[int]$date.DayOfWeek).ToString('yyyy-MM-dd')
        if (!$weeks.ContainsKey($week)) { $weeks[$week] = [Collections.Generic.List[object]]::new() }
        $fingerprint = Get-TitleFingerprint $article.title
        $group = $null
        foreach ($issue in $weeks[$week]) {
            if (Test-SameIssue $issue.fingerprint $fingerprint) { $group = $issue; break }
        }
        if (!$group) {
            $group = [pscustomobject]@{
                fingerprint=$fingerprint; articles=[Collections.Generic.List[object]]::new()
            }
            $weeks[$week].Add($group)
        }
        $group.articles.Add($article)
    }
    foreach ($week in ($weeks.Keys | Sort-Object -Descending)) {
        [pscustomobject]@{ start=$week; issues=@($weeks[$week] | ForEach-Object {
            [pscustomobject]@{ articles=$_.articles.ToArray() }
        })}
    }
}

$now = [DateTimeOffset]::UtcNow
$today = $now.ToOffset([TimeSpan]::FromHours(9))
$oldest = $today.AddDays(-$keywordSettings.RetentionDays).ToString('yyyy-MM-dd')
$latest = $today.ToString('yyyy-MM-dd')
$articles = [Collections.Generic.Dictionary[string,object]]::new([StringComparer]::Ordinal)
if (Test-Path -LiteralPath $OutputPath) {
    $previous = Get-Content -LiteralPath $OutputPath -Raw -Encoding utf8 | ConvertFrom-Json
    foreach ($week in $previous.weeks) {
        foreach ($issue in $week.issues) {
            foreach ($article in $issue.articles) {
                # Discard candidates restored from a cache created before the feed was removed.
                if ($article.source -eq '물류신문') { continue }
                if ($article.publisherFeed -and $article.publisherFeed -notin $enabledPublishers) { continue }
                if ($article.date -lt $oldest -or $article.date -gt $latest) { continue }
                if (!$article.PSObject.Properties['classificationReason']) {
                    $classification = Get-ArticleClassification $article.title
                    $article.category = $classification.category
                    Add-Member -InputObject $article -NotePropertyMembers @{
                        reviewNeeded=$classification.reviewNeeded
                        classificationReason=$classification.classificationReason
                        generalIt=$classification.generalIt
                    } -Force
                }
                $articles[$article.url] = $article
            }
        }
    }
}

$failures = [Collections.Generic.HashSet[string]]::new()
$successes = 0
foreach ($feed in $feeds) {
    try {
        $incoming = @(Read-Feed $feed $now)
        foreach ($article in $incoming) {
            if ($article.date -lt $oldest -or $article.date -gt $latest) { continue }
            if ($articles.ContainsKey($article.url) -and $articles[$article.url].date -lt $article.date) {
                $article.date = $articles[$article.url].date
            }
            $articles[$article.url] = $article
        }
        $successes++
        Write-Output "$($feed.Source) $($feed.Url) : $($incoming.Count) items"
    } catch {
        [void]$failures.Add($feed.Id)
        Write-Warning "$($feed.Source) $($feed.Url) : $($_.Exception.Message)"
    }
}
if ($feeds.Count -and !$successes -and !$articles.Count) { throw 'No RSS feeds responded and no previous candidate list is available.' }

# Articles the rules left as '기타 · 검토 필요' get a hybrid suggestion (past-edition similarity + small
# trained model). The model re-validates itself on past editions each run and only auto-classifies when
# that check shows no new mistakes; otherwise the article stays under review with the suggestion shown.
# Titles only, matching how the model is validated. Any failure keeps the rule-based result.
$targets = @($articles.Values | Where-Object { $_.reviewNeeded -and !$_.generalIt -and $_.category -eq '기타' })
if ($targets.Count) {
    try {
        . (Join-Path $PSScriptRoot 'archive.ps1')
        $archive = @(Get-ArchiveArticles)
        foreach ($row in $archive) {
            $rule = Get-ArticleClassification $row.title
            Add-Member -InputObject $row -NotePropertyMembers @{
                ruleCategory=$rule.category; reviewNeeded=$rule.reviewNeeded
            } -Force
        }
        [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
        $OutputEncoding = [Text.UTF8Encoding]::new($false)
        $payload = @{
            archive=$archive
            candidates=@($targets | ForEach-Object { @{ url=$_.url; title=$_.title } })
        } | ConvertTo-Json -Depth 6 -Compress
        $raw = $payload | node (Join-Path $PSScriptRoot 'classify-history.cjs') auto
        if ($LASTEXITCODE -ne 0) { throw "classifier exited with $LASTEXITCODE" }
        $model = ($raw -join '') | ConvertFrom-Json
        $automatic = 0
        foreach ($result in $model.results) {
            $article = $articles[$result.url]
            if (!$article) { continue }
            $article.category = $result.category
            $article.reviewNeeded = $result.reviewNeeded
            $article.classificationReason = $result.classificationReason
            if (!$result.reviewNeeded) { $automatic++ }
        }
        Write-Output "Hybrid model: active=$($model.active), suggested=$(@($model.results).Count), auto-classified=$automatic, past articles=$($archive.Count)"
    } catch {
        Write-Warning "Hybrid model skipped: $($_.Exception.Message)"
    }
}

[pscustomobject]@{
    version=1; collectedAt=$now.ToString('o'); retentionDays=$keywordSettings.RetentionDays
    incompleteSources=@($feeds | Where-Object { $failures.Contains($_.Id) } | ForEach-Object Source | Sort-Object -Unique)
    sources=@($feeds | ForEach-Object { @{name=$_.Source; section=$_.Section; url=$_.Url} })
    sourceCatalog=@($sourceCatalog | ForEach-Object {
        @{ id=$_.Id; name=$_.Source; section=$_.Section; url=$_.Url
           selected=($_.Id -in $sourceSelection); active=($_.Id -in $feeds.Id); failed=$failures.Contains($_.Id)
           requiresPublisherApproval=([bool]$_.CompanyHr -and $_.Id -notin $publisherAllowed) }
    })
    weeks=@(Group-WeeklyArticles $articles.Values)
} | ConvertTo-Json -Depth 10 -Compress | Set-Content -LiteralPath $OutputPath -Encoding utf8
Write-Output "Candidate feed contains $($articles.Count) articles."
