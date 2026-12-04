# Took Mac 이미지 기록

## 최신 실제 앱 화면

2026-12-04에 **0.10.1 / 빌드 22**를 새로 빌드해 촬영했습니다. 앱 소스 기준 커밋은 `6a1043c`입니다. 계획·월간 달력·접이식 설정·커스텀 색상과 가장자리 점 효과가 포함된 현재 구현을 그대로 사용했습니다.

| 파일 | 내용 | 제작 방식 |
| --- | --- | --- |
| `assets/plans-screen.png` | 계획 목록과 내일 예고 | 실제 앱 스크린샷 |
| `assets/upcoming-screen.png` | 2026년 12월 달력과 선택 날짜의 두 일정 | 실제 앱 스크린샷 |
| `assets/settings-screen.png` | 항목별 접기·펼치기와 연결 상태 | 실제 앱 스크린샷 |
| `assets/appearance-screen.png` | 사용자 지정 색상·RGB 코드·배경 효과 | 실제 앱 스크린샷 |
| `assets/took-logo.png` | 기존에 선택한 코랄색 로고 | 기존 원본 유지 |

### 촬영 데이터와 개인정보

- 설치된 사용자의 앱과 별도로 실행한 촬영용 앱에서 소개용 계획 데이터를 사용했습니다. 실제 계획 파일은 수정하거나 복사하지 않았습니다.
- 캘린더 항목은 소개용 예시 데이터입니다. 촬영용 앱에는 실제 캘린더 계정 접근을 허용하지 않았으며, 설정 사진에도 이 상태가 그대로 표시됩니다.
- 계정 이름·이메일·개인 일정은 포함하지 않았습니다. AI 연결 표시는 계정 식별 정보 없이 CLI 로그인 상태만 보여줍니다.
- 화면은 UI를 다시 그린 목업이나 생성 이미지가 아닙니다. 화면의 글자·색상·배치를 합성하거나 수정하지 않고 PNG 형식으로 저장했습니다. 정적인 사진에서는 점의 애니메이션이 보이지 않습니다.
- 이전 AI 컨셉 대표 이미지 `hero.jpg`는 현재 화면과 달라 이번 README에서 제외하고 파일도 제거했습니다.

## 로고

선택된 로고는 코랄색 글래스 타일에 흰 체크와 작은 파동을 결합한 첫 번째 디자인입니다. README와 앱 아이콘에 같은 로고를 사용합니다. 원본 Took 앱의 로고·이미지는 사용하지 않았습니다.

## 로고 최종 프롬프트

Use case: logo-brand. Create a finished original logo for Took Mac, a small native macOS personal planning app. Asset type: square app icon and GitHub README brand mark. Existing product palette is coral #F7826E, soft white, translucent glass; understated Korean productivity app, warm but precise. Design one exceptionally clean memorable emblem: a white rounded check stroke that also reads as a subtle lowercase t, inside a softly rounded coral glass square, with one very fine translucent concentric ripple hinting at a double tap. The silhouette must read clearly at 32 pixels. Polished restrained macOS icon craft, subtle dimensional glass bevel, controlled soft highlights, mostly flat front view, centered with generous transparent margins. No words, no letters beyond the abstract shape, no tagline, no watermark, no device mockup, no multiple concepts, no background surface, no cast shadow outside the icon. Output a single high resolution 1024x1024 PNG with a truly transparent alpha background around the icon. Original design, do not reproduce any existing Took logo.
