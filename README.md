[README.md](https://github.com/user-attachments/files/28243663/README.md)
# HR시그널 (HR Signal)

> 매일유업 피플팀 주간 HR 이슈 뉴스레터 시스템

Firebase Realtime Database 기반의 콘텐츠 관리 시스템(CMS)으로,  
별도 서버 없이 정적 HTML 파일만으로 운영되는 사내 HR 뉴스레터 플랫폼입니다.

---

## 📌 개요

| 항목 | 내용 |
|------|------|
| 운영 주체 | 매일유업 피플팀 |
| 서비스 형태 | 정적 웹사이트 (Firebase Hosting) |
| 데이터베이스 | Firebase Realtime Database |
| 주요 기능 | 주간 HR 뉴스레터 발행 / 기사 관리 / 아카이브 검색 / 조회수 분석 |

---

## 🗂 파일 구조

```
/
├── index.html        # 독자용 뉴스레터 페이지
├── admin.html        # 관리자용 CMS 페이지
└── firebase.json     # Firebase Hosting 배포 설정
```

### index.html — 독자 페이지
- 이번 주 호: Top5, Editor's Pick, 카테고리별 기사 목록
- 지난 호 아카이브: 전체 기사 검색 (제목 / 카테고리 / 키워드)
- 기사 상세 모달: 요약 · 핵심포인트 · 원문링크
- 반응형 디자인 (모바일 지원)

### admin.html — 관리자 페이지
- 에디션 생성 · 삭제 (사이드바)
- 기사 CRUD (카테고리 · 태그 · 핵심포인트 · URL 관리)
- Top5 & Editor's Pick 슬롯 드래그&드롭 지정
- 실시간 저장 & 발행 (Firebase 직접 저장 → 독자 페이지 즉시 반영)
- JSON 뷰어 / 편집기 (데이터 직접 확인 및 수정)
- 조회수 분석 대시보드

---

## 🛠 기술 스택

| 구분 | 기술 |
|------|------|
| Frontend | HTML / CSS / JavaScript (Vanilla, 외부 프레임워크 없음) |
| Database | Firebase Realtime Database |
| Hosting | Firebase Hosting |
| 폰트 | Google Fonts (Noto Serif KR, Noto Sans KR, Playfair Display) |

---

## 🗄 Firebase DB 구조

```
editions/
  {editionKey}/               ← 에디션 키 (YYYY-MM-DD_난수)
    title: string             ← 에디션 제목 (예: "HR시그널 #12")
    date: string              ← 발행일 (YYYY-MM-DD)
    period_start: string      ← 기간 시작일
    period_end: string        ← 기간 종료일
    period: string            ← 표시용 기간 문자열 (자동 생성)
    intro: string             ← Editor's Note 소개글
    top5: array               ← 편집자 선정 Top5 기사 (최대 5개)
      [].title: string
      []._id: string          ← 기사 고유 ID
      [].category: string
      [].date: string
      [].source: string
      [].summary: string
      [].points: array        ← 핵심 포인트 목록
      [].tags: array
      [].url: string
      [].badge: object|null   ← { label: "HOT", type: "hot" }
    editors_pick: object|null ← Editor's Pick 기사 1건
    sections: array           ← 카테고리별 섹션
      [].title: string        ← 카테고리명
      [].articles: array      ← 기사 목록

views/
  {editionKey}/
    total: number             ← 에디션 총 페이지뷰
    articles: object          ← 기사별 클릭수 { _id: count }
    lastUpdated: number       ← timestamp
```

---

## 🚀 배포 방법

### 콘텐츠 업데이트 (코드 배포 없이)

```
1. 브라우저에서 [배포 도메인]/admin.html 접속
2. 관리자 비밀번호 입력
3. [+ 새 에디션 추가] → 기사 입력 → [💾 저장 & 발행]
   → index.html에 즉시 반영 (별도 배포 불필요)
```

### 코드 수정 후 재배포

```bash
# Firebase CLI 설치 (최초 1회)
npm install -g firebase-tools
firebase login

# 배포
firebase deploy --only hosting
```

---

## 📋 주간 운영 프로세스

| 단계 | 작업 | 소요 시간 |
|------|------|-----------|
| STEP 1 | 주간 HR 기사 수집 | 2~3시간 |
| STEP 2 | admin.html 접속 | 1분 |
| STEP 3 | 새 에디션 생성 (제목·날짜·소개글 입력) | 5분 |
| STEP 4 | 기사 입력 (카테고리·요약·포인트·URL) | 30~60분 |
| STEP 5 | Top5 슬롯 지정 및 뱃지 설정 | 5분 |
| STEP 6 | Editor's Pick 지정 | 2분 |
| STEP 7 | 저장 & 발행 | 1분 |
| STEP 8 | index.html에서 최종 검토 | 10분 |

---

## 📂 카테고리 목록

`노사관계` `노동법/정책` `채용/퇴직` `조직/문화` `보상/복리후생` `교육/개발` `AI/디지털HR` `글로벌HR` `기타`

---

## ⚠️ 보안 주의사항

- 관리자 비밀번호가 `index.html` 소스에 평문 저장되어 있음 → **운영 환경에서는 변경 필요**
- Firebase API Key가 소스코드에 노출되어 있음 → **Firebase Console에서 도메인 제한 설정 권장**
- Firebase 무료 플랜(Spark) 한도: 10GB/월 전송량 초과 시 유료 전환 필요

---

## 📝 업데이트 이력

| 날짜 | 내용 | 담당 |
|------|------|------|
| 2026-05 | 초기 버전 개발 완료 | 김창중 |
| | Firebase Realtime DB 기반 CMS 구현 | |
| | Top5 드래그&드롭, Editor's Pick, JSON 편집기 | |
| | 아카이브 탭, 조회수 분석 대시보드 | |

---

© 2026 매일유업 피플팀


## 경제신문 RSS 설정

GitHub 저장소의 Actions 변수 HR_SIGNAL_PUBLISHER_RSS에는 운영 중인 후보함에 제목과 원문 링크를 공유할 수 있는 피드의 ID를 쉼표로 구분해 입력합니다. ID는 asiae(아시아경제 산업·IT), sedaily(서울경제 경제), hankyung(한국경제 전체뉴스), mk(매일경제 기업·경영)입니다. 변수가 비어 있으면 위 피드는 모두 비활성 상태입니다.

관리 화면의 기사 후보함의 「RSS 수집 설정」에서 출처와 후보 보관 기간을, 「수집 키워드」에서 종류별 키워드를 편집할 수 있습니다. 설정 JSON을 GitHub의 main에 반영하면 다음 수집부터 적용됩니다. 기존 자동 수집 후보는 한국시간 발행일 기준으로 기본 55일이 지나면 정리되며, 보관 기간을 1~365일 사이에서 변경할 수 있습니다. 승인 설정이 필요한 경제신문은 Actions 변수에도 해당 ID가 있어야 수집됩니다.

관리자 화면에서 관리하는 시드 키워드가 제목·요약에 맞고, 제목에 기업 인사·노무 근거가 있는 기사를 수집합니다. 요약은 필터와 분류에만 사용합니다. 한경 전체뉴스 RSS가 기사 카테고리로 CHO Insight를 명시하면 같은 키워드 기준을 적용하고 출처를 따로 표시합니다. 전체뉴스 RSS의 기사 수와 수록 범위에 따라 CHO Insight의 일부 기사만 포함될 수 있습니다.
