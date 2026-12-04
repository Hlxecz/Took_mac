# README 구성 참고

2026-12-04에 GitHub API의 기본 브랜치 README와 스타 수를 직접 확인했습니다. 아래 10개는 규모가 큰 macOS 앱 또는 macOS를 지원하는 앱 중 Took의 소개·설치·화면 설명에 참고할 만한 저장소를 고른 목록입니다. 전체 GitHub의 순위표는 아닙니다.

| 저장소 | 확인한 스타 수 | README에서 확인한 구성 | Took에 반영한 점 |
| --- | ---: | --- | --- |
| [Ice](https://github.com/jordanbaird/Ice/blob/main/README.md) | 30,158 | 로고·배너 다음에 설치 안내, 기능별 갤러리를 배치 | 첫 화면에 실제 계획·달력 화면을 배치하고 스크린샷에 기능 이름을 붙임 |
| [Rectangle](https://github.com/rxhanson/Rectangle/blob/main/README.md) | 30,399 | 지원 환경과 설치를 앞에 두고 사용법을 표로 설명 | 실행 조건을 짧게 명시하고 기능별 동작을 표로 비교 |
| [stats](https://github.com/exelban/stats/blob/master/README.md) | 43,825 | 실제 앱 화면을 크게 보여주고 설치·요구 환경·FAQ를 분리 | 최신 스크린샷을 주된 시각 자료로 사용하고 위젯 갱신 FAQ를 별도로 제공 |
| [Maccy](https://github.com/p0deje/Maccy/blob/master/README.md) | 22,581 | 짧은 기능 목록, 단계별 기본 사용, 고급 내용과 FAQ를 구분 | Enter·Esc를 포함한 짧은 사용 순서와 접을 수 있는 상세 설명 |
| [AeroSpace](https://github.com/nikitabobko/AeroSpace/blob/main/README.md) | 24,037 | 사용자용 가이드와 개발 문서를 연결하고 프로젝트 상태를 명시 | 기능 소개와 개발 가이드를 분리하고 로컬 서명 빌드 상태를 정확히 설명 |
| [iina](https://github.com/iina/iina/blob/develop/README.md) | 47,422 | 제품 소개 뒤 기능·다운로드·소스 빌드를 분리 | 빌드 결과 받기와 소스에서 설치하기를 서로 다른 경로로 안내 |
| [localsend](https://github.com/localsend/localsend/blob/main/README.md) | 102,150 | 화면 비교, 다운로드 표, 문제 해결 표를 함께 제공 | 설치 경로를 비교하고 기능별 처음 설정을 표로 안내 |
| [lossless-cut](https://github.com/mifi/lossless-cut/blob/master/README.md) | 46,692 | 대표 화면과 핵심 기능만 README에 두고 상세 문서를 연결 | 긴 구현 설명을 줄이고 개발·변경 내역으로 연결 |
| [Karabiner-Elements](https://github.com/pqrs-org/Karabiner-Elements/blob/main/README.md) | 23,205 | 사용자용 다운로드·지원 환경과 개발자용 빌드를 구분 | 앱 실행에 필요한 조건과 소스 빌드에 필요한 도구를 구분 |
| [MonitorControl](https://github.com/MonitorControl/MonitorControl/blob/main/README.md) | 34,928 | 기능별 화면과 설정 화면을 따로 보여줌 | 계획·월간 달력 외에 접이식 설정과 개인화 화면을 추가 |

## 이번 정리 기준

- 제품 소개 → 실제 화면 → 설치 → 짧은 사용법 → 연결·개인화 → FAQ → 개발 문서 순서로 읽도록 구성했습니다.
- GitHub Actions의 빌드 결과를 받는 방법과 Xcode로 소스에서 설치하는 방법을 구분했습니다. 존재하지 않는 릴리스 다운로드나 App Store 링크는 만들지 않았습니다.
- 캘린더 원본 삭제, AI에 전달되는 정보, macOS가 관리하는 위젯 갱신 시점을 분명히 적었습니다.
- 이전 컨셉 이미지는 README에서 제외하고 0.10.1의 실제 앱 화면을 다시 촬영했습니다. 화면의 계획은 별도 소개용 데이터이며 개인 일정·계정 정보는 포함하지 않습니다.
- 다른 저장소의 로고·스크린샷·본문은 복사하지 않았습니다. 참고한 것은 정보 구조와 설명 방식입니다. 스타 수는 위 확인일의 값이며 이후 바뀔 수 있습니다.
