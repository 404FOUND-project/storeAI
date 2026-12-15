# storeAI

**AI 기반 카페 경영 비서**

storeAI는 카페 운영에 필요한 매출, 메뉴, 리뷰 및 외부 데이터를 분석하여 소상공인의 효율적인 경영 의사결정을 지원하는 AI 기반 카페 경영 지원 시스템입니다.

과거 매출 데이터를 기반으로 미래 매출을 예측하고, 다양한 분석 결과와 경영 리포트를 통해 매장 운영에 필요한 정보를 제공합니다.

## 주요 기능

### 1. 매출 분석
- 일별·주별·월별 매출 현황 조회
- 매출 추이 및 주문 현황 분석
- 기간별 매출 비교

### 2. 매출 예측
- Prophet 기반 미래 매출 예측
- 향후 7일간 예상 매출 제공
- 과거 매출 데이터를 활용한 예측 결과 분석

### 3. 메뉴 분석
- 메뉴별 판매 현황 분석
- 메뉴 판매 성과 및 비중 확인

### 4. 리뷰 분석
- 고객 리뷰 데이터 분석
- 리뷰의 주요 의견 및 평가 확인

### 5. 날씨 기반 분석
- 날씨 및 외부 요인을 활용한 매출 분석
- 날씨 변화에 따른 매장 운영 참고 정보 제공

### 6. 경영 리포트
- 주간 경영 리포트
- 월간 경영 리포트
- 연간 경영 결산

## 기술 스택

| 구분 | 기술 |
|---|---|
| Frontend | Flutter |
| Backend | Python, Django, Django REST Framework |
| Database | MySQL |
| AI / Data Analysis | Prophet, Pandas |
| External Data | 날씨 데이터, 공휴일 및 학사 일정 |

## 시스템 구성

Flutter 애플리케이션에서 매장 데이터를 요청하면 Django 백엔드가 데이터베이스 조회 및 분석을 수행하고, 분석 결과를 앱에 전달하여 시각화합니다.

## 프로젝트 구조

```text
storeAI/
├── backend/
│   ├── analysis/
│   ├── sales/
│   ├── weatherdata/
│   └── manage.py
├── frontend/
│   └── lib/
├── data/
├── docs/
└── README.md
```

## 실행 방법

### 개발 환경
- Python 3.13
- Flutter SDK
- MySQL
- Git

### Backend 실행

프로젝트 루트에서 가상환경을 활성화합니다.

```powershell
cd C:\dev\storeAI
.\.venv\Scripts\Activate.ps1
```

백엔드 실행에 필요한 환경 변수를 `.env`에 설정한 후 실행합니다.

```powershell
$env:PYTHONPATH = "$(Resolve-Path .\backend\analysis);$(Resolve-Path .\backend)"
python manage.py runserver 0.0.0.0:8010
```

### Frontend 실행

새 터미널에서 Flutter 애플리케이션을 실행합니다.

```powershell
cd C:\dev\storeAI\frontend
flutter pub get
flutter run -d chrome
```

## 환경 변수 설정

백엔드 실행에 필요한 데이터베이스 접속 정보 및 보안 설정은 별도의 `.env` 파일에 작성합니다.

실제 접속 정보, 비밀번호, API 키 등 민감한 정보는 GitHub 저장소에 포함하지 않습니다.

## 프로젝트 목적

소상공인이 매장 운영 데이터를 직접 분석하는 데 드는 시간과 부담을 줄이고, 데이터 기반의 합리적인 경영 의사결정을 할 수 있도록 지원하는 것을 목표로 합니다.
