# Last Seen: Antigravity Build Guide

Don't ask for the whole game in one prompt. Paste these prompts **one at a time**, in order. Test on a phone or emulator after each one before moving on.

## Setup

1. Install Flutter and Android Studio. Run `flutter doctor` until the Android items pass.
2. Create an empty folder named `last_seen` and open it in Antigravity.
3. Make a `docs` folder inside it and put `GAME_SPEC.md` there.
4. Paste Prompt 0.

**If something breaks,** paste the exact error and say: *"Find the cause first, explain it in simple words, then fix only that."*

**After each working step,** ask: *"Commit this to git with a clear message."* You can then go back if a later step goes wrong.

---

## Prompt 0: Project rules

```
Read docs/GAME_SPEC.md completely. Then create an AGENTS.md file in the project root containing these rules:

- docs/GAME_SPEC.md is the source of truth. Read the relevant sections before each task.
- Do not change story facts, names, dates or puzzle answers.
- Keep all story text in assets/story/ as JSON, never in Dart code.
- Build only what the current task asks for.
- Ask before adding a package that is not listed in the spec.
- Run flutter analyze and flutter test before saying a task is done. Report real results.
- Do not copy the design of any real chat app or phone.
- Never request Android runtime permissions.
- The text typed on the final screen must never be saved, logged or sent.

Do not write any game code yet. Reply with a short summary of the game and list anything in the spec that is unclear.
```

## Prompt 1: Project and phone shell

```
Create the Flutter project in this folder using the structure in section 7.1. Build the theme from section 6 and the Pebble OS phone shell: lock screen with an in-game clock, home screen with the six apps from section 3, and navigation with working back gestures. Each app can be an empty screen for now. Set portrait only, edge to edge, targetSdk 36 or higher. Run it on the emulator and fix any layout problem.
```
**Check:** You can unlock the phone, open every app and go back.

## Prompt 2: Story engine

```
Build the story engine from sections 7.2 and 7.3: data models, story runner, conditions, effects, honesty, flags, ripples and autosave. It must have no UI code. Write unit tests for each condition and effect, timed choices running out, and resuming from a save in the middle of a conversation. Also write a validator test that loads every file in assets/story/ and fails on missing nodes, dead ends or unknown item IDs.
```
**Check:** All tests pass.

## Prompt 3: The chat app

```
Build the Loop chat app from section 3 and connect it to the story engine. Include the chat list, message bubbles, date headers, typing indicator, dot-style message status, reply options, an 8 second timer for timed replies, and "(say nothing)". Tapping the chat skips the typing delay. Use a short test conversation, not the real story. It should feel smooth, quiet and late at night.
```
**Check:** Chatting feels good. Spend extra time here, because this is most of the game.

## Prompt 4: Gallery, Recorder, Tunes, Notes and Settings

```
Build the other apps from section 3, driven by items.json and the engine state. Include the ripple effect from section 3.2, empty frames for lost items, voice notes with captions that work without an audio file, and the accessibility options from section 7.5. Use placeholder images that show the asset ID.
```
**Check:** A test ripple makes one item appear and another disappear.

## Prompt 5: Puzzles

```
Build four reusable puzzle types: 4-digit passcode, audio clip ordering, word fragment ordering and photo ordering. Follow the hint and skip rules in section 3.2. Each puzzle reads its content from JSON. Add tests for right answers, wrong answers, hints and skipping.
```
**Check:** Each puzzle can be solved, hinted and skipped.

## Prompt 6: Chapter 1

```
Write assets/story/ch1.json using the full Chapter 1 script in section 4. Use the scripted lines exactly. Include the opening, all branches, key choice K1, the ripple, the 0217 puzzle, clues 1 and 2 from section 2.5, and the date reveal ending. Then run the validator and play through every branch.
```
**Check:** Give it to 3 to 5 friends and don't explain anything. Ask, "Do you want to know what happens next?" **If they say no, fix this chapter before building more.**

## Prompt 7: Chapters 2 to 6

Run this **once per chapter**, changing the number.

```
Write assets/story/ch[NUMBER].json from the Chapter [NUMBER] section of the spec. Use every scripted line exactly. Add connecting chat so the chapter lasts 15 to 20 minutes, following all the writing rules in section 5. Include the puzzle, key choice, ripple and any clue from section 2.5 that belongs here. Before writing the JSON, show me the new dialogue you want to add so I can approve it.
```
**Check:** Read the new lines aloud. Change anything a real friend wouldn't text.

## Prompt 8: Endings

```
Build the final screen and all four endings from Chapter 6: hold to unblock for 3 seconds, the empty text box using the real keyboard, and the three actions. Keep the typed text in memory only. Write tests that reach all four endings and all three fight variants in Chapter 5.
```
**Check:** Play each ending yourself.

## Prompt 9: Purchase

```
Add the one-time purchase from section 7.4 using in_app_purchase. Chapter 1 is free. Show the unlock screen after Chapter 1. Handle success, cancel, pending, restore and offline use. Then give me step-by-step instructions for creating the product in Play Console and testing it with a licence tester, without being charged.
```
**Check:** A test purchase unlocks Chapter 2 and survives a reinstall.

## Prompt 10: Release check

```
Go through every item in section 9 and test it. Give me a table with each item, pass or fail, and how you checked it. Fix the failures. Then explain how to create my own signing key and build a release app bundle. Do not put the key or its passwords in the project or in git.
```

## Prompt 11: Play Store page

```
Write the Play Store listing: a title of up to 30 characters, a short description of up to 80 characters, and a full description. Do not reveal the twist. Suggest 6 screenshots with captions. Draft a simple privacy policy that matches what the code really does, and list the answers I should consider for the Data safety and content rating forms.
```

---

## Before you publish

- **Name:** search "Last Seen" on the Play Store and check trademarks first. The phrase is common, so you may need a more distinctive name, such as "2:17" or "Last Seen: 2:17 AM".
- **Android version:** new apps must target Android 16 (API level 36) or higher.
- **Testers:** personal developer accounts created after 13 November 2023 need at least 12 testers, opted in to a closed test for 14 days in a row, before applying to publish. Start finding them while you build Chapter 3.
- **Art and voices:** the agent uses placeholders. You need about 20 illustrations and 8 short voice clips. Get written permission from anyone who draws or records for you.
- **Launch hook:** *"Your best friend stopped replying a year ago. Tonight, she's typing..."* Never show the Blocked folder in a trailer.

Rules checked on 23 December 2026:
- https://support.google.com/googleplay/android-developer/answer/11926878
- https://support.google.com/googleplay/android-developer/answer/14151465
- https://antigravity.google/docs/rules.md
