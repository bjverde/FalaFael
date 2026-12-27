# FalaFael roadmap

[Português (Brasil)](roteiro.md) | **English**

> This document is the English translation of the original in Brazilian
> Portuguese, [roteiro.md](roteiro.md). If the two differ, the Portuguese
> version prevails. The issues themselves are written in Portuguese.

The steps to make the app viable, in the order they will be done. Each one has a
GitHub issue with its goal and completion criteria. The status of each step (open
or closed) is the status of its issue. The roadmap comes from the
[project brainstorm](brainstorm.en.md).

## First usable version, on Windows

At the end of this part, a person can activate the app with their face, spell a
sentence, hear it spoken aloud and show it in large letters to whoever is with
them.

| Issue | Step | What it is for |
|---|---|---|
| [#5](https://github.com/bjverde/FalaFael/issues/5) | Build the Windows app with GitHub Actions | Download, extract and open, without installing Flutter or Visual Studio |
| [#6](https://github.com/bjverde/FalaFael/issues/6) | Recognize signals by threshold, dwell time and smoothing | Face values become YES, NO and MAYBE |
| [#7](https://github.com/bjverde/FalaFael/issues/7) | Activate, deactivate and go back to sleep | Expressions are ignored until the app is activated |
| [#8](https://github.com/bjverde/FalaFael/issues/8) | Scan the letters and build the sentence | Spell using only the face, or the keyboard |
| [#9](https://github.com/bjverde/FalaFael/issues/9) | Create the standby and active screens, landscape and portrait | Follows the project's screen mockups |
| [#10](https://github.com/bjverde/FalaFael/issues/10) | Speak aloud and give sound cues | The other person hears the sentence |
| [#11](https://github.com/bjverde/FalaFael/issues/11) | Show the sentence in large letters to the conversation partner | The other person can also read the sentence from a distance |
| [#12](https://github.com/bjverde/FalaFael/issues/12) | Calibrate each person's expressions | Thresholds come from the person's own face |
| [#13](https://github.com/bjverde/FalaFael/issues/13) | Adjust speed, times and thresholds, and store them on the device | Settings survive closing the app |
| [#14](https://github.com/bjverde/FalaFael/issues/14) | Log detections to measure hits and misses | Numbers only, never images |
| [#15](https://github.com/bjverde/FalaFael/issues/15) | Emergency button | Calls people nearby, even in standby |
| [#16](https://github.com/bjverde/FalaFael/issues/16) | Test on Windows with a webcam and set the values | **Needs a person in front of the camera**; confirms whether the app is viable |

## Version 0.2.0, with the outcome of the first test

| Issue | Step | What it is for |
|---|---|---|
| [#31](https://github.com/bjverde/FalaFael/issues/31) | Show the version in the title bar | Know which version is open |
| [#32](https://github.com/bjverde/FalaFael/issues/32) | Use puckering the lips as the default NO | Closing the eyes was too similar to the resting face |
| [#33](https://github.com/bjverde/FalaFael/issues/33) | Menu and settings with the face alone | Change the speed and calibrate without using the hands |
| [#34](https://github.com/bjverde/FalaFael/issues/34) | Step-by-step calibration with fine movements | Clearer, and works with small movements |
| [#35](https://github.com/bjverde/FalaFael/issues/35) | Navigation with a way back and on-screen help | Go back to a letter that has gone by |
| [#38](https://github.com/bjverde/FalaFael/issues/38) | Call for emergency help with the face | Ask for help without using the hands |

## After the first version

The order may change depending on the outcome of issue [#16](https://github.com/bjverde/FalaFael/issues/16).

| Issue | Step | What it is for |
|---|---|---|
| [#17](https://github.com/bjverde/FalaFael/issues/17) | Ready-made sentences | Say common sentences without spelling |
| [#18](https://github.com/bjverde/FalaFael/issues/18) | Suggest words | Complete the word after a few letters |
| [#19](https://github.com/bjverde/FalaFael/issues/19) | Row and column scanning and personal shortcuts | Reach the letter faster |
| [#20](https://github.com/bjverde/FalaFael/issues/20) | Profiles per person | Each person's calibration, settings and sentences |
| [#21](https://github.com/bjverde/FalaFael/issues/21) | Android version | Portable use, in portrait |
| [#22](https://github.com/bjverde/FalaFael/issues/22) | iPhone version | Requires a Mac or a cloud build service |
| [#23](https://github.com/bjverde/FalaFael/issues/23) | Listen to the conversation partner and suggest replies | Transcription on the device itself |
| [#24](https://github.com/bjverde/FalaFael/issues/24) | Fixed device for a wheelchair | Mini PC or phone with a power bank |
| [#36](https://github.com/bjverde/FalaFael/issues/36) | Predict the next letters with an offline dictionary | Most likely letters first, without internet |
| [#39](https://github.com/bjverde/FalaFael/issues/39) | Choose the voice: male, female and pitch | A voice that represents the person, without internet |
| [#40](https://github.com/bjverde/FalaFael/issues/40) | Adjust the voice volume | Turn it up and down in the settings |
| [#44](https://github.com/bjverde/FalaFael/issues/44) | Manual of the basics | Know which movement to use for each item on the screen |
| [#45](https://github.com/bjverde/FalaFael/issues/45) | Use the shortcut for the space | Separate words with a single movement |
| [#46](https://github.com/bjverde/FalaFael/issues/46) | View learned words and forget one or all | Know what the app has learned |
| [#50](https://github.com/bjverde/FalaFael/issues/50) | Replace TALVEZ with VOLTAR, which deletes while the app is active | Fix a letter with a single movement |
| [#51](https://github.com/bjverde/FalaFael/issues/51) | Add ESPAÇO as the fourth command, already on | Separate words without opening the settings |
| [#52](https://github.com/bjverde/FalaFael/issues/52) | Help button with the manual inside the app | Learn to use the app without leaving it or needing internet |
| [#53](https://github.com/bjverde/FalaFael/issues/53) | Choose the criterion for ordering and grouping the letters | Find the letter by the rule that is easiest for the person |
| [#55](https://github.com/bjverde/FalaFael/issues/55) | Add FALAR as a command and choose the movement of each command | Speak right away and adapt the movements to the person |

## How we work

- Every commit mentions the issue number, for example `(#8)`.
- An issue is closed when its code reaches the `main` branch.
- A new step becomes an issue and a line in this document.
