<div align="center">
  <img src="docs/assets/took-logo.png" width="96" alt="Took Mac 로고" />
  <h1>Took Mac</h1>
  <p><strong>계획은 가볍게, 일정은 한눈에.</strong></p>
  <p>계획을 적고, 달력으로 살펴보고, 바탕화면 위젯에서 체크하는 macOS 앱.</p>
  <p>
    <img src="https://img.shields.io/badge/macOS-14%2B-242424?style=flat-square&logo=apple&logoColor=white" alt="macOS 14 이상" />
    <img src="https://img.shields.io/badge/Swift-6-F7826E?style=flat-square&logo=swift&logoColor=white" alt="Swift 6" />
    <img src="https://img.shields.io/badge/WidgetKit-Native-727272?style=flat-square" alt="네이티브 WidgetKit 위젯" />
  </p>
  <p><a href="#installation">설치</a> · <a href="#quick-start">빠른 시작</a> · <a href="#features">주요 기능</a> · <a href="#faq">자주 묻는 질문</a></p>
</div>

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/assets/plans-screen.png" width="360" alt="Took Mac 0.10.1의 계획 목록과 내일 일정 예고" /></td>
    <td width="50%" align="center"><img src="docs/assets/upcoming-screen.png" width="360" alt="Took Mac 0.10.1의 월간 달력과 선택 날짜의 일정 두 개" /></td>
  </tr>
  <tr>
    <td align="center"><strong>계획</strong><br/>지금 확인할 계획과 내일 예고</td>
    <td align="center"><strong>예정</strong><br/>월간 달력과 선택한 날짜의 일정</td>
  </tr>
</table>

<p align="center"><sub>0.10.1 · 2026-12-04 실제 앱 촬영 · 계획은 소개용 예시이며 개인 일정은 포함하지 않았습니다.</sub></p>

<a id="features"></a>
## 필요한 것만, 한곳에

| 기능 | 이렇게 사용해요 |
| --- | --- |
| **계획과 기록** | 직접 적은 계획은 정한 날짜부터 완료할 때까지 남아요. 날짜가 지나도 자동으로 숨기지 않아요. 드래그로 순서를 바꾸고, 완료·삭제한 계획은 기록에서 확인하거나 복원해요. |
| **월간 달력** | 날짜를 누르면 그날 일정이 보여요. 연속 일정은 기간 안의 모든 날짜에 같은 일정으로 표시해요. 화살표·좌우 스크롤·드래그로 월을 넘기고, 기본 창에서는 짧은 일정 카드 두 개를 바로 볼 수 있어요. |
| **바탕화면 위젯** | 작은·중간·큰 크기로 배치하고 바로 완료해요. 앱과 같은 로컬 데이터를 사용해요. |
| **캘린더와 알림** | Google·iCloud 및 AI 일정은 오늘·내일 안내로 계획 하단에 보여주고, 이틀 전 알림을 예약해요. |
| **AI 일정 입력** | 입력칸의 AI를 켜면 문장을 날짜·시간으로 정리해요. 결과를 확인한 뒤 선택한 캘린더에 추가해요. |
| **내 취향대로** | 밝게·어둡게·시스템 모양, 커스텀 포인트 색상, 가장자리를 따라 흐르는 작은 점을 설정해요. |
| **필요할 때만 열기** | 메뉴 막대에서 기다리다가 기존 창 하나를 열어요. Esc로 숨기고, 지원 기기에서는 몸체 두드리기도 선택할 수 있어요. |

<a id="installation"></a>
## 설치

**macOS 14 이상 · Apple Silicon / Intel 지원.** 실행용 빌드에는 Xcode가 필요하지 않습니다.

### 빌드 결과 받기

1. [GitHub Actions의 맥 앱과 위젯 검증](https://github.com/Hlxecz/Took_mac/actions/workflows/macos.yml)에서 최근 성공한 실행을 엽니다.
2. **Artifacts → Took-Mac**을 다운로드합니다. GitHub 로그인과 저장소 접근 권한이 필요할 수 있습니다.
3. 다운로드한 아카이브 안의 `Took-Mac.zip`도 풀어 `Took Mac.app`을 꺼냅니다.
4. 앱을 `~/Applications`에 옮긴 뒤 실행합니다. 폴더가 없다면 사용자 홈 폴더에 `Applications` 폴더를 먼저 만드세요.

<details>
<summary><strong>소스에서 빌드하고 설치하기 — Xcode·Swift 6 필요</strong></summary>

```sh
git clone https://github.com/Hlxecz/Took_mac.git
cd Took_mac
Scripts/install-app.sh
```

앱과 위젯을 함께 빌드해 `~/Applications/Took Mac.app`에 설치하고 위젯 등록을 갱신합니다. XcodeGen 없이도 포함된 Xcode 프로젝트로 빌드할 수 있습니다.

검사·서명·공유 저장소 설정은 [개발 가이드](docs/DEVELOPMENT.md)를 참고하세요.

</details>

현재는 **개인용 로컬 서명 빌드**입니다. Apple 개발자 계정 없이 로컬 빌드할 수 있으며, Developer ID 서명·공증을 마친 배포판은 아닙니다. 다른 맥에서 실행 허용 절차가 필요하면 [Apple의 앱 실행 안내](https://support.apple.com/en-us/102445)를 확인하세요.

<a id="quick-start"></a>
## 빠른 시작

1. **열기** — 메뉴 막대의 체크 아이콘이나 위젯의 `+`를 누릅니다.
2. **적기** — 계획을 입력하고 <kbd>Enter</kbd>. 달력 버튼에서 날짜·반복을 정할 수 있습니다.
3. **끝내기** — 동그라미를 체크하면 목록에서 사라지고 기록에 남습니다.
4. **숨기기** — <kbd>Esc</kbd>, 창 밖 클릭, 창 닫기로 백그라운드에 둡니다.

**위젯 추가:** 바탕화면 우클릭 → **위젯 편집 → Took Mac**에서 크기를 골라 배치하세요. 앱 설치만으로 위젯이 자동 배치되지는 않습니다.

## 캘린더와 AI 연결

| 사용하려는 기능 | 처음 한 번 할 일 |
| --- | --- |
| **Google·iCloud 일정** | 맥 기본 캘린더에 계정을 연결한 뒤, Took의 **설정 → 캘린더**를 펼쳐 접근을 허용하고 가져올 캘린더를 선택합니다. |
| **이틀 전 알림** | **설정 → 알림**에서 켜고 macOS 알림을 허용합니다. 이틀 전 오전 9시에 알리며 설정의 알림 테스트로 확인할 수 있습니다. |
| **AI 일정 정리** | **설정 → AI 연결**에서 Codex CLI를 설치·로그인합니다. 설치 안내·명령 복사·ChatGPT 로그인·연결 상태 확인을 제공합니다. |

캘린더는 기본적으로 앞으로 7일을 가져오고, 예정에서 보고 있는 달의 앞으로 남은 일정도 불러옵니다. 가져온 일정은 조회 범위에 따라 갱신하고, 오늘·내일 일정은 계획·위젯의 하단 안내에 표시합니다. 직접 적은 계획과 섞이지 않으며 일정에는 완료 체크가 없습니다. 종료 시각이 지나면 안내에서만 빠지고, 직접 적은 계획은 날짜가 지나도 완료하거나 삭제할 때까지 남습니다. 저장 데이터·기록과 원본 캘린더는 삭제하지 않으며 예정 달력에는 별도의 숨김 필터를 적용하지 않습니다. 변경을 감지하거나 5분마다 갱신하고, **지금 새로고침**으로 직접 확인할 수도 있습니다.

**AI 사용 예시:** 입력칸의 **AI**를 켜고 `내일 오후 3시에 디자인 회의 한 시간`을 입력 → 정리된 날짜·시간 확인 → 저장할 캘린더 선택 → **캘린더에 추가**. AI를 끄면 일반 계획으로 바로 입력합니다. `제주도 여행 12월 30일부터 1월 2일까지`처럼 기간을 입력하면 마지막 날까지 포함한 종일 일정 하나로 정리하고, 연도가 바뀌는 날짜도 이어서 처리합니다. 저장 전 미리보기에서 기간을 확인해 주세요.

> [!IMPORTANT]
> **연동 일정을 삭제하면 원본 캘린더에서도 삭제합니다.** 확인창을 거치며 반복 일정은 선택한 회차만 삭제합니다. 완료 체크는 직접 적은 계획에만 표시됩니다. 원본까지 삭제한 일정을 복원하면 같은 제목·날짜·시간의 새 일정을 만들며 참석자 초대와 반복 설정은 복원되지 않습니다.

## 내 화면으로 바꾸기

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/assets/settings-screen.png" width="330" alt="연결 상태가 요약된 접이식 설정 목록" /></td>
    <td width="50%" align="center"><img src="docs/assets/appearance-screen.png" width="330" alt="커스텀 RGB 색상 코드와 배경 효과를 고르는 일반 설정" /></td>
  </tr>
  <tr>
    <td align="center"><strong>필요한 항목만 펼치기</strong><br/>접힌 상태에서도 연결 상태를 확인</td>
    <td align="center"><strong>원하는 색으로</strong><br/>색상 선택기 또는 #RRGGBB 코드 입력</td>
  </tr>
</table>

**설정 → 일반**에서 화면 모양·포인트 색상·배경 효과를 바꿉니다. 색상은 앱·달력·위젯에 적용되며 기본 코랄색으로 되돌릴 수 있습니다. 작은 점은 글·카드와 겹치지 않는 양옆 여백에서만 위로 흐르고, 창을 숨기거나 최소화하면 멈춥니다. macOS의 동작 줄이기를 켜면 정지 상태로 표시합니다.

설정의 펼침 상태와 색상은 다음 실행에도 유지됩니다. **몸체 두드리기**는 별도 항목에서 켜는 선택 기능이며, 기본값은 꺼짐입니다. 센서 지원과 감도는 기기·OS에 따라 다를 수 있습니다.

<a id="faq"></a>
## 자주 묻는 질문

<details>
<summary><strong>위젯이 바로 바뀌지 않아요.</strong></summary>

앱은 변경을 저장한 뒤 WidgetKit에 갱신을 요청하지만 실제 갱신 시점은 macOS가 관리합니다. 위젯이 멈춘 상태라면 앱을 열어 확인하고, 앱 교체 후 문제가 생겼다면 설치 스크립트로 다시 설치하세요. [위젯 진단 방법](docs/DEVELOPMENT.md#위젯-갱신-진단)도 제공합니다.

</details>

<details>
<summary><strong>캘린더 일정이 안 보이거나 재연결 안내가 떠요.</strong></summary>

먼저 맥 기본 캘린더에서 같은 일정이 보이는지 확인하고, Took 설정에서 해당 캘린더가 선택돼 있는지 확인하세요. Google·iCloud 서버 변경은 맥 캘린더로 동기화된 뒤 반영됩니다. 로컬 서명 빌드는 업데이트 후 접근을 다시 허용해야 할 수 있습니다. 이 경우 앱의 **다시 연결**을 누르세요. 자동 갱신에는 Took의 백그라운드 실행이 필요합니다.

</details>

<details>
<summary><strong>AI에 무엇을 보내나요? 별도 API 키가 필요한가요?</strong></summary>

입력 문장과 기준 날짜·시간대·선택한 기본 날짜를 Codex CLI에 전달합니다. 기존 계획 목록과 캘린더 내용은 보내지 않습니다. CLI에 로그인한 ChatGPT 계정을 사용하는 방식에서는 별도 API 키 입력이 필요하지 않습니다. 사용 가능 여부와 한도는 계정에 따라 달라집니다. 연결 표시는 CLI 로그인 상태이며 실제 요청 성공이나 잔여 사용량을 보장하지 않습니다.

AI는 문장을 정리하고 앱이 결과를 검증합니다. 사용자가 확인하고 추가하기 전에는 캘린더에 저장하지 않습니다. AI를 쓰지 않는 일반 계획 입력에는 CLI가 필요하지 않습니다.

</details>

<details>
<summary><strong>계획은 어디에 저장되나요? 기록 비우기는 복원할 수 있나요?</strong></summary>

기본 개인용 빌드는 `~/Library/Application Support/TookMac/tasks.json`에 계획·기록을, 같은 폴더의 `accent.json`에 포인트 색상을 저장합니다. 앱 파일에 개인 계획을 포함해 배포하지 않습니다.

**기록 비우기는 완료 기록과 휴지통을 함께 영구 삭제**하며 복원할 수 없습니다. 진행 중인 계획과 예정은 유지됩니다. 개별 기록은 비우기 전에 복원할 수 있습니다.

</details>

<details>
<summary><strong>푸시하면 자동 설치되나요? 원본 Took과 연결되나요?</strong></summary>

GitHub에 푸시하면 테스트·빌드 결과가 Actions에 보관됩니다. 맥 설치·자동 업데이트·바탕화면 위젯 배치까지 자동으로 실행되지는 않습니다.

이 앱은 원본 iOS Took의 단순한 사용 흐름을 참고해 새로 구현한 독립 프로젝트입니다. 원본의 코드·자산을 사용하지 않으며 원본 Took 앱과 데이터가 연결되지 않습니다.

</details>
