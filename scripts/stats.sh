#!/bin/zsh
# GitHub 릴리즈의 다운로드 수를 버전별로 보여 준다. gh CLI 로그인이 필요하다.
#   새 설치   사람이 내려받는 dmg
#   업데이트  자동 업데이트가 받는 zip과 차분 파일(delta)
#   확인      업데이트 목록(appcast.xml)을 읽은 횟수. 최신 릴리즈의 값만 계속 늘어난다.
# 숫자는 누적이고 같은 사람이 여러 번 받은 것도 센다. 날짜별 기록은 GitHub가 주지 않는다.
set -euo pipefail
cd "$(dirname "$0")/.."
source release.config

gh api "repos/$GITHUB_REPO/releases" --paginate | python3 -c '
import json, sys
releases = json.load(sys.stdin)
total_install = total_update = 0
print("버전        새 설치   업데이트   확인")
for release in releases:
    install = update = check = 0
    for asset in release["assets"]:
        name, count = asset["name"], asset["download_count"]
        if name.endswith(".dmg"): install += count
        elif name.endswith(".zip") or name.endswith(".delta"): update += count
        elif name == "appcast.xml": check += count
    total_install += install; total_update += update
    print("%-10s %8d %10d %6d" % (release["tag_name"], install, update, check))
print("%-10s %8d %10d" % ("합계", total_install, total_update))
'
gh api "repos/$GITHUB_REPO" --jq '"별 \(.stargazers_count), 포크 \(.forks_count)"'
gh api "repos/$GITHUB_REPO/traffic/views" --jq '"최근 14일 방문 \(.count)회, 방문자 \(.uniques)명"'
