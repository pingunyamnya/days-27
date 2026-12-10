# MY LIFE 2027 · My Growth Journal

나의 일상, 성장, 재정, 여행, 사진과 커리어를 한곳에서 관리하는 반응형 개인 다이어리입니다.
HTML + CSS + JavaScript만으로 실행되며 별도 패키지 설치가 필요하지 않습니다.
Supabase에 로그인하면 여러 기기에서 같은 기록을 이어서 쓸 수 있습니다.

## 1. 실행하기

1. ZIP 파일을 압축 해제합니다.
2. **처음 한 번만** Supabase SQL Editor에서 `supabase/migrations/202612100001_days27_initial_core.sql`을 실행합니다. (아래 6번 참고)
3. `index.html`을 Chrome 또는 Edge에서 엽니다.
4. 왼쪽 메뉴에서 다이어리, 할 일, 경력/학습, 수입/지출, 여행, 갤러리 등을 사용합니다.
5. **설정 & 백업** 메뉴에서 회원가입 / 로그인하면 클라우드 동기화가 켜집니다.

정적 웹사이트이므로 GitHub Pages에 올려도 별도 빌드 과정이 필요 없습니다.

## 2. 폴더 구조

```text
my-life-2027-full/
├── index.html
├── css/
│   └── style.css
├── js/
│   ├── supabase-config.js   # Supabase URL · publishable 키 · days27_ 테이블 이름
│   └── app.js
├── img/
│   ├── stickers/            # 고양이·별·소품 PNG 스티커
│   ├── backgrounds/         # 배경 SVG
│   └── moods/               # 기분 이미지
├── supabase/
│   └── migrations/
│       └── 202612100001_days27_initial_core.sql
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
- 갤러리: 이미지 업로드 및 저장
- 이력서: 프로필과 성장 기록으로 이력서 초안 생성, 인쇄/PDF 저장
- 설정: Supabase 로그인·클라우드 동기화, JSON 백업 다운로드 및 복원

## 4. 데이터 저장 방식

| 상태 | 저장 위치 |
|---|---|
| 로그인 전 | 브라우저 localStorage (이 기기·이 브라우저에서만 보임) |
| 로그인 후 | localStorage + Supabase `days27_app_state` 테이블 (사용자 1명당 1행, JSON) |

- 기록을 저장하면 약 1.5초 뒤 자동으로 클라우드에 업로드됩니다.
- 앱을 다시 열거나 탭으로 돌아오면 클라우드의 최신 기록을 확인해 받아옵니다.
- 이 기기와 클라우드 기록이 둘 다 바뀌어 있으면 어느 쪽을 남길지 물어봅니다.
- 상단의 ☁ 표시로 동기화 상태(로컬 모드 / 동기화 중 / 동기화됨 / 오류)를 볼 수 있습니다.
- 로그아웃해도 이 기기의 기록은 지워지지 않습니다.

RLS 정책으로 **본인 계정의 행만** 읽고 쓸 수 있습니다. 그래도 신분증·금융정보 같은 민감한 정보는 저장하지 마세요.
갤러리 사진은 자동으로 축소된 뒤 같은 JSON에 함께 저장되므로, 사진이 많으면 동기화가 느려질 수 있습니다.
정기적으로 설정 메뉴에서 JSON 백업도 내려받아 주세요.

## 5. GitHub Pages 배포

1. GitHub에서 새 저장소를 만듭니다.
2. 이 폴더 안의 파일과 폴더를 저장소 최상위(root)에 업로드합니다.
3. 저장소의 **Settings → Pages**로 이동합니다.
4. Build and deployment에서 **Deploy from a branch**를 선택하고 `main` / `/(root)`를 선택합니다.
5. 저장 후 표시되는 Pages 주소로 접속합니다.
6. Supabase 대시보드 → **Authentication → URL Configuration**에서
   - Site URL 또는 Redirect URLs에 Pages 주소(예: `https://아이디.github.io/저장소이름/`)를 추가합니다.
   - 이렇게 해야 회원가입 확인 메일의 링크가 앱으로 돌아옵니다.

## 6. Supabase 설정 (접두어 days27_)

한 Supabase 프로젝트에서 여러 앱(데이터베이스)을 함께 쓰기 위해 모든 이름에 접두어를 붙였습니다.

| 종류 | 이름 |
|---|---|
| 테이블 | `days27_profiles`, `days27_user_settings`, `days27_app_state`, `days27_diary_entries`, `days27_todos`, `days27_projects`, `days27_project_tasks`, `days27_calendar_events`, `days27_dday_events`, `days27_custom_boards`, `days27_board_posts` |
| 함수 | `days27_handle_new_user()`, `days27_set_updated_at()` |
| 트리거 | `days27_on_auth_user_created` (auth.users), `days27_*_set_updated_at` |
| RLS 정책 | `days27_<테이블> owner access` |
| 스토리지 | 버킷 `days27-private`, 정책 `days27 ... own private files` |

**실행:** Supabase 대시보드 → SQL Editor → 마이그레이션 파일 전체 붙여넣기 → Run. 여러 번 실행해도 안전합니다.

**연결 정보:** `js/supabase-config.js`

```js
window.DAYS27_SUPABASE = {
  url: 'https://pqovnzysqnjexwdejmuy.supabase.co',
  publishableKey: 'sb_publishable_...',
  ...
};
```

- `sb_publishable_` 키는 브라우저 공개용 키라서 GitHub에 올려도 됩니다. 데이터 보호는 RLS가 담당합니다.
- `sb_secret_` / `service_role` 키는 **절대** 브라우저 코드나 GitHub 저장소에 넣지 마세요.
- 이메일 확인(Confirm email)이 켜져 있으면 회원가입 후 메일의 링크를 눌러야 로그인됩니다.
  혼자 쓰는 앱이라면 Authentication → Providers → Email에서 확인을 꺼도 됩니다.

**참고:** 현재 앱은 `days27_app_state`(전체 기록 JSON)와 `days27_profiles`(닉네임)만 사용합니다.
나머지 `days27_` 테이블은 나중에 항목별 테이블로 나눠 저장하도록 확장할 때 쓰는 스키마입니다.

## 7. 이미지 에셋 호출 예시

```html
<img src="img/stickers/cat-heart.png" alt="하트를 안은 고양이">
<img src="img/backgrounds/lavender-waves.svg" alt="보라색 배경 장식">
```

스티커 PNG는 투명 배경이며, SVG 배경은 크기를 늘려도 선명합니다.
