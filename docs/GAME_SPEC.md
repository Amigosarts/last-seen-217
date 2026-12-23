# LAST SEEN: Complete Game Spec

> Single source of truth for the game. The coding agent must read this file before every task and must not invent story facts that contradict it.

---

## 1. The game in one minute

**Hook:** *Your best friend stopped replying a year ago. Tonight, she's typing...*

**Genre:** Interactive story with light puzzles, played entirely on a fictional phone.
**Platform:** Android (Google Play). Portrait, one-handed, offline.
**Audience:** 16 to 25. Emotional, but safe for teens.
**Length:** 6 chapters of 15 to 20 minutes, about 1.5 to 2 hours.
**Earning:** Chapter 1 free. One purchase unlocks Chapters 2 to 6. No ads.

**What the game is about:** We often tell the story of a lost friendship as "they left". This game lets the player believe that, then shows them the messages they never answered.

**Feeling, in order:** curiosity, warmth, hope, dread, guilt, courage.

---

## 2. Story bible

### 2.1 Characters

**Aarav Deshmukh, 19 (the player).** From Nagpur, moved to Bengaluru for a sound design course. Funny by text, avoids hard conversations in person. When ashamed, he goes silent and tells himself the other person left. He is not a villain. He is a scared kid who waited until waiting became a decision.

**Meera Kulkarni, 18 in the past chat, 19 now.** Aarav's best friend since school. Loud, warm, always lowercase, sends five short messages instead of one long one. Jokes when she is hurt. Wants to make radio.

**Kabir, 19.** Mutual friend. Good-natured, bad at secrets.

**Aai (Aarav's mother).** Sends good-morning images and asks whether he has eaten. Still asks about Meera.

**The friendship is platonic.** Never write it as a romance.
**Meera is alive.** Players will suspect she died. Never tease this, and confirm she is well in Chapter 6.

### 2.2 Radio 217

At school, Aarav and Meera recorded a silly radio show on a terrace, for an audience of two. They always recorded at **2:17 AM**, because that was when the power came back during their first recording. Rule: *if one of us texts at 2:17, the other one answers. 2:17 is law.*

### 2.3 What really happened

| Date | Event |
|---|---|
| Oct 2025 | They plan to move to Bengaluru together and apply to the same course. |
| Early Nov 2025 | Aarav gets a seat and secretly pays the deposit. He doesn't tell Meera. |
| 12 to 15 Nov 2025 | Meera texts at 2:17 each night. Aarav reads the messages and does not answer. |
| 14 Nov 2025 | Meera is rejected. She types it out, then deletes it. |
| 16 Nov 2025 | Meera's birthday. Aarav doesn't go. Kabir lets slip about the seat. |
| 17 Nov 2025, 2:17 AM | The fight. Meera: "don't text me again". |
| 17 Nov 2025, 2:41 AM | Aarav **blocks** her. |
| Nov 2025 to Aug 2026 | Meera sends 23 messages. They land in his Blocked folder. He reads all of them and writes 41 replies he never sends. |
| Nov 2026 | Aarav, now in Bengaluru, tells everyone "she stopped replying". The game begins. |

### 2.4 How the time link works

- Each night at 2:17 AM in **November 2026**, messages arrive from Meera in **November 2025**, same calendar date.
- They are the exact messages Aarav ignored the first time. The player is answering what he left on read.
- **One exception:** in Chapter 6 (18 Nov 2026) the last message comes from 17 Nov 2025, 2:43 AM, the gap between the block and Meera's first unanswered message. The date header must show this.
- Meera doesn't know. She thinks this is the ordinary Aarav, finally replying.
- Each key reply causes a **ripple**: something on the 2026 phone appears and something else disappears.
- **The fight always happens.** Its cause changes with the player's choices, but the silence after it was never an accident of time. It was a decision.
- Never explain the cause of the link. No machine, no ghost, no dream.

### 2.5 The twist, and its fair clues

**Twist:** Meera never stopped replying. Aarav blocked her.

Plant all of these clues:
1. **Ch 1:** Meera's contact page has a small grey icon. Tapping it says "Messages limited". Aarav's note: "weird. bug?"
2. **Ch 1:** Aarav's note says "she stopped replying", without a date.
3. **Ch 2:** The Notes app shows "41 hidden notes".
4. **Ch 3:** Aai writes: "Meera called home again. What should I tell her?"
5. **Ch 4:** Settings, Storage lists "Blocked: 23 items".
6. **Ch 5:** After the fight, one line shows "This message is unavailable."

---

## 3. The phone

The fictional phone runs **"Pebble OS"**. All apps, icons and layouts are original. Do not copy the look, names, colours, ticks or sounds of WhatsApp, Instagram, iOS or any real product.

| App | Purpose |
|---|---|
| **Loop** (chat) | Main gameplay. Chats with Meera, Aai and Kabir. |
| **Gallery** | Photos that change with ripples. |
| **Recorder** | Voice notes and Radio 217 episodes. |
| **Tunes** | A shared playlist whose titles change. No real songs or artists. |
| **Notes** | Aarav's thoughts, clues, hidden drafts. |
| **Settings** | Real game options, plus the Storage and Blocked clues. |

**Message status in Loop:** a hollow dot means sent, a filled dot means delivered, and a filled dot with a ring means read.

### 3.1 Core loop

1. Clock turns 2:17. Phone vibrates. Meera is typing.
2. Chat with 2 to 3 reply options at a time.
3. A key choice triggers a ripple.
4. The player explores the phone to see what changed and find clues.
5. A small puzzle unlocks a memory.
6. The chapter ends on a hook.

### 3.2 Systems

**Replies.** Show 2 to 3 short options. The tapped option types itself out, then sends.

**Timed replies.** Used only in marked places, 8 seconds. When time runs out, silence is sent as the answer. A setting turns the timer off.

**Silence.** Some moments offer "(say nothing)". It is a real choice with its own response.

**Honesty (hidden, 0 to 5).** Rises when Aarav tells the truth or asks a real question. Never show a number.

**Ripples.** Screen flickers for 600 ms, one low tone plays, then a toast reads "Something changed." A dot marks the app that changed. Items that are lost leave an empty frame, so the player notices the loss.

**Hints.** After 60 seconds without progress on a puzzle, Notes offers a hint. After three hints, the puzzle can be skipped. No fail states.

### 3.3 Key choices

| ID | Choice | Honesty | Gained | Lost |
|---|---|---|---|---|
| K1 | Admit you never heard Episode 40 | +1 | `photo_terrace_mic` | `photo_bus_stop` |
| K1 | Pretend you loved it | 0 | `tune_liar_playlist` | `note_episode_ideas` |
| K2 | Tell her about the seat | +1 | `voice_congrats` | `photo_two_tickets` |
| K2 | Hide it | 0 | `photo_fake_smile` | `note_bengaluru_list` |
| K3 | Ask what she deleted | +1 | `voice_long_night` | `photo_mela` |
| K3 | Make a joke | 0 | `photo_meme` | `note_in_case` |
| K4 | Promise to come | +1 | `photo_birthday` | `voice_episode_1` |
| K4 | Say you can't face it | +1 | `photo_empty_chair` | `photo_school_gate` |
| K4 | Say nothing | 0 | `note_three_missed_calls` | `photo_school_gate` |
| K6 | Tell her the truth | +1 | `voice_episode_41` | none |
| K6 | Just say goodnight | 0 | `note_goodnight` | none |

---

## 4. Chapters and script

**Script key:** `M` Meera, `A` Aarav, `AAI`, `K` Kabir. `[>]` is a player choice. `(...)` is a stage direction. Meera always writes in lowercase.

Chapter 1 is scripted in full. Chapters 2 to 6 contain every scene that carries the plot. The agent adds light connecting chat in the same voice, using the rules in section 5.

### Chapter 1: Typing (free, 15 to 20 min)
**Night of 12 Nov 2026**

**Opening.** Black screen. Rain on a window. A lock screen fades in at 2:14 AM. Aai's message is on it.

```
AAI: Beta did you eat? New city, don't skip dinner.
[>] A: ate. go sleep aai
[>] A: maggi counts right
AAI: Maggi is not dinner. Goodnight.
```

The player can explore. Pinned note in Notes:

> things to stop doing
> 1. sleeping at 4
> 2. checking if she texted
> she stopped replying. that's allowed. people do that.

The clock reaches **2:17**. The phone vibrates. In Loop, a chat with no activity for a year jumps to the top.

```
(Meera is typing...  stops.  typing...)
M: you up?
M: it's 2:17
M: 2:17 is law aarav
[>] A: Meera?
[>] A: who is this
[>] (say nothing)
```
- "Meera?" gets `M: no its the president` / `M: yes obviously meera`
- "who is this" gets `M: wow` / `M: 7 years of friendship and i get "who is this"`
- Silence for 5 seconds gets `M: i can see you're online idiot`

```
M: ok so i need you to be honest
M: did you listen to episode 40
M: the one i sent on sunday
[>] A: it's been a year
[>] A: what are you talking about
M: a YEAR
M: it's been three days you drama queen
M: so did you or not
```

**KEY CHOICE K1**
```
[>] A: honestly? i never played it          (honesty +1)
[>] A: loved it. best one yet               (honesty +0)
```
- Truth: `M: ...` / `M: ok that hurts a little` / `M: but thank you for not lying` / `M: you've been weird lately. i'd rather have weird than fake`
- Lie: `M: really??` / `M: what was your fav part` / *(timed)* `[>] the ending` `[>] all of it` / `M: lol ok` / `M: there's no ending aarav. i forgot to record one`

**RIPPLE.** The Gallery or Tunes changes.

**Puzzle 1: The locked album.** A Gallery album called "217" needs 4 digits.
- Clues: Meera's "2:17 is law", and a photo of a wall clock.
- Answer: **0217**
- Reward: five photos of the terrace, two chairs, a cheap microphone.

**Closing beat.** Back in Loop:
```
M: ok sleeping now
M: aarav
M: you're coming on sunday right
M: my birthday. you promised
[>] A: Meera what's today's date
M: 12 nov??
M: go to sleep you're scaring me
```
The player taps the date header. It reads **12 November 2025**. The lock screen reads **12 November 2026**.

Aarav opens Notes and types by himself:
> her birthday. i didn't go.
> what if i go this time

**CHAPTER END.** Title appears: LAST SEEN. Then the unlock screen.

---

### Chapter 2: Episode 40
**Night of 13 Nov**

**Goal:** Fall in love with the friendship. The player should miss her by the end.

**Scene 1.** Aarav tests whether it's real.
```
M: 2:17. present.
[>] A: tell me something only you'd know
[>] A: present
M: you cried when the terrace pigeon left
M: you named him sir
M: you gave a SPEECH
```

**Puzzle 2: Repair Episode 40.** The recording is broken into four clips. Arrange by listening or by reading captions. Correct order:
1. "good evening nagpur, population: us."
2. "tonight's topic. things we'll be too cool for in bengaluru."
3. "number one, being scared. because there'll be two of us."
4. "...aarav if you're hearing this alone, you're late. as usual."

**Scene 2.**
```
M: list from the college comes this week
M: if we both get it i'm going to scream so loud
M: you haven't heard anything right?
```
*(Player can find the admission email in Notes, saved 3 November 2025, with "deposit paid".)*

**KEY CHOICE K2**
```
[>] A: i got it. i should've told you      (honesty +1)
[>] A: nope. nothing yet                   (honesty +0)
```
- Told: `M: WHAT` / `M: AARAV` / `M: you GOT IT` / *(typing for 6 seconds)* / `M: when did you find out` / `[>] today` `[>] a while ago` / `M: ok. ok!! i'm happy. i'm so happy for you` / `M: i'll get mine too. two of us remember`
- Hid: `M: ok good` / `M: i mean not good but` / `M: good that we're both waiting` / `M: feels less alone`

**Chapter end.** Aarav looks in Notes. A line he never wrote is there, or one is gone. At the bottom: **41 hidden notes**. He closes it.

---

### Chapter 3: Unsent
**Night of 14 Nov**

**Goal:** Meera is hurting and hides it. The player learns to notice.

**Day scene.**
```
AAI: Meera called home again. What should I tell her?
[>] A: when??
[>] A: say i'm busy
AAI: You always say that.
```

**2:17.**
```
(typing...  stops.  typing for a long time...  stops.)
(A message appears for half a second, then: "Meera deleted a message")
M: hiii
M: tell me something funny
[>] A: you ok?
[>] A: a pigeon walked into my class today
M: im great
M: superb
M: ten out of ten
```

**Puzzle 3: The deleted message.** Word fragments sit in Loop's cache. Drag them into place:
> they said no. i didn't get in. please don't go without me. sorry that's selfish

**KEY CHOICE K3**
```
[>] A: what did you delete                  (honesty +1)
[>] A: ten out of ten? suspicious. i'd give you a six   (honesty +0)
```
- Asked: `M: nothing` / `M: ok not nothing` / `M: i didn't get in` / `M: i was going to be normal about it` / `[>] you don't have to be normal` `[>] i'm sorry` / `M: can you just stay online for a bit` / *(The chat stays open for 20 quiet seconds. No text. Rain. Then:)* `M: thanks`
- Joked: `M: haha` / `M: ok goodnight` / *(status: last seen 2:24)*

**Chapter end.** The Recorder or Gallery ripples. Aarav writes: "i never knew she didn't get in." Then: "did i?"

---

### Chapter 4: Plus One
**Night of 15 Nov**

**Goal:** Hope. The player believes they can fix it.

```
M: are you coming to my birthday tomorrow
M: you can say no
M: actually no you can't
```

**Puzzle 4: What did I do that day?** Put five photos in time order using clocks, light and a phone battery level:
1. Wrapped gift on a desk (4:10 PM, battery 90%)
2. Shoes by the door (6:30 PM, 74%)
3. Bus stop, bus arriving (7:05 PM, 66%)
4. Bus stop, bus gone (7:06 PM, 65%)
5. Gift back in a drawer (9:40 PM, 31%)

He got as far as the bus stop. He watched it leave.

**KEY CHOICE K4**
```
[>] A: i'll be there. i promise             (honesty +1)
[>] A: i want to. i'm scared to see you     (honesty +1)
[>] (say nothing)                           (honesty +0)
```
- Promise: `M: good` / `M: i'm saving you the corner piece`
- Scared: `M: scared of ME??` / `M: i'm five foot two` / `M: whatever it is just come and be scared here`
- Silence: `M: ok` / `M: i'll save you a seat anyway`

**RIPPLE.** With "promise", a new photo appears: Meera, cake, and Aarav beside her. In the Recorder, **Episode 1 is gone**. Their first recording never existed.

Aarav's note: "worth it. is it worth it?"

**Clue.** Settings, Storage: **Blocked: 23 items**. Tapping it says "Unlock required".

**Chapter end.** At 2:17 on 16 November, the player waits. The minute passes to 2:18. Nothing comes.

---

### Chapter 5: Don't Text Me Again
**Night of 17 Nov**

**Goal:** The fight. Fast, timed, unavoidable. No puzzle.

The opening depends on earlier choices. Check in this order:

**Variant A: told her (K2) and promised to come (K4)**
```
M: kabir says you paid the deposit on the 3rd
M: before we even made our list
M: you told me the nice half and left out the rest
```
**Variant B: hid it (K2) and promised to come (K4)**
```
M: kabir congratulated you in front of my cake
M: i clapped aarav
M: i stood there and CLAPPED like i already knew
```
**Variant C: did not promise to come (any K2)**
```
M: i kept a chair for you
M: kabir sat in it
M: he told me about the deposit. he thought i knew
```

**All variants join here. Replies are timed.**
```
[>] A: i was going to tell you
[>] A: i didn't want to hurt you
[>] (say nothing)
M: no
M: you didn't want to WATCH me be hurt
M: that's different
[>] A: that's not fair
[>] A: you're right
M: i would've been happy for you
M: i'd have cried for one day and then helped you pack
M: you didn't even let me be a good friend
[>] A: i'm sorry
[>] A: what do you want me to say
M: i was alone with it all week
M: and you were right there. reading.
(typing...  stops.  typing...)
M: don't text me again
```

The player gets a reply box. Whatever they tap types itself, then deletes itself. Three attempts. Then a grey line:

> This message is unavailable.

The ripple tone plays, but nothing changes. The gained photo and the lost memory both stay as they were.

Aarav's note: "it happened again. i did everything different and it happened again."
Then: "so it wasn't the party."

**Chapter end.** Storage opens by itself. **Blocked: 23 items. Enter code.** Hint: "the day you didn't show up."

---

### Chapter 6: 41 Drafts
**Night of 18 Nov**

**Goal:** Truth, then courage.

**Puzzle 5.** Code: **1611** (16 November, her birthday).

The Blocked folder opens. At the top:

> **You blocked Meera Kulkarni. 17 November 2025, 2:41 AM.**

Below it are 23 messages, all with the "read" ring. The player scrolls at their own pace. No music, only room tone. Show at least these:

| Date | Message |
|---|---|
| 17 Nov 2025, 2:44 AM | wait |
| 17 Nov 2025, 2:45 AM | i didn't mean that. i was angry |
| 18 Nov 2025 | ok you're angry too. fair |
| 25 Nov 2025 | sir the pigeon is BACK. he has a wife |
| 31 Dec 2025 | happy new year. i said it out loud to your chair |
| 14 Feb 2026 | passed my driving test. hit one (1) cone |
| 3 Apr 2026 | i got in somewhere aarav. pune. radio course. i wanted you to know first |
| 20 Jun 2026 | i think you're not going to answer. that's ok. i'm not waiting in a sad way anymore |
| 9 Aug 2026 | last one. if it's ever 2:17 and you feel like it, you know the law |

At the bottom: "Opened 14 times."

**The drafts.** The 41 hidden notes unlock. Show them as a stack that the player swipes:
- *Draft 1:* i'm sorry
- *Draft 6:* i didn't tell you because if i said it out loud then i was leaving you
- *Draft 13:* how's sir
- *Draft 22:* it's been too long now. it'd be weird
- *Draft 30:* you got in!!!!! *(never sent)*
- *Draft 41:* it was never you who stopped

Aarav edits his Chapter 1 note. The line "she stopped replying" is struck through. New line: **"i did."**

**The last 2:17.** One more message comes from 2025. The header reads **17 November 2025, 2:43 AM**: two minutes after he blocked her, one minute before she sent "wait".
```
M: are you there
M: i know i said don't
M: just say one thing
```
**KEY CHOICE K6**
```
[>] A: none of this is because of you. i got scared and i hid   (honesty +1)
[>] A: goodnight meera                                          (honesty +0)
```
- Truth: `M: ok` / `M: that's all i wanted. one true thing` / `M: goodnight nagpur` 
- Goodnight: `M: goodnight nagpur` / `M: population: us`

The 2025 header fades. The chat is now an ordinary old chat.

**She's okay.** In Recorder, a public show appears: **"217", hosted by Meera Kulkarni, 38 episodes.** The newest description reads: "for anyone who's late. you can still come in."

**The final screen.** Meera's contact page. One button: **Unblock**. The player presses and holds it for 3 seconds. An empty text box opens. The cursor blinks. The player may type **anything they like** on the real keyboard.

Three actions:
- **Send**
- **Save as draft**
- **Let it rest**

### Endings

| Ending | Condition | What happens |
|---|---|---|
| **Delivered** | Send, honesty 3 or more | Hollow dot. Filled dot. Ring. "Meera is typing..." Cut to black. The reply is never shown. |
| **Sent** | Send, honesty 2 or less | Hollow dot, and it stays hollow. Morning light. Aarav picks up the microphone: "good morning bengaluru. population: one, for now." |
| **Draft 42** | Save as draft | The note count goes from 41 to 42. The clock moves from 2:17 to 2:18. "There's always tomorrow night." |
| **Let It Rest** | Let it rest | Aarav deletes the drafts one by one and keeps one photo. "Thank you for the terrace." He listens to her show and smiles. |

No ending is labelled good or bad. After the credits, show: *"Is there someone you've been meaning to text?"* Add no share button here.

**Privacy rule:** text typed on the final screen is held in memory only. Never save, log or transmit it.

---

## 5. Writing rules for the agent

1. Meera: lowercase, 1 to 9 words per message, several in a row, few emoji, jokes before honesty.
2. Aarav: lowercase, dry, dodges. His honest lines are short and plain.
3. Aai: full sentences and full stops.
4. No slang that will date quickly. No memes that need explaining.
5. Light Indian English is welcome. All text must make sense to players anywhere.
6. Never state the theme aloud. Cut any line that sounds like a quote poster.
7. No romance, self-harm, death threats, slurs or strong swearing.
8. Any new scene must respect section 2.3 and must not reveal the twist before Chapter 6.

---

## 6. Look and sound

**Mood:** a bedroom at 2 AM, lit by a phone.

| Token | Colour | Use |
|---|---|---|
| Night | `#0E1220` | Background |
| Slate | `#1B2236` | Cards, Meera's bubbles |
| Lamp | `#FFB45C` | 2:17, highlights, Aarav's bubbles (dark text) |
| Mist | `#C9D1E6` | Main text |
| Rain | `#6F7FA8` | Secondary text |

- As the story goes on, 2025 content is warmer and 2026 content is colder. In the "Delivered" ending, warmth returns to 2026.
- Use one open-licensed rounded sans-serif font. Bundle it and include its licence.
- Photos: illustrated in one consistent style, never real people. Until final art exists, use tinted placeholders showing the asset ID.
- Sound: rain, fan hum, one soft typing tick, one ripple tone, one short piano theme that appears only in Chapters 1, 4 and 6.
- Every voice note must have captions and must work with no audio file present.
- Use only assets that the developer made or has a licence for. List all of them in `CREDITS.md`.

---

## 7. Technical spec

**Stack:** Flutter (stable), Dart, Material 3 with a custom theme. The game is mostly chat screens, so an app framework suits it better than a 3D or 2D game engine.

**Packages:** `flutter_riverpod` (state), `shared_preferences` (settings), `path_provider` (save file), `just_audio` (sound), `in_app_purchase` (unlock). Check for current compatible versions before adding. Ask before adding any other package.

**Android:** `targetSdk` 36 or higher, `minSdk` 24 or whatever current Flutter requires if higher. Portrait only. Handle edge-to-edge display and the back gesture. Ask for **no** runtime permissions. The game must never read real photos, contacts, messages or notifications.

### 7.1 Structure

```
lib/
  main.dart
  app/            theme, routing, phone shell
  engine/         story runner, conditions, effects, save, models
  apps/           loop, gallery, recorder, tunes, notes, settings
  puzzles/        passcode, clip_order, fragments, photo_order
  store/          purchase service, unlock screen
assets/
  story/          ch1.json ... ch6.json, items.json
  images/  audio/  fonts/
test/
```

**Rule:** no story text in Dart code. All of it lives in `assets/story/`.

### 7.2 Story data format

```json
{
  "chapter": 1,
  "start": "c1_open",
  "nodes": {
    "c1_k1": {
      "chat": "meera",
      "messages": [
        { "from": "meera", "text": "so did you or not", "typingMs": 1200 }
      ],
      "choices": [
        {
          "id": "k1_truth",
          "text": "honestly? i never played it",
          "effects": [
            { "type": "setFlag", "key": "k1", "value": "truth" },
            { "type": "addHonesty", "value": 1 },
            { "type": "ripple", "gain": "photo_terrace_mic", "lose": "photo_bus_stop" }
          ],
          "next": "c1_k1_truth"
        },
        {
          "id": "k1_lie",
          "text": "loved it. best one yet",
          "effects": [
            { "type": "setFlag", "key": "k1", "value": "lie" },
            { "type": "ripple", "gain": "tune_liar_playlist", "lose": "note_episode_ideas" }
          ],
          "next": "c1_k1_lie"
        }
      ]
    }
  }
}
```

- **Optional node fields:** `timerMs`, `onTimeout`, `conditions`, `next`, `puzzle`, `delayMs`, `sound`.
- **Conditions:** `flagEquals`, `honestyAtLeast`, `hasItem`, `puzzleSolved`, joined by `all` or `any`.
- **Effects:** `setFlag`, `addHonesty`, `ripple`, `unlockItem`, `addNote`, `editNote`, `showToast`, `setClock`, `endChapter`, `playEnding`.

### 7.3 Saving

- Autosave after every message and choice, to a versioned JSON file. Write to a temporary file, then rename it.
- Closing the app at any point must resume at the same message.
- Chapters can be replayed from a chapter list. A replay restores the state saved at the start of that chapter.

### 7.4 Purchase

- One non-consumable product: `unlock_full_story`.
- Show the price that the store returns. Never hardcode it.
- Support restore, pending and cancelled purchases, and being offline after purchase.
- Debug builds have a switch that unlocks everything. It must not exist in release builds.

### 7.5 Accessibility

- Options: timer off, text size, reduced motion, vibration off, faster messages.
- Tap the chat to skip a typing delay.
- Screen reader labels on every control. Never use colour alone to carry meaning.
- Touch targets at least 48 dp.

---

## 8. Asset list

**Images (15 ripple and story items):** `photo_terrace_mic`, `photo_bus_stop`, `photo_two_tickets`, `photo_fake_smile`, `photo_mela`, `photo_meme` (an original joke image), `photo_birthday`, `photo_empty_chair`, `photo_school_gate`, `photo_wall_clock`, plus the five Chapter 4 puzzle photos: `ch4_gift`, `ch4_shoes`, `ch4_bus_here`, `ch4_bus_gone`, `ch4_drawer`.
**Album "217":** `album_217_1` to `album_217_5`.
**Voice notes:** `voice_episode_1`, `voice_ep40_1` to `voice_ep40_4`, `voice_congrats`, `voice_long_night`, `voice_episode_41`.
**Notes:** `note_episode_ideas`, `note_bengaluru_list`, `note_in_case`, `note_three_missed_calls`, `note_goodnight`.
**Tunes:** `tune_liar_playlist`. The playlist is renamed "songs aarav pretended to hear".
**Sound:** `rain`, `fan`, `type_tick`, `ripple`, `piano_theme`.

---

## 9. Done means

- [ ] A new player can finish all 6 chapters without help or a crash.
- [ ] All 4 endings and all 3 fight variants can be reached. Automated tests prove it.
- [ ] A test walks every story file and finds no missing node, dead end or unknown item ID.
- [ ] Killing the app mid-chat loses no progress.
- [ ] The whole game works in airplane mode after purchase.
- [ ] The final message is never written to disk or logs.
- [ ] Text fits on a small phone at the largest text size.
- [ ] No placeholder art, debug switch or unlicensed asset is in the release build.

---

## 10. Decisions

> If anything earlier in this spec conflicts with this section, **Section 10 wins**.

1. **Name and Android ID:** Display name is `"Last Seen: 2:17 AM"` for now (kept easy to change in one place). `applicationId`: `com.yourname.lastseen217` (placeholder — replace `yourname` before publishing).
2. **Font:** **Nunito**, bundled locally in `assets/fonts/` with its licence.
3. **Ch 1 silence:** Not a timed reply. When the player taps `"(say nothing)"`, wait 5 seconds, then show Meera's line (`"i can see you're online idiot"`). The timer-off setting does not affect it.
4. **K1 lie timeout:** Use a separate reply when the timer runs out, then continue to the same line. No honesty change:
   - `M: you didn't get to the end did you`
   - `M: there's no ending aarav. i forgot to record one`
5. **Ch 1 date header:** Show `"Wed, 12 Nov"` with no year. Tapping it expands to `"12 November 2025"` and triggers the ending. The lock screen shows `"Thu, 12 Nov"` until the reveal, then `"12 November 2026"`. The different weekday is a hidden clue. From Ch 2 on, show full dates.
6. **Ripples:** Every branch uses the same flicker, tone, toast, and app dots, based on the Section 3.3 table. Aarav's closing note must match the branch:
   - Ch 2 told: `"there were two tickets in this photo album. now there's a gap."`
   - Ch 2 hid: `"i had a list for bengaluru. it's gone."`
   - Ch 4 promise: keep the spec text (`"worth it. is it worth it?"`).
   - Ch 4 scared: `"there's a photo of a chair. i think it's mine."`
   - Ch 4 silence: `"three missed calls. i don't remember them."`
7. **Ch 6 content:** Write all 14 missing blocked messages in full. Keep dates between 17 Nov 2025 and 9 Aug 2026, with 9 Aug as the last. Meera does not know she is blocked. For drafts, keep the 6 scripted ones and write the other 35 as very short fragments of 1 to 6 words. Let the player skip ahead to Draft 41. Show all of them for approval in Prompt 7.
8. **Ch 3 puzzle:** Use 5 chunks: `"they said no."` / `"i didn't get in."` / `"please don't go"` / `"without me."` / `"sorry that's selfish"`
9. **Starting items:** Confirmed starting list (`photo_wall_clock`, `photo_bus_stop`, `note_episode_ideas`, `photo_two_tickets`, `note_bengaluru_list`, `photo_mela`, `note_in_case`, `voice_episode_1`, `photo_school_gate`), plus `note_admission_email` unlocked in Ch 2. The `"217"` album is visible but locked in Ch 1. Playlist name: `"radio 217 bangers"`. Tracks (titles only, no audio): `Power Cut Lullaby`, `Terrace Weather`, `Sir (The Pigeon Song)`, `Last Bus Home`, `Maggi at Midnight`, `Two Chairs`, `Signal Lost`, `Population Us`.
10. **Chapter list:** Put it on a small title screen outside Pebble OS, with a link from Settings. Tapping a locked paid chapter opens the unlock screen. Show unreached chapters only as `"Chapter 4"` (no title), because the titles are spoilers.
11. **Clock:** Controlled by the story, never by the real device time. Confirmed dates with these changes:
    - Ch 1: starts 12 Nov 2026, 2:14 AM → moves to 2:17 AM.
    - Ch 2: 13 Nov 2026, 2:17 AM.
    - Ch 3: starts 13 Nov 2026 at 5:40 PM for the scene with Aai, then moves to 2:17 AM on 14 Nov.
    - Ch 4: 15 Nov 2026, 2:17 AM → ends 2:18 AM on 16 Nov.
    - Ch 5: 17 Nov 2026, 2:17 AM.
    - Ch 6: starts at 2:05 AM on 18 Nov. The last message arrives at 2:17 AM, but its header reads `17 November 2025, 2:43 AM`.
12. **Final message:** Show it in the bubble from memory, then clear it when the ending finishes. Exclude it from autosave, state restoration, and logs. Turn off autocorrect, suggestions, and keyboard personalised learning for that field. If the app closes, resume at an empty box.
13. **Testing:** After each prompt, deliver a debug APK, a short list of what to check on a phone, and the real `flutter analyze` and `flutter test` results. Where possible, also render screenshots of the main screens at small and large phone sizes.

