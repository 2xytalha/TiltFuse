# DropRush! arcade audio

The game synthesizes 29 short effects in memory as deterministic mono 44.1 kHz PCM.
It prewarms separate players for interface and gameplay events. The four original
assets stay in the bundle. Music loops independently. Matches use glass.wav,
combo.wav and whoosh.wav. Glass pitch follows stage and rises by 3.5% for chains
of 2–4 and 7% for chains of 5 or more when the matching pool is available.

| Cue | Trigger |
|---|---|
| Grab | Successfully grabbing a block (not tapping empty space). |
| Cross Blast | One or more exact four-block clusters in a resolution, once per resolution. |
| Damage | Losing a life in Endless Flow. |
| Level up | Normal numeric level increase in Endless Flow. |
| Stage up | Opening → Medium or Medium → Hard, instead of the normal level cue. No cue on hard-stage reminders. |
| Fever | Completing five Fever points in Blitz; not each partial bonus. |
| Countdown | Final five seconds of the Blitz match clock, once per remaining second. Regaining more than five seconds starts a fresh countdown. |
| Game Over | Round ends without a record or a completed Daily challenge. |
| Record | First personal best during live play and the final record celebration. A completed Daily challenge plays its completion motif before the record cue. |
| Start | Starting or restarting a run, not resuming it. |
| Toss, land | Speed-sensitive throw and a short floor impact. Ignore block-to-block contacts and magnetic attraction. |
| Danger | Settled stack approaches the ceiling. Rearm after there is room to play. |
| Fly-in | A new bonus enters the screen. |
| Freeze, thaw | Ice spreads along the board edges, then cracks after five active seconds. |
| Paint | The Color Bomb recolors the board. |
| Frenzy on, Frenzy off | Seven seconds of triple points in Blitz. |
| Time added | A five-second Blitz pickup. |
| Mission, star | Mission completion and star credit. |
| Check-in | First active visit each UTC day. Follow with a star and any newly unlocked theme. |
| Theme unlock | Reaching a regular star threshold or seven consecutive visits for Aurora. |
| Color unlock | An additional color joins the Endless pool. A stage cue takes priority at a simultaneous transition. |
| Assemble | The blocks come together during launch. |
| Pause, resume | Manual pause and continue. |
| Daily complete | A completed Daily challenge. |

The SFX slider controls both player banks. Melodies within each bank share a
bounded queue. Pause and menu transitions stop gameplay cues, while the result
screen allows final damage and result sounds to finish. Backgrounding and
muting stop both banks.

CI checks PCM headers, fades, peak bounds, determinism, cue uniqueness, floor
and ceiling gating, pitch adjustment, records, countdowns and result playback.
Check perceived loudness and overlap with the music on a device.
