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

## Current status

The project is at an early stage. This is the first milestone of the proof of
concept: a Flutter app that opens the webcam, reads the face with the MediaPipe
Face Landmarker and shows the live value of each expression.

- It **does not recognize signals, scan letters or speak yet**. The numbers on
  the screen will be used to choose the thresholds for SIM (yes), NÃO (no) and
  TALVEZ (maybe).
- This milestone targets Windows x64. The app **has not been tested on Windows
  or with a webcam yet**; so far it has only been built and tested on Linux.
- The interface is only available in Portuguese.

## Privacy

Images are processed on the computer itself: the app does not record them or send
them over the internet.

Google's MediaPipe library sends usage metrics to Google when there is an
internet connection: the task used, response times, counts and system versions,
never the images. The package has no option to turn this off. Recognition works
without internet access. Details in
[Privacy and licenses](https://github.com/google/flutter-mediapipe/blob/main/doc/privacy_and_licenses.md).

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

## What to test

1. With your face at rest, click **Zerar picos** (reset peaks) and wait about 10
   seconds. Write down the "Maior valor" (highest value) of the four cards: this
   is the noise at rest.
2. Reset and make each expression three times. Write down the values.
3. Reset, then talk, laugh and move your head for one minute. The values that
   rise here are the future false positives.
4. Close only your left eye. "Olho esq. fechado" (left eye closed) should rise
   more than the right one.
5. Also write down the readings per second ("leituras/s") and the delay
   ("atraso").

## Structure

- `docs/`: documentation, in Portuguese and English.
- `app/`: the Flutter application. `flutter` commands are run inside this folder.
  - `lib/nucleo/` (core): pure Dart, with no camera or screen.
  - `lib/casca/` (shell): webcam and MediaPipe.
  - `lib/tela/` (screen): interface.
  - `test/`: automated tests, run with `flutter test`.
  - `assets/`: face recognition model.
  - `windows/` and `linux/`: build files for each platform.

The code uses Portuguese names.

The versions of `mediapipe_vision`, `camera` and `camera_desktop` are pinned in
`app/pubspec.yaml` because these packages change often.

## Documentation

Brazilian Portuguese is the main language of the documentation. Each document
has an English translation, and both versions are updated together.

- [Project brainstorm](docs/brainstorm.en.md): vision, architecture, platforms,
  roadmap, interface ideas and research on existing solutions.

## License

[Apache 2.0](LICENSE).

The `face_landmarker` model, included in `app/assets/mediapipe/`, is from Google and
is also under the Apache 2.0 license, according to the MediaPipe documentation.
