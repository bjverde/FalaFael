# FalaFael brainstorm

[Português (Brasil)](brainstorm.md) | **English**

> This document is the English translation of the original in Brazilian
> Portuguese, [brainstorm.md](brainstorm.md). If the two differ, the Portuguese
> version prevails.

This is the project's initial document. It gathers the vision, the architecture,
the research and the ideas that are still open. It is a living document that
changes as the project moves forward. Not everything here exists in the app yet;
the current status is in the [README](../README.en.md).

- **Version:** 0.8 (2026-12-24)
- **Owner:** Reinaldo ([@bjverde](https://github.com/bjverde))

| Version | Changes |
|---|---|
| 0.8 | First version published in the repository. License decided; package details, privacy and proof of concept status updated |
| 0.7 | Research on existing solutions and what to reuse from them (section 11) |
| 0.6 | Listening to the conversation partner, with microphone options (section 7.5) |
| 0.5 | Concept video prompt (section 9) and license discussion (section 10) |
| 0.4 | Vertical orientation on phones, layout principle and visual prototypes (sections 8.5 to 8.7) |
| 0.3 | Initial interface, activate and deactivate command, dark and green theme (section 8) |
| 0.2 | Technical risks (section 4), Android 9 as the minimum, proof of concept set for Windows |

## 1. Context

FalaFael is for people who do not vocalize and do not have fine motor control of
their hands. One way to communicate in this situation is spoken letter scanning:

- An interpreter says the letters in sequence.
- The person makes a "yes" facial expression when the right letter comes up.
- Other expressions can work as shortcuts to a group of letters.

This method depends on an interpreter who knows the person's expressions, which
limits who they can talk with.

## 2. Goal

Create a system that uses the camera to recognize the user's facial expressions,
runs the letter scanning by itself, builds words and sentences and speaks them
aloud, so that the user can talk with anyone without depending on an interpreter.

## 3. Defined architecture

### 3.1 Technology

- **Framework:** Flutter (Dart language), chosen because it produces the same
  application for Android, iPhone, Windows and Linux from a single codebase.
- **Face recognition:** Google MediaPipe Face Landmarker, through Google's
  official Flutter package, `mediapipe_vision`.
  - It detects 478 3D points on the face and 52 "blendshapes" (expression scores,
    such as mouth opening and eyebrow movement), enabled with the option
    `outputFaceBlendshapes: true`.
  - Processing is local, on the device itself, and works without internet access.
    The model ships inside the app.
- **Camera:** the official `camera` package (Android and iOS) and the community
  package `camera_desktop` (Windows, Linux and macOS).
- **Text to speech:** each platform's native feature.
- **Internet (optional):** only as support, for example an AI to predict words and
  suggest replies.

### 3.2 Separation into layers

The project is split into two parts, so that changing platforms is cheap:

- **Core (the "brain"), in pure Dart, with no platform dependency:**
  - Scanning state machine.
  - Interpretation of the signals (yes, no, maybe etc.).
  - Building of letters, words and sentences.
  - Word prediction.
- **Shell (platform adapters):**
  - Camera and face recognition.
  - Screen.
  - Voice (text to speech).
  - Microphone (future phase).

The core only receives "events" that have already been interpreted (e.g. `YES
detected with confidence 0.92`), without knowing where they came from. This also
makes it possible to test the core with a keyboard, without a camera.

### 3.3 Target platforms

| Platform | Role | Notes |
|---|---|---|
| Windows x64 | Proof of concept and development | MediaPipe runs on the CPU only |
| Linux x64 | Development and fixed equipment | Requires `libegl1` and `libgles2` (MediaPipe) and the GStreamer development libraries (camera) |
| Android | Portable use | Minimum through Flutter: **Android 9 (API 28)**. On 32-bit devices, vision tasks run on the CPU. The emulator only uses the CPU; for the camera, use a real device |
| iPhone | Portable use | iOS 15 or later. Building requires a Mac or a cloud service (e.g. Codemagic). Distribution requires an Apple Developer account (US$ 99/year); testing on your own device works with a free account |
| Mini PC with Linux and a battery | Fixed equipment on the wheelchair | E.g. a mini PC with an Intel N100 processor. Decision postponed |
| Phone and power bank | Alternative to the fixed equipment | Can stay locked to the app and offline, so that updates do not get in the way |

The Raspberry Pi has been ruled out for now: there are more powerful Linux mini
PCs that play the same role.

## 4. Technical risks

Research from 2026-11-30, with package versions checked on 2026-12-24.

### 4.1 MediaPipe Face Landmarker in Flutter: solved, with caveats

- The official `mediapipe_vision` package includes the Face Landmarker with
  blendshapes.
- Supported platforms: Android 9 (API 28) or later, iOS 15 or later, macOS 14 on
  Apple Silicon, Linux x64, Windows x64 and the Web.
- Windows: tasks run on the CPU only.
- Linux: the library loads EGL and OpenGL ES even when using the CPU. Install them
  with `sudo apt-get install libegl1 libgles2`.
- It requires Flutter 3.44 or later. The project uses 3.50.4.

Caveats:

- The package is new and changes fast: it went from version 0.1.3 to 0.7.0 between
  the research and 2026-12-24. For this reason the version is pinned in the
  project.
- **Older devices:** the Android minimum is 9, not 7 as in native MediaPipe.
- **Usage metrics:** the library sends metrics to Google when there is an internet
  connection, never the images, and the package has no way to turn this off. See
  section 7.7.

Fallback: the community package `mediapipe_face_mesh` also provides blendshapes.
In version 3.6.0, it declares support for Android, iOS, macOS, Windows and Linux.

### 4.2 Camera in Flutter for desktop: solved, with caveats

- The official `camera` package offers continuous frame reading
  (`startImageStream`) only on Android and iOS. The official `camera_windows` does
  not offer this feature.
- The community package `camera_desktop` solves this: it uses Media Foundation on
  Windows, GStreamer and V4L2 on Linux and AVFoundation on macOS, implements the
  standard interface of the `camera` package and delivers frames in BGRA. Its
  license is MIT.
- Linux: requires `libgstreamer1.0-dev` and `libgstreamer-plugins-base1.0-dev`.

**Mirroring:** left and right blendshapes refer to the face of the person being
filmed, and a mirrored image swaps those values. Since version 3.0.0,
`camera_desktop` mirrors the frames by default on every platform, including
Windows. The app uses `CameraDesktopSettings(mirror: false)` and mirrors only the
displayed image.

**To be checked:** the flutter_zxing project reported that, on Linux, the
`camera_desktop` camera failed to start above the low resolution (issue
camera_desktop#8). For detecting expressions, a low resolution tends to be enough.

### 4.3 Performance on older devices: pending

Google does not publish a minimum amount of RAM or a minimum processor. Test on
the available devices, with Android 9 or later, using the gallery or the examples
in the flutter-mediapipe repository.

### 4.4 Voice on Linux: pending

The packages `flutter_tts` 4.2.5 (text to speech) and `speech_to_text` 7.5.0
(speech recognition) do not declare Linux support. This does not affect the proof
of concept, but it matters when considering a Linux mini PC as the fixed
equipment.

## 5. Proof of concept (first delivery)

- **Platform:** a Windows x64 PC with a webcam. Linux is left for a second round.
- **Packages:** `mediapipe_vision`, `camera` and `camera_desktop`.
- **First technical milestone:** a Flutter app that opens the webcam, sends the
  frames to the Face Landmarker and shows the blendshape values on the screen in
  real time.
- **Test face:** the developer's own.
- **Goal:** reliably recognize a small vocabulary of facial signals.

**Status on 2026-12-24:** the requirements below are written. They still have to be
tested on Windows with a webcam. The next steps are in the
[roadmap](roteiro.en.md).

### 5.1 Initial vocabulary

| Signal | Suggested expression for the proof of concept |
|---|---|
| SIM (yes) | Raise the eyebrows |
| NÃO (no) | Frown or keep the eyes closed for a while |
| TALVEZ (maybe) | Open the mouth |
| Fourth signal (to be defined) | Suggestion: PAUSE or CANCEL, with another distinct expression |

The proof of concept expressions are provisional. In real use, each signal will be
linked to the expressions the person already uses.

**Point of attention:** in one test photo of someone smiling, "frown" scored 76 out
of 100. It is a single photo, but it suggests that laughing may trigger a false NO.
That is why the app also measures "close the eyes", for comparison.

### 5.2 Proof of concept requirements

- Read the webcam in real time and extract the blendshapes.
- Show the values of the relevant expressions on the screen (debug panel).
- Detect each signal by threshold and minimum hold time (e.g. eyebrow above X for
  more than Y milliseconds), to avoid accidental triggers.
- Do a simple calibration: record the values of the face at rest and of each
  expression a few times, to adjust the thresholds.
- Show and speak the recognized signal ("sim", "não", "talvez").
- Log each detection, to measure hits and false positives.

### 5.3 Proof of concept success criteria

- The four signals recognized with a good hit rate in test sessions.
- Few false positives when talking, laughing or moving the head normally.
- Latency low enough to feel immediate.

Numeric targets will be set after the first tests.

## 6. Roadmap

1. **Signal proof of concept on Windows** (section 5).
2. **Letter scanning** with the YES signal, speaking the letters aloud.
3. **Calibration per person**, with help from those who already understand the
   user's expressions, since they are not always standard gestures.
4. **Acceleration features** (section 7).
5. **Port to phones** (Android first) and test on older devices.
6. **Fixed equipment** on the wheelchair (mini PC or phone with a power bank).

## 7. Desired software features

### 7.1 Smarter scanning

- Letters in order of frequency in Portuguese (A, E, O, S, R...) instead of A to Z.
- A grid of rows and columns: first choose the row, then the letter.
- Adjustable scanning speed.

### 7.2 Personal shortcuts

- Configurable expressions that jump straight to a group of letters, building on
  shortcuts the person may already know.

### 7.3 Word completion

- After two or three letters, suggest words.
- Learn the user's vocabulary over time: names of people, places, favorite
  subjects.

### 7.4 Ready-made phrases

- A quick menu at the start, with phrases such as "yes", "no", "I'm thirsty", "call
  someone for me", "I'm uncomfortable".
- A list that the user and the people close to them can edit.

### 7.5 Listening to the conversation partner and context-aware AI

**Goal:** speed up replies. The device listens to what the conversation partner
says, transcribes it and suggests likely replies. The user only picks one with the
"yes" signal or corrects it, without having to spell.

Example: someone asks "do you want water or juice?". The options "water" and
"juice" appear on the screen, and the scanning goes through them.

**Microphone setting:**

| Option | Behavior |
|---|---|
| Off | The app never uses the microphone |
| Along with activation (**proposed default**) | The microphone listens only while the app is active. It turns off when the user deactivates the app or when the app goes back to sleep by itself |
| Always on | Listens all the time, for maximum agility, using more battery |

**Requirements:**

- **Visible notice:** when the microphone is listening, a clearly visible icon on
  the screen, for the user and for those nearby.
- **Control by face:** the user must be able to change the microphone option with
  expressions, without depending on someone else.
- **Privacy:** transcription on the device itself, without sending audio over the
  internet. Do not record the audio; keep at most the text of the current
  conversation.
- **AI to suggest replies:** optional. The system must work without it, using only
  the transcription and the ready-made phrases.

**Why it should not be always on by default:** the privacy of the user and of those
nearby, and battery use on mobile equipment.

**Pending:**

- Confirm support for offline speech recognition in Portuguese on Android, iOS,
  Windows and Linux, and which Flutter package to use (see section 4.4).
- Validate with users which option should be the default.

### 7.6 Control and errors

- Expressions to delete, pause and cancel.
- Protection against false positives (laughter, speech, involuntary movements).
- Confirmation before speaking long sentences, if the user wants it.

### 7.7 General requirements

- Offline operation by default.
- A screen with large letters and high contrast, visible to the user and to the
  conversation partner.
- A clear voice, loud enough for noisy places.
- Separate profiles per person, each with its own calibration.
- Privacy: camera images processed only on the device, without recording, unless
  authorized for calibration.
- Transparency about the usage metrics MediaPipe sends to Google, with the user's
  consent where the law requires it.

## 8. Initial interface (ideas, still open)

The interface texts are in Portuguese; their meaning is given in parentheses.

### 8.1 Assumptions

- The main interaction is through the face, not through touch.
- The app stays on all the time, on standby, and only starts "listening" to
  expressions after it is activated.

### 8.2 Activate and deactivate command

This is the first command of the interface, the basis for everything else.

- **A gesture that is hard to make by accident.** With the app on all day, the
  person will laugh, eat and talk with others in front of the camera. The activation
  command cannot be a common expression. Options:
  - Hold an expression for one or two seconds.
  - Make a sequence, for example the "yes" signal twice in a row.
- **Clear notice.** On activation, the app plays a sound and changes the screen
  noticeably, with a strong color, so that everyone knows it is listening. On
  deactivation, a different sound.
- **Automatic sleep.** After some time without use (to be defined), the app goes
  back to sleep. This also saves battery.
- **Pending:** find out with users which expressions can be held for a few seconds
  without getting tired.

### 8.3 Layout

- **Main area:** the camera image with the user's face, as in a video call. It helps
  the user stay in frame and the conversation partner follow along.
- **Side and bottom:** buttons and other information. The content is still open.
  Candidates:
  - The current letter or group of letters in the scanning, highlighted.
  - The text being built.
  - Word suggestions and ready-made phrases.
  - An indicator of the recognized signal (yes, no, maybe).
- **Large buttons that do not require precision.** The few buttons that exist
  (settings, emergency, reactivate) must be huge and well spaced, so they can be
  touched with any part of the body or with a pointer. They are the fallback for
  when the face is not recognized.

### 8.4 Theme and colors

| State | Look | Suggested colors |
|---|---|---|
| Deactivated (standby) | Dark theme inspired by Dracula | Background `#282A36`, panels `#44475A`, text `#F8F8F2`, details `#6272A4` |
| Activated (listening) | Strong, obvious color, a change noticeable from afar | Dracula's own green, `#50FA7B`, for example on the camera border or on the background of the side areas |

The color codes are from the official Dracula palette and are only a starting
point. The contrast between the green and the text should be tested in bright places
and in sunlight, since the device may be used outdoors.

### 8.5 Screen orientation

- **Phone: vertical (preferred).** The front camera is at the top and centered, so
  when the user looks at the letters the face still points at it. It suits the shape
  of the face and is easier to attach to the wheelchair.
- **PC or mini PC with a monitor: horizontal.**
- Flutter adapts the layout to the screen size, so both versions come from the same
  code.

### 8.6 Layout principle: large face on standby, large letters when activated

- **Standby:** the face fills the screen, so the user can get in frame.
- **Activated:** the face shrinks to a corner (on a phone, at the top, near the
  camera), and the current letter, the scanning and the sentence being built become
  the focus.
- **Face indicator:** always visible, "Rosto detectado" (face detected) or "Rosto
  perdido" (face lost).

### 8.7 Visual prototypes (version 1)

The drawings are in [`docs/imagens/`](imagens/). The content of the screens (the sentence
"QUERO ÁG", the suggestion "água" (water), the buttons "Ajustes" (settings) and
"Apagar" (delete)) is only illustrative.

**[Screen 1: horizontal, standby](imagens/tela-1-horizontal-espera.png)** (960×600)

- Gray screen border (`#44475A`), background `#282A36`.
- Center: large camera image with the user's face.
- Right column: "EM ESPERA" (standby) status with a blue-gray dot, "Ativar"
  (activate) button with a green outline, "Ajustes" and "Emergência" (emergency, red
  `#FF5555`). Buttons at least 96 px high.
- Bottom strip: "Para ativar: [gesto a definir]" (to activate: [gesture to be
  defined]) and an explanation of the gesture.

**[Screen 2: horizontal, activated](imagens/tela-2-horizontal-ativado.png)** (960×600)

- Screen border and camera frame in green `#50FA7B`.
- Camera with the badges "LENDO EXPRESSÕES" (reading expressions) and "Último sinal:
  SIM" (last signal: yes).
- Right column: "OUVINDO" (listening) status with a green background, "Desativar"
  (deactivate), "Apagar", "Emergência".
- Bottom strip: the sentence being built, a word suggestion and the scanning row (A
  E O S R I N), with the current letter in green.
- Note: in this version the letters turned out too small. The vertical version
  already applies the principle in section 8.6, and the horizontal one should be
  redone in the same way.

**[Screen 3: vertical, standby](imagens/tela-3-vertical-espera.png)** (390×844)

- Top: "EM ESPERA" status and "Rosto detectado" indicator.
- Center: the camera image filling almost the whole screen.
- Below: "Para ativar: [gesto a definir]".
- Bottom: a wide "Ativar" button (green outline) and a red "SOS" button.

**[Screen 4: vertical, activated](imagens/tela-4-vertical-ativado.png)** (390×844)

- Green border around the whole screen.
- Top: a thumbnail of the face (near the front camera), "OUVINDO" status in green,
  "Rosto detectado" and "Último sinal".
- Center: a huge current letter in green, with the scanning row just below.
- Below: the sentence being built, with a green cursor, and a word suggestion.
- Bottom: three large buttons side by side, "Desativar", "Apagar" and "SOS".

## 9. Concept video (outreach)

The 10-second [demo video](videos/demonstracao-conceitual.mp4), in Portuguese, was generated by
artificial intelligence, with fictional characters.

### 9.1 Tool

Information from 2026-11-30:

- Google Flow, **Omni Flash 1.2** model: videos of 3 to 15 seconds with a Google AI
  subscription (Plus, Pro or Ultra) and of 3 to 10 seconds without one.
- Veo 3.1 (Lite, Fast, Quality), also available in Flow, with a maximum of 8
  seconds.
- **Nano Banana** generates images, not videos. In Flow, it is used to create frames
  and "ingredients" that later become the basis for the video.

### 9.2 How to use the prototype screens

1. Export the vertical screens, standby and activated, as images.
2. Send both images to Flow as references, along with the prompt.
3. If the limit is 10 seconds (no subscription), remove the part where the app is
   activated.

### 9.3 Style

Realistic mini-documentary: soft natural light, handheld camera, blurred background,
no dramatic soundtrack, a dignified and respectful portrayal, without pity. The
prompt is in English; the speech and the on-screen texts are in Portuguese.

### 9.4 Prompt template (15 seconds)

```text
A warm, realistic 15-second mini-documentary, natural soft daylight, handheld
camera, shallow depth of field, calm and hopeful tone, no dramatic music.
Dignified, respectful portrayal, no pity.

Characters: an adult in a power wheelchair who does not speak and has limited
hand coordination, but is expressive and confident; and a conversation partner,
relaxed and kind. Living room setting.

Device: a smartphone mounted vertically on an articulated arm on the wheelchair,
screen facing the user, front camera at eye level.

Use the two attached images as the exact phone screen design.

First, close-up of the phone showing the standby screen from the first image:
dark purple-gray interface, the user's face filling the screen, the label
"EM ESPERA". The user holds a facial expression for two seconds; a soft chime
plays and the screen changes to the active screen from the second image: bright
green border, small thumbnail of the face at the top next to a green "OUVINDO"
badge, one huge green letter in the center, a row of letters below it, the
sentence being built, and three large buttons at the bottom ("Desativar",
"Apagar", "SOS").

Then, over-the-shoulder shot: the huge letter changes every second. The user
raises their eyebrows at the right moment, the letter is selected, and the
sentence "QUERO ÁGUA" builds up on screen.

The phone speaks aloud in a clear Brazilian Portuguese voice: "Quero água, por
favor."

Final shot: wide view of both people; the conversation partner smiles and hands
over a glass of water with a straw. On-screen text in Portuguese at the end:
"Cada expressão, uma palavra."
```

**Caution:** the video may portray disability in a stereotyped way. Before publishing
it, check with people with disabilities whether they feel well represented.

## 10. License

**Decided:** the project uses [Apache 2.0](../LICENSE), so that companies can also
adopt and commercialize it in the future. It includes protection against patent
issues and is the same license as MediaPipe.

Alternatives considered (this is not legal advice):

- **GPLv3:** whoever modifies and distributes the code must open it, which ensures
  that improvements remain free.
- **Dual licensing:** code under GPLv3 for everyone and a separate commercial license
  for those who want to close it. It requires the author to hold the rights to all
  the code, including that of contributors.

Dependencies and third-party code:

- MediaPipe (Apache 2.0), Flutter (BSD) and `camera_desktop` (MIT) are permissive and
  compatible with this choice.
- Apache 2.0 obligations when reusing code: keep license notices and credits, include
  the NOTICE file when there is one and state the changes made.
- Do not copy GPL or AGPL code into the project.

## 11. Existing solutions (research from 2026-11-30)

Goal: find out what already exists and what can be reused in the project.

Conclusion: none of the solutions researched recognizes **each person's own
expressions**. There are solutions with standard gestures, which can be tested today,
and open-source code that can be studied.

### 11.1 Overview

| Solution | License | Platform | Technology | Status | What it does |
|---|---|---|---|---|---|
| Camera Switches + Switch Access (Google) | Proprietary, free of charge | Android | Closed | Active, included in Android | Face gestures become "next / select / previous" in a scanning sequence |
| Look to Speak (Google) | Proprietary, free of charge | Android 9+ | Closed | Available | Looking left or right chooses ready-made phrases and speaks them. Supports Portuguese |
| Project Activate (Google) | Proprietary, free of charge | Android | Closed | Available | A gesture speaks a ready-made phrase, sends a message or makes a call. **English only** |
| Project Gameface (Google) | **Apache 2.0** | Windows and Android | MediaPipe Face Landmarker + blendshapes | **Archived** | Controls the cursor with the head and expressions |
| AsTeRICS Grid | **AGPL-3.0** | Browser (Windows, Linux, Android, iOS) | JavaScript, Vue.js | **Active** | Alternative communication: scanning, word prediction, voice |
| ACAT (Intel) | **Apache 2.0** | Windows 10/11 | C#, .NET Framework 4.8.1 | **Active** | System used by Stephen Hawking: scanning, prediction, webcam sensor |

### 11.2 Details of each one

**Camera Switches + Switch Access**

- Gestures: open the mouth, smile, raise the eyebrows, look left, right or up.
- Settings: gesture size and hold time, per gesture.
- Limitation: the gestures are fixed. It does not work for those who use another
  expression.
- Use in the project: **immediate test with users**, without programming.

**Look to Speak**

- Uses the gaze, not expressions. The choice is between two columns of phrases. Good
  for quick conversations, not for spelling.

**Project Activate**

- Ruled out for now: English only.

**Project Gameface** (checked in the source code)

- Last commit on the main branch on 2024-05-15; last published version v0.3.33;
  repository archived on 2025-09-05. **It never reached version 1.0.**
- Windows: Python, about 5,700 lines. Dependencies: `mediapipe 0.9.3.0`,
  `opencv-contrib-python`, `customtkinter` (interface), `pyautogui` and `pywin32`
  (simulate mouse and keyboard). These are old versions, which may require an older
  Python to run (not tested).
- Android: Java, about 5,900 lines. `com.google.mediapipe:tasks-vision:0.10.8`,
  Android 8.1 or later (minSdk 27). It works as an accessibility service.
- Main logic, simple and the same as planned for the proof of concept:
  - Each gesture is a blendshape with a threshold from 0 to 1.
  - Hold time before triggering (500 ms by default).
  - Smoothing of the values (average of the latest frames), to avoid triggers caused
    by tremors.
  - Separate configuration profiles.
  - A screen to adjust the "gesture size" while watching the live value.
- It already ships with the `face_landmarker_with_blendshapes.task` model.

**AsTeRICS Grid** (checked in the source code)

- Very active: last commit on 2026-11-24.
- Technology: JavaScript, Vue.js, PouchDB (offline data) and the `predictionary`
  library (word prediction).
- It already has a Brazilian Portuguese translation.
- Input modes already implemented, each in its own file: scanning (`scanning.js`),
  sequential, directional, Huffman (selection by short codes), hover and click.
- It does not recognize faces: it receives commands from switches or the keyboard.

**ACAT** (checked in the source code)

- Active: last commit on 2026-11-08, being modernized.
- Technology: C#, .NET Framework 4.8.1 (some parts in .NET 8), Windows only.
- Webcam sensor with two gestures, cheek twitch and eyebrow raise, with adjustable
  sensitivity and hold time and an automatic calibration screen. It uses its own
  library based on OpenCV.
- Mature scanning and word prediction.
- Portuguese support not confirmed.

### 11.3 What to reuse in the project

**1st, Project Gameface: reference for recognition**

- It uses the same technology as the project (MediaPipe and 52 blendshapes).
- The core is small and easy to understand: threshold, hold time, smoothing and
  profiles.
- Since it is in Python and Java, and the project is in Dart, the idea is to read and
  rewrite it. The Android code in Java is the closest to what Flutter will do.
- Its license is the same as the project's, Apache 2.0. When reusing parts, keep the
  license notice and the credits.
- Being archived is not a problem: what matters is the logic, not the maintenance.
- Files to study first: `Windows/src/controllers/keybinder.py` (triggering by
  threshold and time), `Windows/src/shape_list.py`,
  `Windows/configs/default/cursor.json` (parameters),
  `Android/.../BlendshapeEventTriggerConfig.java` and `FaceLandmarkerHelper.java`.

**2nd, AsTeRICS Grid: reference for communication**

- It has what the project wants after recognition: scanning modes, word prediction with
  learning, ready-made phrases, voice, offline use and Portuguese.
- **Mind the license:** it is AGPL-3.0, incompatible with keeping the project under
  Apache 2.0 if the code is copied. Study the algorithms and rewrite them from
  scratch, without copying code.
- Files to study: `src/js/input/scanning.js`, `sequentialInput.js`,
  `huffmanInput.js`.

**3rd, ACAT: user experience reference**

- The technology is very different (C# and Windows), so reusing code is not worth it.
- The automatic calibration of the webcam sensor and the organization of the scanning
  panels are worth studying.

**Closed solutions (Camera Switches, Look to Speak, Project Activate):** the code
cannot be reused, but they are useful for tests with users.

### 11.4 Suggested next steps

1. **Test with users, without programming:** Camera Switches and Switch Access on
   Android, with a regular keyboard or AsTeRICS Grid open in the browser, to see
   whether the standard gestures work.
   - If they work well, the person already has a solution today, and the project can
     focus on speeding up communication.
   - If they do not work, because the person uses another expression or involuntary
     movements trigger them, this confirms what sets the project apart: calibration
     per person and shortcuts by group of letters.
2. **Study Gameface** before programming the signal recognition, using its threshold,
   time and smoothing logic as a basis.
3. **Hypothesis to test (not verified):** Gameface on Windows turns gestures into keys,
   and AsTeRICS Grid accepts the keyboard as a switch. Together, they could form a
   temporary solution without programming anything.

## 12. Open decisions

- Default microphone option (section 7.5).
- Expression to activate and deactivate.
- Idle time before the app goes back to sleep.
- What goes on the side and at the bottom of the screen.
- Expression and meaning of the fourth signal in the proof of concept.
- Hardware for the fixed equipment.
- Which AI service to use for prediction and suggestions.
- How to label each person's expressions during calibration.

## 13. Sources

Research from 2026-11-30, except where noted.

- [MediaPipe setup guide for Flutter](https://developers.google.com/edge/mediapipe/solutions/setup_flutter) (Google AI Edge)
- [Face Landmarker guide](https://developers.google.com/edge/mediapipe/solutions/vision/face_landmarker) (Google AI Edge)
- [`mediapipe_vision` package](https://pub.dev/packages/mediapipe_vision) (version checked on 2026-12-24)
- [flutter-mediapipe repository](https://github.com/google/flutter-mediapipe), with examples and a gallery
- [flutter-mediapipe privacy and licenses](https://github.com/google/flutter-mediapipe/blob/main/doc/privacy_and_licenses.md) (accessed on 2026-12-24)
- [`camera_desktop` package](https://pub.dev/packages/camera_desktop) (version checked on 2026-12-24)
- [yuv_camera wiki](https://github.com/Anfet/yuv_camera/wiki/Platforms-and-troubleshooting): `startImageStream` limitation in the official package
- [flutter_zxing documentation](https://pub.dev/documentation/flutter_zxing/3.1.0/): report on resolution on Linux and the lack of streaming in `camera_windows`
- [`mediapipe_face_mesh` package](https://pub.dev/packages/mediapipe_face_mesh) (version checked on 2026-12-24)
- [`flutter_tts` package](https://pub.dev/packages/flutter_tts) and [`speech_to_text` package](https://pub.dev/packages/speech_to_text) (versions checked on 2026-12-24)
- [Google Flow models and features](https://support.google.com/flow/answer/16352836)
- [Gemini Omni 1.2 Flash announcement](https://www.androidauthority.com/google-gemini-omni-1-2-flash-announced-3732209/) (Android Authority, 2026-11-05)
- [Gemini API video documentation](https://ai.google.dev/gemini-api/docs/video?hl=en)
- [Camera Switches](https://support.google.com/accessibility/android/answer/11150722?hl=en) (Google)
- [Project Activate](https://support.google.com/accessibility/android/answer/11348365?hl=en) (Google)
- [Accessibility tools on Android](https://blog.google/company-news/outreach-and-initiatives/accessibility/making-android-more-accessible/) (Google Blog)
- [Look to Speak in Portuguese](https://canaltech.com.br/apps/app-do-google-para-pessoas-paralisadas-ganha-suporte-a-portugues-e-16-idiomas-202576/) (Canaltech, in Portuguese)
- [Project Gameface on Android](https://developers.googleblog.com/en/project-gameface-launches-on-android/) (Google Developers Blog)
- [Project Gameface repository](https://github.com/google/project-gameface)
- [AsTeRICS Grid repository](https://github.com/asterics/AsTeRICS-Grid)
- [Intel ACAT](https://intel.com/content/www/us/en/developer/tools/open/acat/overview.html) and [ACAT repository](https://github.com/intel/acat)
