# Blue design: the signal field

The look of an instrument, not of an app. Blue is a radio between people in the same room, so the interface behaves like one: a calm field that listens, and signals that show up in it. One bold move (the signal field), everything else quiet.

## Review against the generic default

First instinct was a near-black screen with an electric-blue neon accent, glass cards and a grotesk like Space Grotesk. That is the stock "futuristic chat" look, so it was replaced. Futurism here comes from precision and restraint: a pale, cold, matte field; one saturated cobalt; extended type for names. No glow, no blur, no gradients, no cards.

## Color

| Name | Hex | Role |
|---|---|---|
| Fog | `#E6EBEF` | the field: home and chat background |
| Paper | `#F6F8FA` | input surfaces, the join sheet |
| Ink | `#15212C` | all text, icons |
| Cobalt | `#2340FF` | the signal: you, your messages, the pulse, the one primary action |
| Haze | `#D5D9F7` | other people's messages |
| Fault | `#D63B3B` | wrong password, lost connection, and nothing else |

Dark theme (follows the system): Fog becomes `#0F1720`, Paper `#17212C`, Ink `#E6EBEF`, Haze `#26305A`; Cobalt is lifted to `#5A70FF` for contrast. Every text pair meets WCAG AA.

## Type

One family: **Martian Grotesk** (OFL, variable weight *and* width), bundled as an asset. No network fonts; the app runs offline.
- Names (rooms and people) set extra-wide (width ~125, weight 500). Wide names are the typographic signature.
- Everything else at normal width, weight 400; 500 for the single primary action.
- Scale on a 4:3 ratio: 13 / 17 / 22 / 30. Message text 17, line height 1.4. Sentence case everywhere, no all-caps labels.

## Layout and screens

Left-aligned, single column, a 24 dp margin, an 8 dp grid. Corners grow with importance: inputs 12, message bubbles 18 with a 4 dp corner on the sender's side, the primary control fully round.

**First launch:** one wide input. Nothing else on screen.

```
|                         |
|                         |
|  Ana|                   |   <- caret blinks, wide type
|  ─────                  |
|                     ( ) |   <- round cobalt control appears once a name exists
```

**Home = discovery.** No "Find rooms" button: the home screen is always listening. A slow cobalt pulse rises from the bottom edge (your device). Nearby rooms appear as wide-set names. One round `+` creates a room.

```
|  K A F A           ●●●  |   <- room name (wide); one dot per member
|  S T U D I O       ●    |
|                         |
|          ·  ·  ·         |   <- pulse rings, slow, from bottom centre
|                     (+) |
```

Empty field: just the pulse plus "No rooms nearby yet". The state is shown by the field itself, not a spinner.

**Join:** tapping a room slides a password field out from under that row; the list doesn't change page. Wrong password: the field shakes once, its line turns Fault, and "Wrong password" appears beneath it.

**Create:** the `+` expands into two stacked inputs (room name in wide type, password) and one round control. The room is live once confirmed, and you're on the chat screen.

**Chat:**

```
|  K A F A     ●●●        |   <- wide room name, member dots, no app bar
|  ───────────────────── |   <- 1 dp signal line: steady cobalt = connected
|  Ben                    |
|  (hi, where are you?)   |   <- Haze bubble, name only when the sender changes
|        (by the window)  |   <- Cobalt bubble, white text, right
|  Ben left               |   <- system line, small, Ink at 60%
|  [message        ] ( ) |
```

Disconnected: the signal line breaks into dashes in Fault, with "Reconnecting" below it. Send is disabled while disconnected or empty, and the control dims; there's no tooltip.

## Motion

- **The signature:** the discovery pulse. Three rings, 2.4 s, ease-out, opacity 0.25 → 0. It runs only while scanning. With reduced motion it becomes a static set of rings.
- **Responses to actions only:** the join field slides out (200 ms), a sent message rises into place (160 ms), the wrong-password shake (one cycle, 300 ms).
- Nothing animates on its own except the pulse.

## Words

Plain, short, sentence case, active voice, and only where a word helps:
- "Your name"
- "Room name"
- "Password"
- "Wrong password"
- "No rooms nearby yet"
- "Reconnecting"
- "Ben joined" / "Ben left"
- "Blue needs Bluetooth to find people nearby." with a single "Allow" action

No screen titles, no greeting, no instructions that repeat what the layout already shows. Icons are line icons, 1.5 dp stroke: `+`, send arrow, leave.

## Quality floor

48 dp touch targets; TalkBack labels on the icon-only controls ("Create room", "Send", "Leave room"); visible focus rings in Cobalt; text scales to 200% without clipping; reduced motion respected.
