# PenChalk

강의를 녹화하다 필요해서 만든, 화면 위에 바로 그리는 맥 앱. 메뉴 막대에만 뜬다. 영어 문서는 [README.md](../README.md)에 있다.

## 용어

- **그리기 모드**: 모든 화면에 투명한 창을 덮고 마우스로 그릴 수 있는 상태. 끄면 그림을 모두 지운다. 다시 켠 뒤 ⌘Z를 누르면 되살아난다.
- **캔버스**: 화면 하나를 덮는 그리기 영역(`CanvasView`). 그린 것은 도형마다 레이어 하나로 남는다.
- **도구 모음**: 화면 아래쪽에서 도구, 색, 굵기를 마우스로 고르는 막대(`ToolbarView`). 나만 보는 용도라 macOS 화면 캡처에는 찍히지 않는다. 버튼 아래에 단축키가 적혀 있다.
- **키 입력 표시**: 누른 키를 화면 아래쪽에 크게 보여 줬다가 1.6초 뒤 사라지는 기능. 녹화에 함께 찍힌다.

## 쓰는 법

| 키 | 동작 |
|---|---|
| ⌥ + Tab | 그리기 모드 켜기, 끄기 |
| B, A, L, R, E | 브러시, 화살표, 선, 사각형, 원 |
| Shift + 드래그 | 정사각형, 정원, 45도 단위 선 |
| 1~6 | 빨강, 노랑, 초록, 파랑, 흰색, 검정 |
| [ , ] | 굵기 줄이기, 늘리기 |
| ⌘Z, ⇧⌘Z | 실행 취소, 다시 실행 |
| ⌫ | 모두 지우기 (⌘Z로 되돌릴 수 있음) |
| Esc | 그리기 모드 끄기 |

같은 단축키를 쓰는 앱(ScreenBrush 등)이 켜져 있으면 두 앱이 함께 반응한다.

## 키 입력 표시

- 켜져 있으면 누르는 모든 키를 보여 준다. 어떤 키가 단축키인지는 앱마다 달라서 가리지 않는다. Space 하나도 단축키일 수 있다.
- 도구 모음의 키보드 버튼이나 메뉴 막대 메뉴의 "키 입력 표시"로 켜고 끈다. 단축키는 두지 않는다. 어떤 키든 설명 대상일 수 있어서다. 그리기 모드와 상관없이 앱이 떠 있는 동안 동작한다.
- 보조키와 함께 누른 조합은 화면의 키캡을 새로 바꾼다. 보조키 없이 이어 누른 키는 뒤에 이어 붙는다(최대 8개).
- 입력 소스가 한글이어도 영문 자판 글자로 보여 준다.
- 켜 둔 동안에는 타이핑하는 글자도 화면과 녹화에 뜬다. 암호를 칠 때는 끈다. macOS가 보호하는 암호 입력 칸의 키는 앱에 전달되지 않는다.
- macOS의 입력 모니터링 권한이 필요하다. 받은 키는 저장하지 않는다.

## 익명 사용 통계

- 배포용 빌드는 얼마나 쓰였는지 횟수만 PostHog로 보낸다. 앱 실행, 그리기 모드 시작, 그리기 모드 한 번에 도구별로 그린 개수, 키 입력 표시를 켠 일이다.
- 함께 보내는 것은 앱 버전, macOS 버전, 처음 실행할 때 만든 무작위 ID다. 누른 키의 내용, 그림, 화면, 파일, 계정은 보내지 않는다.
- 메뉴 막대 메뉴의 "익명 사용 통계 보내기"로 끈다. 개발용 빌드에는 키가 없어 보내지 않는다.

그림은 시간이 지나도 저절로 사라지지 않는다. 그리기 모드를 끄거나(⌥Tab, Esc, 다른 앱으로 전환) ⌫를 누르면 지워진다.

## 빌드와 실행

```sh
./scripts/build-app.sh          # 개발용 build/PenChalk.app 생성
open build/PenChalk.app
.build/release/PenChalk --selftest /tmp   # 창 없이 그리기 경로 점검, PNG 출력
./scripts/build-release.sh      # 배포용. Intel과 Apple Silicon 겸용, Developer ID 서명, zip
./scripts/release.sh            # 공개용. 공증, dmg, 업데이트 목록까지
swift scripts/make-icon.swift   # 앱 아이콘(Resources/AppIcon.icns) 다시 그리기
```

배포용 빌드에 자동 업데이트를 넣으려면 `release.config`에 `GITHUB_REPO`, `SPARKLE_PUBLIC_KEY`, `NOTARY_PROFILE`, 선택으로 `POSTHOG_PROJECT_KEY`를 적는다. 새 버전은 창 없이 내려받아 앱을 끌 때 설치된다. 이 파일은 git에 올리지 않는다.

다른 도구에서 켜고 끄려면 분산 알림 `club.vibebuild.penchalk.toggle`을 보낸다.

## 구조

- `StrokeSmoother`: 점 5개마다 넷째 점을 셋째와 다섯째의 중점으로 옮겨 3차 베지어로 잇는 브러시 보정.
- `CanvasView`: 마우스 입력을 도형 레이어로 만든다. `ShapePath`가 도형 경로를 계산한다.
- `History`: 모든 화면이 함께 쓰는 실행 취소 기록.
- `AppSettings`: 현재 도구, 색, 굵기와 키 입력 표시 설정.
- `OverlayWindow`: 화면 하나를 덮는 투명 창. 그림은 녹화에 찍힌다.
- `ToolbarWindow`, `ToolbarView`, `ToolbarButton`: 도구 모음. 창은 `sharingType = .none`으로 캡처에서 뺀다. 점검할 때만 `PENCHALK_CAPTURE_TOOLBAR=1`로 캡처에 찍히게 할 수 있다.
- `KeystrokeMonitor`, `KeystrokeFormatter`, `KeystrokeWindow`: 키 입력 표시. 듣기, 키캡으로 바꾸기, 화면 표시.
- `HotKey`: 전역 단축키 ⌥ + Tab 등록.
- `AppUpdater`: 자동 업데이트(Sparkle). 배포용 빌드에서만 켜진다.
- `UsageStats`: 익명 사용 통계(PostHog). 배포용 빌드에 키가 있을 때만 켜진다.
- `L10n`: 화면 문구. 시스템 언어가 한국어면 한국어, 아니면 영어.
- `AppDelegate`: 그리기 모드 전환, 키 처리, 메뉴 막대.
