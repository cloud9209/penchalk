#!/bin/zsh
# 개발용 PenChalk.app을 build/ 아래에 만든다. 자동 업데이트는 꺼져 있다.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh

swift build -c release
assemble_app .build/release/PenChalk build/PenChalk.app
# 개발 인증서가 있으면 그것으로 서명하고, 없으면 임시 서명한다.
IDENTITY="${PENCHALK_SIGN_IDENTITY:-Apple Development}"
if ! security find-identity -v -p codesigning | grep -q "$IDENTITY"; then IDENTITY="-"; fi
sign_app build/PenChalk.app "$IDENTITY" 2>/dev/null
echo "built: $(pwd)/build/PenChalk.app"
