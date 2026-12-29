#!/bin/bash
# 배포용 dist/QuickCapture.dmg 를 만든다.
# - Developer ID 로 서명 + Apple 공증(notarize) + 공증 결과 붙이기(staple)
#   → 업데이트해도 화면 기록 권한이 유지되고, 처음 열 때 "확인되지 않은 개발자" 경고가 없다.
# - 공증 로그인 정보는 미리 키체인에 저장해 둔다:
#     xcrun notarytool store-credentials lassocap --apple-id <Apple ID> --team-id <팀 ID>
#   (프로필 이름을 바꾸려면 NOTARY_PROFILE 로 지정)
# - 열면 QuickCapture.app 과 Applications 바로가기가 보이는 DMG
# - 0.4.22 까지의 앱은 업데이트할 때 LassoCap.dmg 안의 LassoCap.app 을 찾는다(0.4.21·0.4.22 는 CapturePie.dmg 가 없으면). 그 사람들도 업데이트되게
#   같은 앱을 예전 이름으로 담은 dist/LassoCap.dmg 도 만든다. 릴리스에는 두 파일을 모두 올린다.
set -euo pipefail
cd "$(dirname "$0")/.."

PROFILE="${NOTARY_PROFILE:-lassocap}"
IDENTITY="${SIGN_IDENTITY:-$(security find-identity -v -p codesigning | awk '/"Developer ID Application:/ {print $2; exit}')}"
if [ -z "$IDENTITY" ]; then
  echo "Developer ID Application 인증서가 키체인에 없습니다." >&2
  exit 1
fi

if ! grep -qF "(\"$(cat VERSION)\"," Sources/QuickCapture/Changelog.swift; then
  echo "Changelog.swift 에 $(cat VERSION) 업데이트 내역이 없습니다." >&2
  exit 1
fi

SIGN_IDENTITY="$IDENTITY" HARDENED=1 scripts/make-app.sh

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# 1) 앱 공증 → 앱에 공증 결과를 붙인다 (설치 후 오프라인에서도 경고 없이 열림)
ditto -c -k --keepParent dist/QuickCapture.app "$WORK/QuickCapture.zip"
xcrun notarytool submit "$WORK/QuickCapture.zip" --keychain-profile "$PROFILE" --wait
xcrun stapler staple dist/QuickCapture.app

# 2) DMG 만들기 → 서명 (이름만 다른 같은 앱)
# 둘을 한꺼번에 만들었을 때 디스크로 연결된 채 잠겨 공증 전송이 멈춘 적이 있어, 하나씩 만들고 읽히는지 확인한다.
make_dmg() {
  local name=$1 dmg="dist/$1.dmg"
  mkdir "$WORK/$name"
  ditto dist/QuickCapture.app "$WORK/$name/$name.app"
  ln -s /Applications "$WORK/$name/Applications"
  hdiutil create -volname "$name" -srcfolder "$WORK/$name" -ov -format UDZO "$dmg" >/dev/null
  codesign --force --sign "$IDENTITY" --timestamp "$dmg"
  hdiutil verify -quiet "$dmg" || { echo "$dmg 를 읽을 수 없습니다. 디스크로 연결돼 있으면 꺼낸 뒤 다시 하세요." >&2; return 1; }
}
make_dmg QuickCapture
make_dmg LassoCap

# 3) 공증 → 붙이기. 기다리는 시간이 길어 둘을 같이 돌린다. 하나라도 실패하면 멈춘다.
notarize_dmg() {
  local dmg="dist/$1.dmg"
  xcrun notarytool submit "$dmg" --keychain-profile "$PROFILE" --wait
  xcrun stapler staple "$dmg"
  spctl -a -t open --context context:primary-signature -v "$dmg"
}
notarize_dmg QuickCapture & A=$!
notarize_dmg LassoCap & B=$!
wait $A
wait $B

spctl -a -t exec -v dist/QuickCapture.app
echo "완료: dist/QuickCapture.dmg, dist/LassoCap.dmg (릴리스에 둘 다 올릴 것)"
