#!/bin/bash
# App Store screenshots from a debug simulator build, showing the real account.
# Usage: scripts/store-shots.sh "<simulator name>" <out dir> <prefix> <app to open> [dark|light] [preview]
# With "preview" (iPhone only, needs ffmpeg) it records the App Preview video <prefix>-preview.mp4 instead.
# Build first: xcodebuild -scheme CyllenePhone -configuration Debug -derivedDataPath build/simshots ...
# The API key comes from ~/.asc/config.json and is never printed.
set -euo pipefail
sim=$1 out=$2 prefix=$3 open_app=$4 look=${5:-dark}
app=build/simshots/Build/Products/Debug-iphonesimulator/Cyllene.app
id=com.nulljosh.hermes
# ponytail: own device per model, a shared booted simulator gets taken over by other sessions.
dev="Cyllene Shots $sim"
udid=$(xcrun simctl list devices available -j | python3 -c "
import json,sys
print(next((d['udid'] for r in json.load(sys.stdin)['devices'].values() for d in r if d['name']==sys.argv[1]),''))" "$dev")
[ -n "$udid" ] || udid=$(xcrun simctl create "$dev" "$sim")
mkdir -p "$out"

keys=$(python3 -c "
import json,os,base64,shlex
c=json.load(open(os.path.expanduser('~/.asc/config.json')))
k=next(x for x in c['keys'] if x['name']==c['default_key_name'])
pem=open(os.path.expanduser(k['private_key_path']),'rb').read()
for k,v in dict(KEY_ID=k['key_id'],ISSUER_ID=k['issuer_id'],KEY_PEM_B64=base64.b64encode(pem).decode()).items():
    print('export SIMCTL_CHILD_HERMES_'+k+'='+shlex.quote(v))
")
eval "$keys"

xcrun simctl boot "$udid" 2>/dev/null || true
xcrun simctl bootstatus "$udid" >/dev/null
xcrun simctl ui "$udid" appearance "$look"
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState discharging --batteryLevel 100 \
  --cellularMode active --cellularBars 4 --wifiBars 3 --dataNetwork wifi --operatorName ''
xcrun simctl install "$udid" "$app"

# The App Preview: UITests/PreviewTour.swift drives the app, and its mark file says when to record.
if [ "${6:-}" = preview ]; then
  command -v ffmpeg >/dev/null || { echo "preview needs ffmpeg" >&2; exit 1; }
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  export TEST_RUNNER_HERMES_KEY_ID=$SIMCTL_CHILD_HERMES_KEY_ID TEST_RUNNER_HERMES_ISSUER_ID=$SIMCTL_CHILD_HERMES_ISSUER_ID
  export TEST_RUNNER_HERMES_KEY_PEM_B64=$SIMCTL_CHILD_HERMES_KEY_PEM_B64
  export TEST_RUNNER_HERMES_OPEN_APP=$open_app TEST_RUNNER_CYLLENE_MARK=$tmp/mark
  set -m   # without job control a background recorder starts with SIGINT ignored
  xcodebuild test -scheme CyllenePhone -configuration Debug -derivedDataPath build/simshots -destination "id=$udid" \
    -only-testing:CyllenePhoneUITests/PreviewTour -parallel-testing-enabled NO -resultBundlePath "$tmp/tour.xcresult" >"$tmp/log" 2>&1 &
  tour=$!
  while [ ! -e "$tmp/mark" ] && kill -0 "$tour" 2>/dev/null; do sleep 0.2; done
  if [ -e "$tmp/mark" ]; then
    xcrun simctl io "$udid" recordVideo --codec=h264 "$tmp/raw.mov" >/dev/null 2>&1 &
    rec=$!
    while [ -e "$tmp/mark" ] && kill -0 "$tour" 2>/dev/null; do sleep 0.2; done
    kill -INT "$rec"; wait "$rec" || true
  fi
  wait "$tour" || { grep -E "error:" "$tmp/log" | sort -u | head -10 >&2; exit 1; }
  # Apple's iPhone preview format: 886x1920, 30 fps, H.264 High 4.0, stereo AAC (silent here), 15 to 30 s.
  ffmpeg -y -loglevel error -i "$tmp/raw.mov" -f lavfi -i anullsrc=channel_layout=stereo:sample_rate=48000 -map 0:v -map 1:a \
    -vf "fps=30,scale=886:1920:force_original_aspect_ratio=increase,crop=886:1920,setsar=1" \
    -c:v libx264 -profile:v high -level 4.0 -pix_fmt yuv420p -b:v 10M -maxrate 12M -bufsize 20M \
    -c:a aac -b:a 256k -shortest -t 29.5 -movflags +faststart "$out/$prefix-preview.mp4"
  exit
fi

# shot <file> <seconds to settle> [ENV=value ...]
shot() {
  local file=$1 wait=$2; shift 2
  xcrun simctl terminate "$udid" "$id" 2>/dev/null || true
  env "${@/#/SIMCTL_CHILD_HERMES_}" xcrun simctl launch "$udid" "$id" -onboarded 1 >/dev/null
  sleep "$wait"
  xcrun simctl io "$udid" screenshot --type=png "$out/$prefix-$file.png" >/dev/null 2>&1
}

shot 1-apps 14 NONE=1
shot 2-checklist 25 "OPEN_APP=$open_app" ANY_VERSION=1 HIDE_SALES=1
# ponytail: no Reviews shot, the fleet has one review at most per app; add when there are real ones.
shot 3-builds 25 "OPEN_APP=$open_app" TAB=Builds HIDE_SALES=1
shot 4-status 20 SCREEN=status STATUS_FROM=review
xcrun simctl terminate "$udid" "$id" 2>/dev/null || true
