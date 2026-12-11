# 빌드 스크립트가 함께 쓰는 함수. 프로젝트 루트에서 source 한다.

SPARKLE_FRAMEWORK=".build/artifacts/sparkle/Sparkle/Sparkle.xcframework/macos-arm64_x86_64/Sparkle.framework"

# 앱 번들을 조립한다. 인자는 실행 파일 경로, 번들 경로.
assemble_app() {
  local binary="$1" app="$2"
  mkdir -p "$app/Contents/MacOS" "$app/Contents/Frameworks" "$app/Contents/Resources"
  cp -f "$binary" "$app/Contents/MacOS/PenChalk"
  cp -f Resources/Info.plist "$app/Contents/Info.plist"
  cp -f Resources/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
  # 프레임워크 안의 심볼릭 링크를 그대로 유지해야 한다.
  ditto "$SPARKLE_FRAMEWORK" "$app/Contents/Frameworks/Sparkle.framework"
}

# 안쪽(Sparkle 구성 요소)부터 바깥(앱) 순서로 서명한다. 인자는 번들 경로, 인증서, 그 뒤는 codesign 추가 옵션.
sign_app() {
  local app="$1" identity="$2"; shift 2
  local sparkle="$app/Contents/Frameworks/Sparkle.framework"
  codesign --force --sign "$identity" "$@" "$sparkle/Versions/B/XPCServices/Installer.xpc"
  codesign --force --sign "$identity" "$@" --preserve-metadata=entitlements "$sparkle/Versions/B/XPCServices/Downloader.xpc"
  codesign --force --sign "$identity" "$@" "$sparkle/Versions/B/Autoupdate"
  codesign --force --sign "$identity" "$@" "$sparkle/Versions/B/Updater.app"
  codesign --force --sign "$identity" "$@" "$sparkle"
  codesign --force --sign "$identity" "$@" "$app"
}
