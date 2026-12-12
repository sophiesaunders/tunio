# Tunio

Tunio is a simple audio tuner that works with any instrument (I've tried on flute, voice, guitar, and ukulele so far), on both macOS and iOS. 

This project is certainly still a work in progress, so stay tuned for more upcoming changes. 

## Features

- **Tuning dial:** a flat-to-sharp arc covering ±50 cents, with green (within 10 cents), yellow (within 25) and red zones. A needle shows how far off you are, and the big note name and octave sit in the middle.
- **Readouts:** the detected frequency in Hz and how many cents off you are.
- **Staff:** the note drawn on a staff in treble or bass clef. The clef switches automatically, with an overlap around middle C so it doesn't flicker; very high or low notes are shown with 8va/8vb.
- **♭ / ♯ toggle:** choose whether notes are spelled with flats or sharps (tap the note to flip it too).
- **Live waveform:** an oscilloscope-style view of the microphone signal, zoomed to about three cycles of the detected note.
- **Mac and iPhone:** one column in a tall window, two columns in a wide one (Mac, or landscape).

## What this project utilizes

- AudioKit: https://github.com/AudioKit/AudioKit
- AudioKit CookBook: https://github.com/AudioKit/Cookbook (see the Tuner mini-app)
- AVFoundation: https://developer.apple.com/av-foundation/
- SwiftUI: https://developer.apple.com/documentation/swiftui
- Xcode: Version 27.2 (27.0 can't build AudioKit for macOS)
- Minimum OS: iOS 17, macOS 14
- Swift: Version 5

## Fonts

- Gentium Plus (SIL International), for note names. SIL Open Font License 1.1, see `Tunio/GentiumPlus-OFL.txt`.
- Noto Music (Google), for clefs and accidentals on the staff. SIL Open Font License 1.1, see `Tunio/NotoMusic-OFL.txt`.

## Things I've learned along the way

1. Nothing is guaranteed to work on both macOS and iOS, and most tuner apps are iOS only. Any framework starting with "UI" is likely iOS only. AVAudioSession is also iOS only.
2. To get microphone input working (project-settings-wise): a) Add "NSMicrophoneUsageDescription" to the info.plist (or, if you're using a newer Xcode version that doesn't give you an info.plist, go into the project -> target -> "Info" tab and then the Custom Target Properties. It needs to contain a string that explains to the user why you need their microphone. b) Go into project -> target -> "Signing & Capabilities" tab -> App Sandbox -> Check the "Audio Input" box.
3. To add an item to the "Info" tab (that replaces the physical info.plist), just right click on the existing list and then do "Add Row".
4. To add a package dependency, go to File -> Add Package Dependencies, then click the "+" on the bottom left, and provide the link to the package index. Once loaded, you'll see a list of packages you can choose between, then select one and click "Add Package".
5. SOUND MIGHT JUST NOT WORK EVER ON THE SIMULATOR. Others are having this problem too with iOS 17+, the app is working on my actual phone but not the iOS simulator.
6. SwiftUI is the newer, swift-ier version of UIKit. A lot of tutorials are for UIKit which are only partially relevant.
7. If AudioKit fails to build for macOS with lots of "'auAudioUnit' is only available in macOS 13.0 or newer" errors, it's an Xcode problem, not your code: AudioKit still declares macOS 11 support, and Xcode 27.0 rejects that. Update Xcode (27.2 works), then do File -> Packages -> Reset Package Caches.

## To Do List

### Short-term: Tuner
- Bug: iOS sound input freezes after sitting in background.
- Reset the display (note, octave, Hz, cents, staff, needle) back to its starting "listening" state after a period of silence or only quiet sounds, instead of showing the last note forever.
- Re-test after the redesign: flute, guitar, voice, background noise (only picked up above a reasonable volume), and a tone generator across many octaves to check precision.

### Long-term: Brainstorm
- Add a sustained note mode (user selects the note, the app plays a tone).
- Add a metronome mode (user selects bpm and optionally number of beats per measure).
- Add walkthrough mode for string instruments (guitar, ukulele) where it walks you through tuning each string in order and goes to the next once each one is in-tune.
- Add unit tests.
- Post on the App Store:
  - Write a privacy policy (audio is processed on-device and never stored or sent anywhere).
  - Validate the layout on many screen sizes: small and large iPhones, iPad, landscape, and Mac windows of different shapes.

## Current UI

<p>
	<img src="Tunio/Images/tunio-listening.png" alt="Tunio waiting for a note" style="height: 500px;"/>
	<img src="Tunio/Images/tunio-in-tune.png" alt="Tunio showing A4 in tune" style="height: 500px;"/>
	<img src="Tunio/Images/tunio-sharp.png" alt="Tunio showing B flat 4, a little sharp" style="height: 500px;"/>
</p>

On a wide window (macOS), the layout switches to two columns:

<img src="Tunio/Images/tunio-mac.png" alt="Tunio on macOS in a wide window, showing G sharp 5 in tune" style="width: 800px;"/>
