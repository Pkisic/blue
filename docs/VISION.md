# Blue — vision

## What
"Blue is a chat application using Bluetooth." People nearby talk without internet or accounts.

## Who and how it's used
- On first launch the user picks a **name**. "Each user has its name, no other login required."
- A user can **create a room** locally and sets the room's **password**.
- Others **search nearby rooms**, pick one, and **join by entering the password**. No other approval step.
- Everyone in the room sees everyone's messages, labelled with the sender's name.

## Success
"As simple as that, it should be easy to use and intuitive to the user following UI/UX principles."
Someone who has never seen the app can create or join a room and send a message without help.

## Failure (even if it technically works)
- Extra steps, accounts, sign-ups or settings screens before you can chat.
- Joining a room without the right password.
- Confusing states: the user can't tell whether they're connected, waiting, or disconnected.

## Out of scope (for now)
Internet/cloud sync, accounts, message history after leaving, iOS, media/file sharing.

## Details
- Transport: Bluetooth / nearby device connections (Android first).
- Real radio behaviour is tested manually on two devices; code is tested with a fake transport.
