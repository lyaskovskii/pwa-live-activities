# PWA Live Activities

Can a workout timer started in a progressive web app appear on the iPhone Lock Screen and in the Dynamic Island without installing a full app?

**Experimental.** The web timer runs on its own. The current demo needs a Mac to launch a native App Clip in the iOS Simulator. There is no working end-to-end flow from a PWA on an iPhone yet.

## Try the web timer

From the repository root, serve the demo with Python 3.

```sh
python3 -m http.server 8000 --bind 127.0.0.1 --directory web
```

Open [localhost:8000](http://localhost:8000), choose a rest interval and tap **Начать отдых**. The interface is in Russian. A message saying TimerClip could not open is expected with this static server. The countdown continues and survives a reload.

## How the simulator demo works

1. The [web timer](web/demo.js) saves the deadline in local storage and sends it to a [local Node.js server](simulator.mjs).
2. The Mac launches a debug build of [TimerClip](Clip/TimerClip.swift) with the deadline in a launch argument. This step simulates opening an App Clip link.
3. TimerClip asks ActivityKit to start a Live Activity. The [widget](Widget/TimerWidget.swift) uses the same deadline, so time spent launching the clip counts toward the rest interval.

To explore the native side, use Xcode and XcodeGen on macOS. Run `xcodegen generate --spec project.yml`, open `LiveBridge.xcodeproj`, and run the TimerClip target on an iPhone simulator with iOS 17.2 or later. You can start a 15-minute timer directly in the clip.

For the full simulator demo, keep the debug clip installed and run `node simulator.mjs /path/to/agent-device` with an executable bound to that simulator. Open [127.0.0.1:41783](http://127.0.0.1:41783) on the Mac and start a timer.

## Can a push start the Live Activity?

The [manual GitHub Actions workflow](.github/workflows/push-to-start.yml) checks whether an App Clip and a regular iOS app receive an ActivityKit push-to-start token. It only reports token presence.

In the [December 12 simulator run](https://github.com/lyaskovskii/pwa-live-activities/actions/runs/49019243046), APNs registration was still pending after 60 seconds in both targets. Neither received a token. Since the regular app also failed, the result tells us little about App Clip support.

The next step is to repeat the comparison on a physical iPhone and confirm that the regular app receives a token.
