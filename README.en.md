# FalaFael

[Português (Brasil)](README.md) | **English**

> This document is the English translation of the original in Brazilian
> Portuguese, [README.md](README.md). If the two differ, the Portuguese version
> prevails.

🗣️ Open-source app that turns facial expressions into speech using a webcam.

FalaFael is designed for people who do not vocalize and do not have fine motor
control of their hands. The goal is to recognize facial expressions through the
camera, run the letter scanning, build sentences and speak them aloud, so that
the person can talk with anyone without depending on an interpreter.

## Documents

| Document | Contents |
|---|---|
| [Project brainstorm](docs/brainstorm.en.md) | Vision, architecture, platforms, roadmap, interface ideas and research on existing solutions |
| [Roadmap](docs/roteiro.en.md) | Steps to make the app viable, with a link to the issue of each one |
| [Instructions for AI agents](AGENTS.en.md) | Language, documentation, code and security rules that AI agents follow in this repository |

Every new project document is added to this list. Brazilian Portuguese is the main
language; each document has an English translation, and both versions are updated
together.

## Current status

The app now covers the whole path from face to speech, but it **has not been tested
by a person with a webcam yet**. That test is issue
[#16](https://github.com/bjverde/FalaFael/issues/16).

- **Activate:** hold the SIM (yes) expression for 2 seconds. A sound plays and the
  screen turns green. To deactivate, hold the TALVEZ (maybe) one. After 2 minutes
  without use, the app goes back to sleep and keeps the sentence.
- **Spell:** letters go by one at a time, from the most to the least common in
  Portuguese. SIM selects, NÃO (no) deletes and TALVEZ goes back to the start.
  ESPAÇO (space) and FALAR (speak) appear among the letters.
- **Speak:** the sentence is spoken aloud and shown in large letters, so the
  conversation partner can hear and read it.
- **Emergency:** a button sounds an alarm and asks for help until someone stops it.
- **Adjust:** calibration for each person, speed, times and choice of expressions.

The initial expressions are raising the eyebrows (SIM), closing the eyes (NÃO) and
opening the mouth (TALVEZ). The values are provisional.

Known limitations:

- Letters do not have accents or cedillas yet.
- On Linux, the app does not speak.
- The interface is only available in Portuguese.

## Use with the keyboard

Useful for trying the app without a camera.

| Key | What it does |
|---|---|
| Space or Enter | Activates the app; after that, counts as SIM (yes) |
| N or Backspace | NÃO (no) |
| T | TALVEZ (maybe) |
| Esc | Deactivates the app or stops the alarm |

## Privacy

Images are processed on the computer itself: the app does not record them or send
them over the internet.

Settings and the detection log are stored only on the device and contain only
numbers, dates and signal and expression names. The sentence being built is not recorded. The path
of the log is shown under **Ajustes > Medir e testar** (Settings > Measure and test).

Google's MediaPipe library sends usage metrics to Google when there is an
internet connection: the task used, response times, counts and system versions,
never the images. The package has no option to turn this off. Recognition works
without internet access. Details in
[Privacy and licenses](https://github.com/google/flutter-mediapipe/blob/main/doc/privacy_and_licenses.md).

## Download and open on Windows

You do not need to install Flutter or Visual Studio. You do need a GitHub account.

1. Sign in to GitHub and open the
   [app builds](https://github.com/bjverde/FalaFael/actions/workflows/app.yml).
2. Open the most recent build with a green check mark.
3. At the bottom of the page, under **Artifacts**, download
   **FalaFael-windows-x64**.
4. Right-click the downloaded file, choose **Extract All** and open
   `falafael.exe` in the extracted folder. The other files must stay next to it.

The app is not digitally signed yet, so Windows may show a warning. If you
downloaded the file from this page, click **More info** and then **Run anyway**.
Each file is available for up to 90 days.

The next two sections are only for people who will write code.

## Set up Windows (first time only)

1. Install stable Flutter, 3.50.4 or newer:
   https://docs.flutter.dev/get-started/install/windows/desktop
2. Install Visual Studio (not VS Code) with the
   **Desktop development with C++** workload.
3. Turn on Windows Developer Mode, which the plugins require:
   `start ms-settings:developers`
4. Check the setup with `flutter doctor`.

## Run

Download the repository into a folder with a short path, without accents or
spaces (e.g. `C:\dev`), and run in the terminal:

    git clone https://github.com/bjverde/FalaFael.git
    cd FalaFael/app
    flutter run -d windows --release

The first build downloads the packages and the MediaPipe library, so it needs
internet access. Once built, the app works offline. The recognition model is
already included in the project.

If the camera does not open: in Settings > Privacy & security > Camera, allow
desktop apps to access it, and close any other program that is using the webcam.

To build on Linux, install these libraries first:

    sudo apt-get install clang cmake ninja-build libgtk-3-dev libegl1 libgles2 \
      libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev \
      gstreamer1.0-plugins-base gstreamer1.0-plugins-good

## What to test

1. Open **Ajustes > Voz > Testar** (Settings > Voice > Test). If there is no
   Portuguese voice, the app says so; install one in the Windows speech settings.
2. Open **Ajustes > Calibrar** (Calibrate) and follow the instructions. If a card
   turns red, repeat or change the expression.
3. Open **Ajustes > Medir e testar** (Measure and test) and make each expression ten
   times. Count how many were recognized.
4. On the same screen, talk, laugh and move your head for one minute. For every
   signal you did not mean to make, click **Foi sem querer** (it was an accident).
5. Close only your left eye. "Olho esq. fechado" (left eye closed) should rise more
   than the right one.
6. Go back to the main screen, activate the app with your face and write a short
   word.
7. Write down the readings per second ("leituras/s"), the delay ("atraso") and the
   mistakes ("Enganos") in issue
   [#16](https://github.com/bjverde/FalaFael/issues/16). Do not send photos or videos
   of your face.

## Folder structure

```text
FalaFael/
├── README.md            original of this document, in Portuguese
├── README.en.md         this document
├── LICENSE              project license
├── AGENTS.md            instructions for AI agents, in Portuguese (main version)
├── AGENTS.en.md         English translation of the instructions
├── CLAUDE.md            makes Claude Code read AGENTS.md
├── GEMINI.md            makes Gemini read AGENTS.md
├── .gitattributes       line ending and binary file rules
├── .github/workflows/   automated tests and Windows build on GitHub
├── docs/                documentation
│   ├── brainstorm.md    project vision and ideas, in Portuguese (main version)
│   ├── brainstorm.en.md English translation
│   ├── roteiro.md       project roadmap, in Portuguese (main version)
│   └── roteiro.en.md    English translation
└── app/                 the Flutter application
    ├── pubspec.yaml     name, version and packages used by the app
    ├── lib/             app code
    │   ├── main.dart    entry point
    │   ├── nucleo/      (core) app rules in pure Dart, no camera or screen
    │   ├── casca/       (shell) connection to the camera, voice, sounds and files
    │   └── tela/        (screen) interface
    ├── test/            automated tests
    ├── assets/          face recognition model and sound cues
    ├── windows/         build files for Windows
    └── linux/           build files for Linux
```

- **Documentation:** each document in `docs/` has two files, `name.md` in
  Portuguese and `name.en.md` in English.
- **Code:** `nucleo/` does not depend on the camera or the screen, so it can be
  tested on its own and reused on other platforms. The code uses Portuguese names.
- **Commands:** `flutter` commands are run inside `app/`. To run the tests, use
  `flutter test`.

The versions of `mediapipe_vision`, `camera` and `camera_desktop` are pinned in
`app/pubspec.yaml` because these packages change often.

## License

[Apache 2.0](LICENSE).

The `face_landmarker` model, included in `app/assets/mediapipe/`, is from Google and
is also under the Apache 2.0 license, according to the MediaPipe documentation.
