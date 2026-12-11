#!/bin/zsh
# 공개용 파일을 build/release/ 아래에 만든다.
#   PenChalk-<버전>.zip  자동 업데이트(Sparkle)가 받는 파일
#   PenChalk-<버전>.dmg  사람이 내려받는 설치 파일
#   appcast.xml          자동 업데이트 목록
#   PenChalk<빌드>-<이전 빌드>.delta  차분 업데이트 파일(있을 때)
# 서명, Apple 공증, 공증 표 붙이기까지 한다. GitHub에 올리는 일은 하지 않는다.
# 터미널 앞에서 직접 실행한다. 백그라운드로 돌리면 업데이트 서명 키를 키체인에서 읽지 못한다.
# release.config에 GITHUB_REPO, SPARKLE_PUBLIC_KEY, NOTARY_PROFILE이 있어야 한다.
set -euo pipefail
cd "$(dirname "$0")/.."
source release.config

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist)
IDENTITY="${PENCHALK_RELEASE_IDENTITY:-Developer ID Application}"
APP=build/release/PenChalk.app
ZIP=build/release/PenChalk-$VERSION.zip
DMG=build/release/PenChalk-$VERSION.dmg

./scripts/build-release.sh

echo "== 앱 공증"
xcrun notarytool submit "$ZIP" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$APP"
# 공증 표가 붙은 앱으로 zip을 다시 묶는다.
ditto -c -k --keepParent "$APP" "$ZIP"

echo "== 설치 파일(dmg)"
rm -rf build/release/dmg
mkdir -p build/release/dmg
ditto "$APP" build/release/dmg/PenChalk.app
ln -s /Applications build/release/dmg/Applications
hdiutil create -volname "PenChalk" -srcfolder build/release/dmg -ov -format UDZO "$DMG" >/dev/null
codesign --force --sign "$IDENTITY" --timestamp "$DMG"
xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
xcrun stapler staple "$DMG"

echo "== 업데이트 목록"
mkdir -p build/updates
cp -f "$ZIP" build/updates/
if [ -f "release-notes/$VERSION.html" ]; then cp -f "release-notes/$VERSION.html" "build/updates/PenChalk-$VERSION.html"; fi
.build/artifacts/sparkle/Sparkle/bin/generate_appcast \
  --download-url-prefix "https://github.com/$GITHUB_REPO/releases/download/v$VERSION/" \
  --embed-release-notes build/updates
# generate_appcast는 예전 버전의 주소까지 이번 버전 태그로 바꿔 쓴다. 각 zip이 자기 버전 태그를 가리키게 되돌린다.
sed -E -i '' 's#releases/download/v[^/]+/PenChalk-([0-9.]+)\.zip#releases/download/v\1/PenChalk-\1.zip#g' build/updates/appcast.xml
cp -f build/updates/appcast.xml build/release/appcast.xml
# 이번 빌드로 오는 차분 업데이트 파일도 같은 릴리즈에 올려야 한다.
BUILD=$(/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" Resources/Info.plist)
cp -f build/updates/PenChalk"$BUILD"-*.delta build/release/ 2>/dev/null || true

spctl -a -vv "$APP"
echo "ready: $ZIP, $DMG, build/release/appcast.xml, build/release/*.delta"
