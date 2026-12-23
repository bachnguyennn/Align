# Try Align on your iPhone

A step-by-step guide for the first hardware test: install the app from Xcode, check that the
AirPods axes are right, and see a reminder fire. About **30 minutes** the first time, plus
about 10 minutes for the optional recordings in section 6.

The full protocol (every case, battery, offline, privacy) is in
[`docs/agents/test-plan.md`](docs/agents/test-plan.md). This page is the short version.

## What you need

- A Mac with **Xcode 16 or later** (free from the App Store) and Homebrew
- An **iPhone on iOS 17+** and a USB cable (for the first install)
- **AirPods Pro** (1st or 2nd gen), AirPods Max, or AirPods 3rd gen or later
- An Apple ID. A free one works; the app then expires after 7 days and you just run it again.

## 1. Build and install (one time, ~10 min)

```sh
brew install xcodegen
git clone https://github.com/bachnguyennn/Align.git
cd Align/ios
xcodegen generate
open Align.xcodeproj
```

In Xcode:

1. **Xcode → Settings → Accounts** → **+** → sign in with your Apple ID.
2. In the left sidebar click **Align** (blue icon) → target **Align** → **Signing & Capabilities**
   → **Team**: pick your name (Personal Team).
   - If it says the bundle identifier is taken, change `com.bachnguyennn.align` to something
     unique, e.g. `com.bachnguyennn.align.dev`.
3. Plug in the iPhone and unlock it. Tap **Trust** if asked.
4. On the iPhone: **Settings → Privacy & Security → Developer Mode → On** (it restarts).
5. In Xcode's top bar, choose your iPhone as the run destination, then press **⌘R**.
6. The first time, iOS blocks the app: on the iPhone go to **Settings → General → VPN & Device
   Management** → your Apple ID → **Trust**. Press ⌘R again.

> `xcodegen generate` recreates the project, so you have to pick the Team again after running it.
> You only need to rerun it after pulling changes that add or remove files.

## 2. First launch (~2 min)

1. Put both AirPods in your ears and make sure they're connected to **this iPhone** (play a
   song for a second to be sure).
2. Open Align, go through the welcome screens, and **Allow** Motion & Fitness and notifications.
3. Turn off automatic switching so your Mac doesn't steal the AirPods mid-test:
   iPhone **Settings → [your AirPods] → Connect to This iPhone → When Last Connected to This iPhone**.

## 3. Axis check (~3 min): the most important step

Nothing else can be trusted until this passes. Go to **Settings → Diagnostics**.

1. Check **Sensor → Connection** says connected and **Sample rate** shows a number (write it down;
   we expect about 25 Hz).
2. Sit upright, look straight ahead, tap **Capture neutral gravity**.
3. Do each move, hold ~3 s, and write down the **Axis check** numbers:

| Move (about 20°) | Expected | You saw |
|---|---|---|
| Chin down toward chest | **Forward** ≈ +20 | |
| Look up at the ceiling | **Forward** ≈ −20 | |
| Right ear toward right shoulder | **Lateral** ≈ +20 | |
| Left ear toward left shoulder | **Lateral** ≈ −20 | |
| Turn head left / right (like saying "no") | both stay near 0 | |

Also write down the **Gravity (g)** line while sitting upright (three numbers).

If any sign is backwards or the wrong number moves, **stop here and report it**: it's a
one-line fix in the code.

## 4. Calibrate and try a reminder (~10 min)

To avoid waiting 5 minutes between reminders, first go to **Settings → Reminders → Spacing**
and set it to **2 minutes**. Keep **Sensitivity** on **Balanced** (15°, 30 s).

1. **Home → Calibrate → Start calibration.** You can tap it while looking down at the phone:
   a 3, 2, 1 "Get ready" countdown gives you time to look up (D-022). Then sit upright, look
   ahead and keep still for 10 s. Expected: the ring starts at 0% after the countdown, fills, and
   it says "Neutral position saved" on the first try, with the phone in your lap.
2. **Nod step.** Tap **Start the nod**, then nod slowly once: chin down about 20–30°, then back
   up (about a second each way). Expected: "All set". If it says it didn't see a nod, try a
   slightly bigger, slower nod; if it says it looked like a sideways tilt, nod straight down and
   up. Write down how many tries it took.
   Then open **Settings → Diagnostics → Tilt axes in use** and write down **Axes** (should be
   "Learned from your nod") and **Learned yaw vs default** (how far your AirPods sit turned in
   your ears; anything from about −30° to +30° is plausible).
3. **Home → Start monitoring**, then open **Live view**.
4. **Glance test:** look down at your lap for 3–5 s, then back up. Repeat a few times.
   Expected: it may briefly show "Tilting forward", but **no reminder**.
5. **Slouch test:** lean your head forward (like reading a phone on the desk) and **hold 45 s**.
   Expected: about **30 s** after you cross the line you get **one** reminder (haptic, plus a
   banner). Time it if you can.
6. **Keep holding** another minute. Expected: **no second reminder**.
7. **Sit back up.** Expected: back to neutral. **History** shows one forward tilt.
8. **Side test:** right ear toward right shoulder, hold 45 s (wait until 2 min after the last
   reminder). Expected: one reminder for a right tilt.

The nod is optional: **Skip** keeps the default axes. **Settings → Neutral position** shows which
axes are in use and has **Redo nod** and **Use default axes**. A new calibration always starts
again from the default axes, so do the nod each time you recalibrate.

## 5. Disconnects and leaving the app (~5 min)

| Do this while monitoring | Expected | You saw |
|---|---|---|
| Take **one** AirPod out | Just observe: does it keep going? | |
| Take **both** out | Shows waiting/disconnected within ~1 s; no crash | |
| Put them back in | Resumes by itself, no recalibration | |
| Swipe home (leave the app) for 1 min, come back | Monitoring pauses while away, then resumes | |
| Lock the phone for 1 min, unlock, open Align | Same as above | |

Align only monitors while it's open on screen. That's expected for this version.

If the AirPods stay connected but stop sending motion, Align notices after about 1.5 s: the
screen shows "No sensor data" instead of an old tilt, and **Diagnostics → Stalls since launch**
counts it. Note it if you ever see that number go up.

## 6. Record a session for tuning (~10 min, optional but very useful)

Real head motion is the only way to tune Align beyond simulated data. Diagnostics can record a
short session to a file that **you** share; Align never uploads it, and the file is deleted when
you leave the Diagnostics screen.

1. Calibrate and do the nod first (section 4), so the recording includes your baseline.
2. **Settings → Diagnostics → Record motion.** Read the note, choose **2 min**, and type a short
   note about what you'll do (no names), e.g. "sitting upright at desk".
3. Tap **Start recording** and do just that for 2 minutes. Stay on the Diagnostics screen; the
   recording stops early if you leave the app or the AirPods disconnect. You can also tap
   **Calibrate neutral now** or **Nod now** during a recording to capture a calibration.
4. When it says **Recording ready**, tap **Share recording** and save it somewhere you can reach
   from your computer (AirDrop, Files, Mail to yourself).
5. Repeat for three sessions, each with its own note:
   - sitting upright at a desk,
   - slouching at a desk (head drifting forward as when reading a laptop),
   - looking down at a phone in your hands.
6. For the left and right earbud check, record one more session with both AirPods in: sit
   still, take one out, wait 10 s, put it back, wait 10 s, then do the same with the other one.
   Keep your head still the whole time. If the recording stops early, start again and note it.
7. Attach the `.json` files to your hardware test issue (section 7); zip them if GitHub
   refuses the upload. They contain only motion values, which earbud sent them, your calibration
   and settings, the app version, the iPhone model identifier (e.g. `iPhone16,1`, not your phone's
   name) and your note.

## 7. Report back

Open a GitHub issue using the **Hardware test report** template
([new issue](https://github.com/bachnguyennn/Align/issues/new?template=hardware-test.md))
and paste your tables. Screenshots of the Diagnostics screen help a lot. Or just paste the
results into our chat.

Things that are especially useful:

- The axis check table and upright gravity numbers
- Sample rate and largest gap from Diagnostics
- Whether the nod worked (and after how many tries) and the learned yaw
- Seconds from slouching to the reminder
- The recordings from section 6
- Anything that felt wrong, confusing, or annoying

## Troubleshooting

| Problem | Fix |
|---|---|
| "Untrusted Developer" when opening the app | Settings → General → VPN & Device Management → Trust |
| Xcode: "Developer Mode disabled" | iPhone Settings → Privacy & Security → Developer Mode → On |
| Xcode: signing error / no Team | Xcode → Settings → Accounts, add your Apple ID, then pick the Team again |
| App stopped opening after a week | Free Apple ID builds expire after 7 days; press ⌘R in Xcode again |
| Stuck on "Waiting for your AirPods…" | Both buds in, connected to this iPhone (play audio once), reopen Align |
| "Motion access denied" | Settings → Privacy & Security → Motion & Fitness → Align on |
| No reminder banner | Settings → Notifications → Align → Allow; Focus/Do Not Disturb can hide it |
| Want to test without AirPods | Settings → Privacy & data → Demo mode (simulated head motion) |
| Nod never recognized | Nod slower and a bit deeper (20–30°), straight down and up; or tap Skip (default axes) |
| "Share recording" missing | The recording needs at least one sample: AirPods connected, stay on Diagnostics |
