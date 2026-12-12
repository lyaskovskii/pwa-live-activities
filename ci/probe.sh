#!/bin/bash
set -euo pipefail

sdk=$(xcrun --sdk iphonesimulator --show-sdk-version)
device=$(xcrun simctl list devices available --json | jq -er --arg sdk "$sdk" '
  .devices | to_entries
  | map(select(.key | contains(".SimRuntime.iOS-")))
  | map(.version = (.key | split("iOS-")[1] | split("-")[0:2] | map(tonumber)))
  | map(select(.version <= ($sdk | split(".") | map(tonumber) | .[0:2])))
  | sort_by(.version) | reverse
  | first(.[].value[] | select(.name | startswith("iPhone")) | .udid)
')
echo "Selected simulator $device"
xcrun simctl bootstatus "$device" -b
build=(xcodebuild -project PushExperiment.xcodeproj -scheme PushExperiment
       -destination "platform=iOS Simulator,id=$device"
       -derivedDataPath .build/ci -parallel-testing-enabled NO)
"${build[@]}" build-for-testing -quiet
xcrun simctl install "$device" .build/ci/Build/Products/Debug-iphonesimulator/TimerClip.app

log=.build/ci-test.log
status=0
"${build[@]}" test-without-building > "$log" 2>&1 || status=$?
{
  echo '### ActivityKit simulator probe'
  echo 'Each target waits up to 60 seconds. Only token presence is reported.'
  echo '~~~'
  grep '^PUSH_RESULT ' "$log" || echo 'No completed probes.'
  echo '~~~'
} | tee -a "$GITHUB_STEP_SUMMARY"

if (( status != 0 )); then
  grep -E 'error:|failed|^Test Case' "$log" | tail -25 || true
  exit "$status"
fi
grep -q '^PUSH_RESULT control .*pushToStart=received' "$log"
grep -q '^PUSH_RESULT clip .*pushToStart=received' "$log"
