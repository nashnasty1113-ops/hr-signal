function ConvertTo-KeywordText([string]$Value) {
    $Value.Normalize([Text.NormalizationForm]::FormKC).ToLowerInvariant() -replace '[^\p{L}\p{N}]',''
}

function Read-KeywordSettings([string]$Path) {
    $settings = Get-Content -LiteralPath $Path -Raw -Encoding utf8 | ConvertFrom-Json
    if ($settings.version -ne 1) { throw 'Unsupported RSS keyword configuration version.' }
    $normalized = @{ RetentionDays = 55 }
    if ($settings.PSObject.Properties['retentionDays']) {
        $days = $settings.retentionDays
        if (($days -isnot [int] -and $days -isnot [long] -and $days -isnot [double]) -or
            $days -lt 1 -or $days -gt 365 -or [Math]::Floor($days) -ne $days) {
            throw 'RSS retentionDays must be a whole number from 1 to 365.'
        }
        $normalized.RetentionDays = [int]$days
    }
    $hasHeadlineMarker = $false
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    foreach ($name in @('direct','context','anchors')) {
        $entries = $settings.$name
        if ($entries -isnot [array] -or $entries.Count -gt 300) { throw "Invalid RSS keyword list: $name" }
        $local = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        foreach ($entry in $entries) {
            $compact = ConvertTo-KeywordText $entry
            if ($entry -isnot [string] -or $compact.Length -lt 2 -or $entry.Length -gt 60) { throw "Invalid RSS keyword in $name" }
            if ($name -eq 'direct' -and $entry -ceq '[인사]') {
                if ($hasHeadlineMarker) { throw 'Duplicate [인사] marker' }
                $hasHeadlineMarker = $true
                continue
            }
            $known = $seen
            if ($name -eq 'anchors') { $known = $local }
            if (!$known.Add($compact)) { throw "Duplicate RSS keyword in $name" }
            if ($name -ne 'anchors') { [void]$local.Add($compact) }
        }
        $normalized[$name] = @($local)
    }
    if ($seen.Count + [int]$hasHeadlineMarker -eq 0) { throw 'At least one RSS keyword is required.' }
    $normalized.HeadlineMarker = $hasHeadlineMarker
    if ($settings.PSObject.Properties['enabledSources']) {
        $ids = $settings.enabledSources
        if ($ids -isnot [array] -or $ids.Count -gt 40) { throw 'Invalid enabled RSS source list.' }
        foreach ($id in $ids) {
            if ($id -isnot [string] -or $id -cnotmatch '^[a-z][a-z0-9-]{0,63}$') { throw 'Invalid RSS source ID.' }
        }
        if (@($ids | Sort-Object -Unique).Count -ne $ids.Count) { throw 'Duplicate RSS source ID.' }
        $normalized.EnabledSources = $ids
    }
    $normalized
}

function Test-HrKeyword([string]$Title, [string]$Summary, [hashtable]$Keywords) {
    if ($Keywords.HeadlineMarker -and $Title -match '^\s*(?:\[\s*인사\s*\]|【\s*인사\s*】)') { return $true }
    $text = "$(ConvertTo-KeywordText $Title) $(ConvertTo-KeywordText $Summary)"
    foreach ($term in $Keywords.direct) {
        if ($text.Contains($term)) { return $true }
    }
    foreach ($term in $Keywords.context) {
        if (!$text.Contains($term)) { continue }
        $rest = $text.Replace($term, '')
        foreach ($anchor in $Keywords.anchors) {
            if ($rest.Contains($anchor)) { return $true }
        }
    }
    return $false
}


function Test-CompanyHrArticle([string]$Title, [string]$Summary, [hashtable]$Keywords) {
    # Section feeds often put unrelated background in the summary. Look for a workplace signal in the headline.
    $corporateEvent = '임원\s*인사|정기\s*인사|대표이사\s*(?:선임|교체|내정|임명|사임)|조직\s*개편|경영진\s*교체|(?:사장|부사장|전무|상무|임원|본부장)\s*(?:승진|임명|선임)'
    $laborEvent = '노조|노동조합|노사(?:\s*문제|\s*갈등|\s*교섭|\s*합의|\s*관계|\s*협의)|임단협|단체\s*(?:교섭|협약)|파업|희망\s*퇴직|명예\s*퇴직|권고\s*사직|부당\s*해고|정리\s*해고|불법\s*파견|임금\s*(?:인상|동결|체불|삭감|교섭)|성과급|육아휴직|복리후생|직원\s*(?:교육|훈련)|직무\s*전환|인력\s*(?:감축|재배치)|인재\s*영입|채용\s*(?:공고|전형|동결)|(?:신입|경력|직원)\s*채용|직장\s*내\s*괴롭힘|직장\s*내\s*성희롱|중대\s*재해|산업\s*재해|산재|직원\s*복지'
    $company = '기업|회사|법인|계열사|사업장|공장|본사|대표이사|상장사|경영진|임원|그룹'
    $worker = '임직원|근로자|노동자|직원|조합원|직장|사내|인사팀|현장직|노조|노동조합'
    $lead = "$Title $Summary"

    if ($Title -match $corporateEvent) { return $true }
    if ($Title -match '직무\s*교육' -and $lead -match $worker) { return $true }

    # A headline like "금호타이어 직원 사망" can be a workplace issue even when the detailed terms are in the summary.
    if ($Title -match "(?:$worker).{0,25}(?:사망|숨져|사고|징계|해고|퇴사|경고)|(?:사망|해고|징계|괴롭힘).{0,25}(?:$worker)") {
        return ($lead -match "$company|$worker")
    }

    if ($Title -match $laborEvent) {
        if ($Title -match "$worker|$company") { return $true }
        if ($lead -match "$worker|$company") { return $true }
        $compactTitle = ConvertTo-KeywordText $Title
        foreach ($anchor in $Keywords.anchors) {
            if ($anchor -notmatch '^(?:노무|노사|고용|인력|채용|해고|사내|임직원|직원|근로자|근로시간|노동자|인사제도|임원인사|인사개편|사업부통합|대표이사)$' -and $compactTitle.Contains($anchor)) {
                return $true
            }
        }
    }

    if ($Keywords.HeadlineMarker -and $Title -match '^\s*(?:\[\s*인사\s*\]|【\s*인사\s*】)' -and $lead -match $company) { return $true }
    return $false
}
