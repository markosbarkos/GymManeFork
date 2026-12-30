<div align="center">

<img src="docs/screenshots/icon.png" width="94" alt="GymMane" />

# GymMane

Tap the muscles you want to train, pick Easy, Medium or Hard, and the workout runs itself.<br/>
Free, for Android, and it reads your Mi Band through your Xiaomi account.

<sub>Based on <a href="https://github.com/InlitX/GymMane">GymMane by InlitX</a></sub>

<p>
  <img alt="Android 7.0+" src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?style=flat&logo=android&logoColor=white" />
  <img alt="License GPLv3" src="https://img.shields.io/badge/Code-GPLv3-C2410C?style=flat&logo=gnu&logoColor=white" />
  <img alt="Art CC BY-SA 4.0" src="https://img.shields.io/badge/Art-CC%20BY--SA%204.0-8A6B41?style=flat&logo=creativecommons&logoColor=white" />
</p>

<img src="docs/screenshots/01-home.png" width="160" alt="Today" />
<img src="docs/screenshots/02-body.png" width="160" alt="Pick your muscles" />
<img src="docs/screenshots/03-workout.png" width="160" alt="The workout, ready" />
<img src="docs/screenshots/04-set.png" width="160" alt="A set on the timer" />
<img src="docs/screenshots/05-rest.png" width="160" alt="Rest, then the next set" />

<sub><b>Today</b> &nbsp;·&nbsp; <b>Pick your muscles</b> &nbsp;·&nbsp; <b>The workout, ready</b> &nbsp;·&nbsp; <b>A set on the timer</b> &nbsp;·&nbsp; <b>Rest, then the next set</b></sub>

<img src="docs/screenshots/06-recovery.png" width="160" alt="Recovery" />
<img src="docs/screenshots/07-nutrition.png" width="160" alt="Nutrition" />
<img src="docs/screenshots/08-progress.png" width="160" alt="Progress" />
<img src="docs/screenshots/09-sleep.png" width="160" alt="Sleep" />
<img src="docs/screenshots/10-health.png" width="160" alt="Health" />

<sub><b>Recovery</b> &nbsp;·&nbsp; <b>Nutrition</b> &nbsp;·&nbsp; <b>Progress</b> &nbsp;·&nbsp; <b>Sleep</b> &nbsp;·&nbsp; <b>Health</b></sub>

</div>

> **For developers and AI agents:** start with [`AGENTS.md`](AGENTS.md) and [`docs/PROJECT_HANDOVER.md`](docs/PROJECT_HANDOVER.md).

## What it does

<table>
<tr>
<td width="50%" valign="top">

### Training

- Tap the muscles on a **body map** and get a workout
- **Easy, Medium or Hard** sets how many sets and how many seconds
- Every set runs on a **timer** next to a moving drawing, then the rest, then the next one, by itself
- Works with the screen off, with **Pause and Skip** in the notification
- Warm-ups, stretches, cardio, one-sided moves and **supersets** too
- Weights with the **plates per side**, and warm-up, drop, failure, rest-pause and cluster sets in routines
- **Routines**, weekly plans and rotations, with days off that keep your streak
- **Progression** per exercise, **deload weeks** and light sessions
- A **voice** that says what comes next (beta)

</td>
<td width="50%" valign="top">

### Progress

- **Minutes trained** by week, month and year, with your streak and weekly goal
- A **muscle map** coloured by time, and the last 12 weeks day by day
- **When each muscle is ready again**, from your training, sleep and food
- **Strength curves** with estimated 1RM, and **records** for every rep range
- **Your month, recapped**, as a story and a card to share
- **Progress photos** on a timeline
- Bodyweight, steps, sleep and heart rate
- **Sleep stages** with heart rate, oxygen or stress under them, and the time of every reading

</td>
</tr>
<tr>
<td width="50%" valign="top">

### Exercises and tools

- **600+ exercises** with smooth moving drawings and instructions
- **200 of them need no equipment**, for training at home
- Browse by muscle, equipment or level, or add **your own**
- Use **your own photo, GIF or video** for your own exercises
- **Places**: tell it your kit and it only suggests what fits
- An **NFC sticker** that opens today's workout

</td>
<td width="50%" valign="top">

### Your data

- **CSV** export and a full **ZIP backup**
- Import from **Hevy**, **Strong**, **Lyfta**, **Liftosaur**, **JEFIT**, **StrongLifts**, **FitNotes** or **openGym**
- **Health Connect** in and out, and workouts to **Strava** as a `.fit` file
- No ads, no analytics, no GymMane account
- Light and dark, kg or lb
- Delete everything in one tap

</td>
</tr>
</table>

## Nutrition (beta)

Calories and macros against your goal, 500+ foods with photos, your own foods
and dishes, water, meal plans and meal prep. **One tap** adds a food you eat
often, in the amount you usually have.
**Ask any AI for a meal**, paste its answer and GymMane turns it into real
food, with nothing sent from the app. No scanner and no online database. Don't
need it? Turn it off in **Settings › Home**.

Want to scan barcodes? [GymMane Scanner](https://github.com/KingMezzo/GymMane-Scanner)
is a separate community app (MIT) that looks the product up and sends it to
GymMane as a new food.

## Download

Open [Actions](https://github.com/markosbarkos/GymManeFork/actions/workflows/apk.yml),
tap the newest green run and get **GymMane-apk** at the bottom. GitHub asks you
to sign in first.

The original GymMane is on
[F-Droid](https://f-droid.org/packages/com.gymmane.app/),
[IzzyOnDroid](https://apt.izzysoft.de/fdroid/index/apk/com.gymmane.app?repo=main) and
[GitHub](https://github.com/InlitX/GymMane/releases). It has neither the Xiaomi
sign-in nor the workouts that run themselves.

| Platform | Status |
|---|---|
| Android 7.0+ | Supported |
| Web, self-hosted | Supported, see [SELFHOST.md](SELFHOST.md) |
| Wear OS 3+ | Beta, see [WEAR.md](WEAR.md) |
| iOS 15+ | In progress |

### Self-hosted

The original GymMane also runs in the browser from your own server, laid out for
big screens, with your data in one folder on that machine:

```sh
curl -fsSLO https://raw.githubusercontent.com/InlitX/GymMane/main/compose.yaml
docker compose up -d
```

No Docker? There are one-line installers for Linux, macOS, Windows and
Proxmox VE, a template for Unraid and a compose file you can paste into
Synology, QNAP, TrueNAS, CasaOS or Portainer. Everything, including syncing
with the phone through Syncthing, is in [SELFHOST.md](SELFHOST.md).

### MCP server

Want an AI app on your computer to read your training log? A small read-only
MCP server reads your synced backups, see [MCP.md](MCP.md).

## Privacy

Your training and food stay on your phone. GymMane only goes online after you
sign in with Xiaomi, to read your Mi Band data from Mi Fitness. Your password
goes to Xiaomi's own page, never to GymMane. That page opens inside the app and
is wiped when it closes, and the sign-in is kept encrypted on the phone. The
other permissions are for the rest timer and its notification.

## Contributing

Bug reports, ideas and pull requests are welcome. For anything big, open an
issue first.

```bash
git clone https://github.com/markosbarkos/GymManeFork.git
cd GymManeFork
flutter pub get
flutter build apk --release
```

## Support

GymMane is free and will stay that way. A star or a clear bug
report helps a lot. If you want to buy me a coffee:

<div align="center">

<a href="https://ko-fi.com/inlitx"><img src="https://ko-fi.com/img/githubbutton_sm.svg" alt="Support me on Ko-fi" height="38" /></a>

<table align="center">
  <tr>
    <td align="center" width="130"><img src="docs/crypto/bitcoin.svg" width="22" alt="Bitcoin" /><br/><sub><b>Bitcoin</b></sub></td>
    <td><code>bc1qm0r4pg8nknnjh3a7n2t63ckafhsz8jdd6qer29</code></td>
  </tr>
  <tr>
    <td align="center" width="130"><img src="docs/crypto/ethereum.svg" width="22" alt="Ethereum" /><br/><sub><b>Ethereum</b></sub></td>
    <td><code>0x34b7A5552132cBca150Ae29c1E632faA49430e1a</code></td>
  </tr>
  <tr>
    <td align="center" width="130"><img src="docs/crypto/solana.svg" width="22" alt="Solana" /><br/><sub><b>Solana</b></sub></td>
    <td><code>DC8dNEUNJhWdtBHBZAn4FTheVC3W4PtkGhbazvtk17Jo</code></td>
  </tr>
  <tr>
    <td align="center" width="130"><img src="docs/crypto/monero.svg" width="22" alt="Monero" /><br/><sub><b>Monero</b></sub></td>
    <td><code>44SECMEf3rfV228kpy3Gs48wLmLXnq231gAMG7ULYoCWBWLYLHdwYV7YFkhMk31DR5P7SRAyRPyhkYaehtgEoajASz7qubq</code></td>
  </tr>
</table>

</div>

## License

The code is [GPL-3.0](LICENSE), with one [additional term](ADDITIONAL_TERMS.md)
under its section 7(b): works based on GymMane must credit it as "Based on
GymMane by InlitX". The exercise drawings were made for this version in the look
of [Workout Guide](https://github.com/bryllim/workout-guide) by Bryl Lim and
[Everkinetic](https://github.com/everkinetic/data), and are
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) like them. The
fonts use the SIL Open Font License. [CREDITS.md](CREDITS.md) has the details.
