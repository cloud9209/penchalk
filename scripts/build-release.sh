#!/bin/zsh
# 배포용 PenChalk.app을 build/release/ 아래에 만든다.
# Intel과 Apple Silicon 겸용으로 빌드하고 Developer ID로 서명한 뒤 zip으로 묶는다.
# Apple 공증과 업데이트 목록(appcast) 생성은 이 스크립트가 하지 않는다.
#
# release.config가 있으면 자동 업데이트 설정을 Info.plist에 넣는다. 형식은 다음과 같다.
#   GITHUB_REPO=owner/repo
#   SPARKLE_PUBLIC_KEY=<generate_keys가 출력한 공개 키>
#   POSTHOG_PROJECT_KEY=<PostHog PenChalk 프로젝트의 phc_ 키>  (선택)
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
IDENTITY="${PENCHALK_RELEASE_IDENTITY:-Developer ID Application}"
if ! security find-identity -v -p codesigning | grep -q "$IDENTITY"; then
  echo "error: 서명 인증서 '$IDENTITY'를 찾지 못했습니다." >&2
  exit 1
fi

swift build -c release --arch arm64 --arch x86_64
APP=build/release/PenChalk.app
assemble_app .build/apple/Products/Release/PenChalk "$APP"

if [ -f release.config ]; then
  source release.config
  PLIST="$APP/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Add :SUFeedURL string https://github.com/$GITHUB_REPO/releases/latest/download/appcast.xml" "$PLIST"
  /usr/libexec/PlistBuddy -c "Add :SUPublicEDKey string $SPARKLE_PUBLIC_KEY" "$PLIST"
  /usr/libexec/PlistBuddy -c "Add :SUEnableAutomaticChecks bool true" "$PLIST"
  # 새 버전을 창 없이 내려받아 앱을 끌 때 설치한다. 강의나 녹화 중에 업데이트 창이 뜨지 않게 하기 위해서다.
  /usr/libexec/PlistBuddy -c "Add :SUAutomaticallyUpdate bool true" "$PLIST"
  # 익명 사용 통계(PostHog). 키가 없으면 통계 기능 없이 빌드된다.
  if [ -n "${POSTHOG_PROJECT_KEY:-}" ]; then
    /usr/libexec/PlistBuddy -c "Add :PenChalkPostHogKey string $POSTHOG_PROJECT_KEY" "$PLIST"
    /usr/libexec/PlistBuddy -c "Add :PenChalkPostHogHost string ${POSTHOG_HOST:-https://us.i.posthog.com}" "$PLIST"
  else
    echo "warning: release.config에 POSTHOG_PROJECT_KEY가 없어 사용 통계 없이 빌드합니다." >&2
  fi
else
  echo "warning: release.config가 없어 자동 업데이트 없이 빌드합니다." >&2
fi

sign_app "$APP" "$IDENTITY" --options runtime --timestamp
codesign --verify --deep --strict --verbose=2 "$APP"
ditto -c -k --keepParent "$APP" "build/release/PenChalk-$VERSION.zip"
echo "built: $(pwd)/build/release/PenChalk-$VERSION.zip"
