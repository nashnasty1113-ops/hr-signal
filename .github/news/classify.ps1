$sectorCategory = '식품/유통업계 인사(승진 및 조직개편/보상/제도)'
$sectorNames = '식품업계|식품기업|식품사|식품제조|유통업계|유통기업|유통사|마트|편의점|백화점|식음료|외식업계|매일유업|동원F&B|동원그룹|CJ제일제당|오뚜기|농심|롯데웰푸드|롯데쇼핑|신세계|이마트|홈플러스|GS리테일|BGF리테일|쿠팡|컬리'
$sectorHrEvents = '임원\s*인사|대표이사\s*(?:인사|교체|선임|임명)|정기\s*인사|승진|조직\s*개편|채용|보상|복지|인사제도|(?:사장|부사장|임원).{0,12}(?:선임|임명)'
$legalDecision = '(?:대법원|헌법재판소|법원).{0,25}(?:판결|선고|판단|인정)|판례|법적\s*의무|근로기준법.{0,25}(?:개정|시행)|노동관계법.{0,25}(?:개정|시행)'
$technologyTopic = '인공지능|(?<![A-Z0-9])(?:AI|SW|GPU|SaaS|IT|ICT)(?![A-Z0-9])|반도체|클라우드|로봇|소프트웨어|보안|데이터센터|스마트폰|디지털|양자컴퓨팅|서버|네트워크|전자기기'
$hrContext = '인사관리|노동정책|노사|근로기준법|노동조합법|산업안전보건법|근로자|노동자|정년|해고|임직원|직원\s*(?:교육|대상|평가|업무)|임금|채용|퇴직|조직개편|직무교육|인재\s*(?:양성|육성|배출)|업무\s*(?:자동화|활용|방식)'

$categoryRules = [ordered]@{
    '노사관계' = [ordered]@{
        '단체교섭·협약' = '단체교섭|단체협약|임금협약|임단협|노사합의|노사협의회|부당노동행위'
        '파업·쟁의' = '파업|쟁의행위|노동쟁의|직장폐쇄|집단교섭'
        '노조·노사관계' = '노동조합|노조|한국노총|민주노총|노사관계'
    }
    '노동법' = [ordered]@{
        '노동관계 법령' = '근로기준법|노동조합법|산업안전보건법|산재보험법|남녀고용평등법|근로자퇴직급여\s*보장법'
        '법원 판단·판례' = '대법원|헌법재판소|법원.{0,15}(판결|선고)|판례|법적\s*쟁점'
        '법적 의무·근로자 권리' = '부당해고|근로자성|직장\s*내\s*괴롭힘.{0,20}(판정|처벌|법)|법적\s*의무|법\s*개정|개정사항|업무상\s*재해|노동특례|정년\s*연장'
    }
    '채용/퇴직' = [ordered]@{
        '채용 공고·인재 영입' = '신입\s*채용|공개\s*채용|경력\s*채용|채용\s*공고|인재\s*영입|채용\s*절차|채용\s*설명회'
        '구직·채용 전형' = '면접|지원자|이력서|입사\s*지원|구직|채용시장|구인광고|채용\s*(계획|모집|비리|전형|기준)'
        '퇴직·이직' = '희망퇴직|권고사직|조기퇴직|구조조정|퇴직자|이직률|퇴사'
    }
    '조직/문화' = [ordered]@{
        '조직개편·임원 인사' = '조직\s*(문화|개편|재설계)|인사\s*개편|조직\s*통합|직급\s*개편|임원\s*인사|대표이사\s*인사|(?:사장|부사장|대표이사|최고운영책임자|최고경영자).{0,28}(?:임명|승진|선임)|(?:승진|임명|선임).{0,25}(?:사장|부사장|대표이사)|(?:appoints|promotes|names).{0,65}(?:chief operating officer|chief executive officer|managing director|vice president|president)|CEO\s*후보'
        '조직문화·직원 경험' = '리더십\s*문화|수평\s*문화|직원\s*경험|조직\s*몰입|직원\s*몰입|일하는\s*방식'
        '근무 방식·사내 소통' = '재택근무|하이브리드\s*근무|사내\s*소통|직장\s*내\s*괴롭힘'
    }
    '보상/복리후생' = [ordered]@{
        '임금·성과급 제도' = '성과급|보너스|주식보상|스톡옵션|보상체계|임금체계|임금격차|정기상여금'
        '직원 복지·휴가' = '복리후생|복지제도|직원복지|사내복지|건강검진|가족돌봄휴가'
        '급여·휴직·퇴직연금' = '연봉|급여\s*인상|육아휴직|육아기\s*근로시간\s*단축|최저임금|통상임금|퇴직연금'
    }
    '교육/개발' = [ordered]@{
        '직무교육·인재 양성' = '직무교육|사내교육|직업훈련|인재\s*양성|인력\s*양성|직원\s*교육|재직자\s*교육'
        '역량 개발·인재 배출' = '리스킬링|업스킬링|역량\s*개발|역량\s*강화|인재\s*육성|리더십\s*교육|인재.{0,14}배출|인력.{0,14}배출'
        '교육 과정·수료' = '교육\s*과정|교육\s*프로그램|수료생|멘토링|훈련\s*프로그램'
    }
    'AI/디지털HR' = [ordered]@{
        'HR 시스템·인사 데이터' = 'HR\s*테크|디지털\s*HR|피플\s*애널리틱스|인사\s*데이터\s*분석|전자\s*근태|인사관리시스템'
        'AI 채용·평가' = 'AI\s*(면접|채용|평가|인사|근태)|알고리즘\s*채용|AI\s*기반\s*(인사|채용|면접|평가)'
        '업무 자동화·사내 AI' = '업무\s*자동화|생성형\s*AI.{0,20}(업무|실무|사내|인사|직원)|(?:업무|기업|직원|사내).{0,20}(생성형\s*AI|AI\s*활용|AI\s*도입)'
    }
    '글로벌HR' = [ordered]@{
        '해외 노동시장·고용제도' = '(?:미국|영국|일본|독일|프랑스|유럽연합|유럽|캐나다|호주|OECD|ILO).{0,24}(?:노동법|노동정책|노동시장|고용|채용|노사|임금|복지|근로)|(?:노동법|고용|근로|채용|임금).{0,16}(?:미국|영국|일본|유럽연합|OECD|ILO)'
        '글로벌 인력 운영' = '글로벌\s*HR|해외\s*(채용|고용|인사|임금|노동시장)|다국적\s*인력|국제\s*노동기준'
        '해외법인·주재원 인사' = '국제노동기구|주재원\s*(제도|보상|채용)|해외법인\s*(인사|현지채용)'
    }
    '식품/유통업계 인사(승진 및 조직개편/보상/제도)' = [ordered]@{
        '식품·유통 기업 인사 사례' = "(?:$sectorNames).{0,36}(?:$sectorHrEvents)"
        '식품·유통 업계 인사제도' = "(?:$sectorHrEvents).{0,28}(?:$sectorNames)"
    }
    '고용노동부 정책 및 인사동향' = [ordered]@{
        '고용노동부 정책·사업' = '(?:고용노동부|노동부|정부|고용부).{0,28}(?:고용대책|고용\s*지원|노동\s*정책|근로감독|지원사업|업무계획|정책\s*발표|입법예고)'
        '고용 지원·정부 인사' = '고용보험\s*지원사업|고용정책\s*기본계획|일자리\s*대책|고용노동부\s*장관\s*(인사|임명|취임)'
        '근로감독·산업안전 동향' = '근로감독\s*(계획|실시|결과)|고용\s*장려금|노동정책\s*(로드맵|발표|추진)|산업재해\s*현황|중대재해\s*사이렌|건설현장\s*안전보건|근로자.{0,25}예방수칙'
    }
}

function Get-FocusedClassification([string]$Title, [string]$Summary, [string]$Source) {
    $lead = $Summary.Substring(0, [Math]::Min(360, $Summary.Length))
    $employmentTerms = '휴게시간|연장근로|난임치료휴가|육아기.{0,12}단축|직장\s*내\s*성희롱'
    $law = '(?:개정\s*(?:근로기준법|노동관계법)|(?:근로기준법|노동관계법).{0,25}(?:개정|시행)|시행.{0,90}개정사항|법정\s*연장근로.{0,12}(?:한도|초과))'
    if ("$Title $lead" -match $employmentTerms -and ($Title -match $law -or $lead -match $law)) {
        return @{ category='노동법'; reason='휴게·휴가·연장근로의 법령 시행 또는 법정 한도' }
    }

    $agencyLead = '^(?:.{0,32})?(?:고용노동부|고용부)(?:\s*장관)?[이가은는]?\s*.{0,35}(?:불시\s*점검|현장\s*점검|예방수칙.{0,12}(?:게시|배포|안내))'
    if (($Title -match '불시\s*점검|현장\s*점검|예방수칙') -and
        ($lead -match $agencyLead -or ($Source -eq '고용노동부' -and
            $Title -match '(?:한랭질환|미세먼지|산재|산업재해).{0,25}예방수칙.{0,15}(?:게시|안내|배포)'))) {
        return @{ category='고용노동부 정책 및 인사동향'; reason='고용노동부의 산업안전 예방 안내 또는 현장점검' }
    }

    $aiSelection = 'AI\s*(?:기반\s*)?(?:면접|채용\s*평가|지원자\s*평가|서류\s*심사)|(?:면접|채용\s*평가|지원자\s*평가).{0,15}(?:에\s*AI|AI\s*도입)'
    $hiring = '채용\s*전환형\s*인턴\s*모집|채용\s*소식\s*발표|(?:신입|경력|보안|기술)\s*(?:인력|인재)?\s*채용|(?:인력|인재)\s*채용'
    $hiringEvidence = '채용\s*(?:공고|을|과|에|전형)|신입\s*(?:채용|직원)|인력\s*채용'
    $focusedMatches = @(
        if (($Title -match $hiring -or ($Title -match '인재\s*확보.{0,8}나선다' -and $lead -match $hiringEvidence)) -and
            "$Title $lead" -notmatch $aiSelection) {
            @{ category='채용/퇴직'; reason='인력 모집·채용 공고가 기사 주제' }
        }
        if ($Title -match '(?:노조|노동조합)\s*(?:출범|설립|창립)' -and $lead -match '노조|노동조합') {
            @{ category='노사관계'; reason='노동조합 출범·설립이 기사 주제' }
        }
        if ($Title -match '(?:매니징\s*디렉터|본부장|사업부장).{0,12}(?:승진\s*임명|승진|임명)' -and
            $Title -notmatch '(?:후보|내정|전망|예정)') {
            @{ category='조직/문화'; reason='직책과 승진·임명이 제목에서 확인됨' }
        }
        if ($Title -match '가족친화.{0,12}인증' -and
            $lead -match '(?:임직원|직원).{0,55}(?:주\s*\d{1,2}\s*시간\s*근무제|공통연차|공통\s*휴가).{0,16}(?:도입|운영|시행)') {
            @{ category='보상/복리후생'; reason='인증과 함께 직원에게 적용한 근무·복지 제도가 확인됨' }
        }
    )
    if ($focusedMatches.Count -eq 1) { return $focusedMatches[0] }
}

function Get-ArticleClassification([string]$Title, [string]$Summary='', [string]$Source='') {
    $titleText = $Title.Normalize([Text.NormalizationForm]::FormKC)
    $summaryText = $Summary.Normalize([Text.NormalizationForm]::FormKC)
    $sectorMentioned = $titleText -match $sectorNames -or $summaryText -match $sectorNames
    if ($sectorMentioned -and $titleText -match $legalDecision -and "$titleText $summaryText" -match $hrContext) {
        return [pscustomobject]@{
            category='노동법'; reviewNeeded=$false
            classificationReason='제목 · 법원 판단·법령 시행'; generalIt=$false
        }
    }
    $sectorInLead = $summaryText.Substring(0, [Math]::Min(200, $summaryText.Length)) -match "(?:$sectorNames).{0,36}(?:$sectorHrEvents)"
    if ($titleText -match $sectorHrEvents -and ($titleText -match $sectorNames -or $sectorInLead)) {
        $evidence = if ($titleText -match $sectorNames) { '제목' } else { '제목·요약' }
        return [pscustomobject]@{
            category=$sectorCategory; reviewNeeded=$false
            classificationReason="$evidence · 식품·유통 기업 인사 사례"; generalIt=$false
        }
    }

    $results = foreach ($entry in $categoryRules.GetEnumerator()) {
        $score = 0
        $titleReason = ''
        $summaryReason = ''
        foreach ($rule in $entry.Value.GetEnumerator()) {
            if ($entry.Key -eq '노동법' -and "$titleText $summaryText" -notmatch $hrContext) { continue }
            if ($titleText -match $rule.Value) {
                $score += 5
                if (!$titleReason) { $titleReason = $rule.Key }
            } elseif ($summaryText -match $rule.Value) {
                $score += 2
                if (!$summaryReason) { $summaryReason = $rule.Key }
            }
        }
        if ($titleReason -and $entry.Key -eq '글로벌HR') { $score += 5 }
        $reason = if ($titleReason) { "제목 · $titleReason" } elseif ($summaryReason) { "요약 · $summaryReason" } else { '' }
        [pscustomobject]@{ category=$entry.Key; score=$score; reason=$reason }
    }
    $ranked = @($results | Sort-Object score -Descending)
    $best = $ranked[0]
    if ($best.score -lt 4 -or $best.score - $ranked[1].score -lt 2) {
        $generalIt = $best.score -lt 4 -and $titleText -match $technologyTopic -and
            "$titleText $summaryText" -notmatch $hrContext
        if (!$generalIt) {
            $focused = Get-FocusedClassification $titleText $summaryText $Source
            if ($focused) {
                return [pscustomobject]@{
                    category=$focused.category; reviewNeeded=$false
                    classificationReason=$focused.reason; generalIt=$false
                }
            }
        }
        $reason = if ($generalIt) { '일반 기술·제품 동향' }
            elseif ($best.score -ge 4) { '여러 카테고리의 근거가 비슷함' }
            else { '제목·요약의 분류 근거 부족' }
        return [pscustomobject]@{
            category='기타'; reviewNeeded=(!$generalIt)
            classificationReason=$reason; generalIt=$generalIt
        }
    }
    [pscustomobject]@{
        category=$best.category; reviewNeeded=$false
        classificationReason=$best.reason; generalIt=$false
    }
}
