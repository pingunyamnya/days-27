# MY LIFE 2027 · My Growth Journal

나의 일상, 성장, 재정, 여행, 사진과 커리어를 한곳에서 관리하는 반응형 개인 다이어리입니다.
HTML + CSS + JavaScript만으로 실행되며 별도 패키지 설치가 필요하지 않습니다.

## 1. 실행하기

1. ZIP 파일을 압축 해제합니다.
2. `index.html`을 Chrome 또는 Edge에서 엽니다.
3. 왼쪽 메뉴에서 다이어리, 할 일, 경력/학습, 수입/지출, 여행, 갤러리 등을 사용합니다.

정적 웹사이트이므로 GitHub Pages에 올려도 별도 빌드 과정이 필요 없습니다.

## 2. 폴더 구조

```text
days-27/
├── index.html
├── css/
│   └── style.css
├── js/
│   └── app.js
├── img/
│   ├── stickers/       # 고양이·별·소품 PNG 스티커
│   ├── backgrounds/    # 배경 SVG
│   └── moods/          # 기분 이미지
├── supabase/
│   └── migrations/     # 추후 Supabase 연동용 초기 DB SQL
├── README.md
└── .nojekyll
```

## 3. 현재 제공 기능

- 대시보드: 할 일 완료율, 다이어리 수, 수입 요약
- 다이어리: 월간 달력, 날짜별 기록, 기분, 감사한 일
- 투두: 추가, 완료 체크, 검색, 필터, 삭제
- 프로젝트: 프로젝트 생성, 설명, 진행률 기록/수정
- D-DAY: 기념일과 목표 날짜 등록 및 남은 날짜 확인
- 경력/학습: 경력, 학력, 자격증, 교육, 프로젝트 기록
- 수입/지출: 내역 추가, 분류, 합계와 잔액 계산
- 여행: 여행지, 날짜, 메모 저장
- 갤러리: 이미지 업로드 및 브라우저 내 저장
- 이력서: 프로필과 성장 기록으로 이력서 초안 생성, 인쇄/PDF 저장
- 설정: JSON 백업 다운로드 및 복원

## 4. 로그인 · 데이터 저장

- 사이트를 열면 **로그인 화면**이 먼저 나오고, 로그인해야만 다이어리가 보입니다. 앱에는 회원가입 버튼이 없습니다.
- 기록은 Supabase `days27_app_state` 테이블에 저장되며 RLS 정책으로 **본인 계정만** 읽고 쓸 수 있습니다. 이 브라우저의 localStorage에는 빠른 로딩용 사본만 둡니다.
- 로그아웃하면 이 기기에 남은 사본이 지워집니다(클라우드 기록은 그대로).
- GitHub Pages 자체는 공개 사이트라 화면 코드(HTML/JS)는 누구나 볼 수 있지만, 기록 데이터는 로그인 없이는 받을 수 없습니다.

## 5. GitHub Pages 배포

1. GitHub에서 새 저장소를 만듭니다.
2. 이 폴더 안의 파일과 폴더를 저장소 최상위(root)에 업로드합니다.
3. 저장소의 **Settings → Pages**로 이동합니다.
4. Build and deployment에서 **Deploy from a branch**를 선택하고 `main` / `/(root)`를 선택합니다.
5. 저장 후 표시되는 Pages 주소로 접속합니다.

이 버전은 순수 정적 HTML이므로 Actions 빌드나 Node 설치가 필요하지 않습니다.

## 6. Supabase 설정 (한 번만)

1. SQL Editor에서 `supabase/migrations/202612100001_days27_initial_core.sql`을 실행합니다.
2. Authentication → Users → **Add user**로 내 계정을 만듭니다(Auto Confirm 체크).
3. Authentication → Sign In / Providers에서 **Allow new users to sign up을 끕니다.** 이걸 꺼야 다른 사람이 계정을 만들 수 없습니다.
4. Authentication → URL Configuration의 Site URL을 `https://pingunyamnya.github.io/days-27/`로 설정합니다.

`js/supabase-config.js`에는 공개용 publishable 키만 넣으세요. `service_role`/secret 키는 절대 넣지 마세요.

## 7. 이미지 에셋 호출 예시

```html
<img src="img/stickers/cat-heart.png" alt="하트를 안은 고양이">
<img src="img/backgrounds/lavender-waves.svg" alt="보라색 배경 장식">
```

스티커 PNG는 투명 배경이며, SVG 배경은 크기를 늘려도 선명합니다.
