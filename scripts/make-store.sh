#!/bin/bash
# 앱 스토어용 퀵캡처를 만든다. GitHub 판(make-app.sh, make-dmg.sh)과 따로 둔다.
#   scripts/make-store.sh test    샌드박스 시험판 dist/store-test/퀵캡처.app
#   scripts/make-store.sh upload  App Store Connect 에 올릴 dist/store/QuickCapture.pkg
# 번들 ID 는 새 이름을 쓴다. GitHub 판은 쓰던 사람의 권한·설정·자동 업데이트가 끊기지 않게 예전 ID(com.lassocap.app)를 지킨다.
# ID 가 달라 스토어판을 깔아도 GitHub 판의 설정은 그대로 남는다.
# upload 에는 키체인의 스토어용 인증서 두 개와 프로비저닝 프로파일(PROFILE=경로)이 필요하다.
set -euo pipefail
cd "$(dirname "$0")/.."
MODE="${1:-}"
case "$MODE" in
  test)   ID=com.woongbinchoi.quickcapture.storetest; OUT=dist/store-test; export STORE=test ;;
  upload) ID="${BUNDLE_ID:-com.woongbinchoi.quickcapture}"; OUT=dist/store; export STORE=1 ;;
  *) echo "쓰는 법: $0 test|upload" >&2; exit 1 ;;
esac

find_id() { security find-identity -v | awk -F'"' -v a="$1" -v b="$2" 'index($2,a)==1||index($2,b)==1 {print $1; exit}' | awk '{print $2}'; }
if [ "$MODE" = upload ]; then
  APP_ID=$(find_id "Apple Distribution:" "3rd Party Mac Developer Application:")
  PKG_ID=$(find_id "3rd Party Mac Developer Installer:" "Mac Installer Distribution:")
  [ -n "$APP_ID" ] || { echo "키체인에 Apple Distribution 인증서가 없습니다." >&2; exit 1; }
  [ -n "$PKG_ID" ] || { echo "키체인에 Mac Installer Distribution 인증서가 없습니다." >&2; exit 1; }
  [ -f "${PROFILE:-}" ] || { echo "PROFILE=<Mac App Store 프로비저닝 프로파일> 을 지정하세요." >&2; exit 1; }
else
  APP_ID="${SIGN_IDENTITY:-$(find_id "Developer ID Application:" "Apple Development:")}"
fi

# 다른 설정으로 만든 결과와 섞이지 않게 빌드 자리를 나눈다
B=(swift build -c release --arch arm64 --arch x86_64 --scratch-path ".build/store-$MODE")
"${B[@]}"
BIN="$("${B[@]}" --show-bin-path)/QuickCapture"
# productbuild 는 한글 폴더 이름이 풀어 쓴 꼴(NFD)이 아니면 앱을 빼고 빈 pkg 를 만든다. 보이는 이름은 같다.
APP="$OUT/$(printf '퀵캡처' | iconv -f UTF-8 -t UTF-8-MAC).app"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/ko.lproj"
cp "$BIN" "$APP/Contents/MacOS/QuickCapture"
"$BIN" --app-icon "$WORK/AppIcon.iconset" assets/logo.png
iconutil -c icns "$WORK/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"

# 스토어에 QuickCapture 라는 다른 앱이 있어, 어느 언어에서나 퀵캡처로 보이게 한다
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>퀵캡처</string>
  <key>CFBundleDisplayName</key><string>퀵캡처</string>
  <key>CFBundleDevelopmentRegion</key><string>ko</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleIdentifier</key><string>$ID</string>
  <key>CFBundleExecutable</key><string>QuickCapture</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleSupportedPlatforms</key><array><string>MacOSX</string></array>
  <key>CFBundleShortVersionString</key><string>$(cat VERSION)</string>
  <key>CFBundleVersion</key><string>${BUILD:-$(date '+%y%m%d.%H%M')}</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.productivity</string>
  <key>LSUIElement</key><true/>
  <key>NSHighResolutionCapable</key><true/>
  <key>ITSAppUsesNonExemptEncryption</key><false/>
  <key>DTPlatformName</key><string>macosx</string>
  <key>DTSDKName</key><string>macosx$(xcrun --show-sdk-version)</string>
  <key>DTXcode</key><string>$(defaults read "$(xcode-select -p)/../Info" DTXcode)</string>
  <key>DTXcodeBuild</key><string>$(xcodebuild -version | awk '/Build version/ {print $3}')</string>
  <key>NSDownloadsFolderUsageDescription</key><string>캡처와 화면 녹화 파일을 다운로드 폴더에 저장하고 녹화 목록을 보여 줍니다.</string>
</dict>
</plist>
PLIST
printf '"CFBundleDisplayName" = "퀵캡처";\n"CFBundleName" = "퀵캡처";\n' > "$APP/Contents/Resources/ko.lproj/InfoPlist.strings"

# 앱이 스스로 바꾸고 읽는 값: UserDefaults(CA92.1), 사용자가 고른 파일의 시각(3B52.1)
cat > "$APP/Contents/Resources/PrivacyInfo.xcprivacy" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>NSPrivacyTracking</key><false/>
  <key>NSPrivacyTrackingDomains</key><array/>
  <key>NSPrivacyCollectedDataTypes</key><array/>
  <key>NSPrivacyAccessedAPITypes</key>
  <array>
    <dict><key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryUserDefaults</string>
      <key>NSPrivacyAccessedAPITypeReasons</key><array><string>CA92.1</string></array></dict>
    <dict><key>NSPrivacyAccessedAPIType</key><string>NSPrivacyAccessedAPICategoryFileTimestamp</string>
      <key>NSPrivacyAccessedAPITypeReasons</key><array><string>3B52.1</string></array></dict>
  </array>
</dict>
</plist>
PLIST

# 네트워크 권한은 넣지 않는다. 스토어판은 인터넷을 쓰지 않는다.
ENT="$WORK/app.entitlements"
cat > "$ENT" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>com.apple.security.app-sandbox</key><true/>
  <key>com.apple.security.files.user-selected.read-write</key><true/>
  <key>com.apple.security.files.downloads.read-write</key><true/>
  <key>com.apple.security.files.bookmarks.app-scope</key><true/>
</dict>
</plist>
PLIST
if [ "$MODE" = upload ]; then
  cp "$PROFILE" "$APP/Contents/embedded.provisionprofile"
  xattr -c "$APP/Contents/embedded.provisionprofile"
  security cms -D -i "$PROFILE" > "$WORK/profile.plist"
  for k in com.apple.application-identifier com.apple.developer.team-identifier; do
    v=$(/usr/libexec/PlistBuddy -c "Print :Entitlements:$k" "$WORK/profile.plist")
    /usr/libexec/PlistBuddy -c "Add :$k string $v" "$ENT"
  done
  case "$(/usr/libexec/PlistBuddy -c 'Print :com.apple.application-identifier' "$ENT")" in
    *".$ID") ;; *) echo "프로파일의 번들 ID 가 $ID 가 아닙니다." >&2; exit 1 ;;
  esac
fi
codesign --force --sign "${APP_ID:--}" --options runtime --entitlements "$ENT" "$APP"
codesign --verify --strict "$APP"

if [ "$MODE" = upload ]; then
  productbuild --component "$APP" /Applications --sign "$PKG_ID" "$OUT/QuickCapture.pkg"
  # 내용이 빈 pkg 를 올리지 않게 다시 풀어 서명까지 확인한다
  pkgutil --expand-full "$OUT/QuickCapture.pkg" "$WORK/pkg"
  PACKED=$(find "$WORK/pkg" -name '*.app' -prune)
  [ -n "$PACKED" ] && [ -x "$PACKED/Contents/MacOS/QuickCapture" ] || { echo "pkg 안에 앱이 없습니다." >&2; exit 1; }
  codesign --verify --strict "$PACKED"
  pkgutil --check-signature "$OUT/QuickCapture.pkg" | head -3
  echo "완료: $OUT/QuickCapture.pkg (Transporter 로 올리기)"
else
  echo "완료: $APP"
fi
