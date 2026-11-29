#!/bin/bash
# App Store screenshots from a debug simulator build, showing the real account.
# Usage: scripts/store-shots.sh "<simulator name>" <out dir> <prefix> <app to open> [dark|light]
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
