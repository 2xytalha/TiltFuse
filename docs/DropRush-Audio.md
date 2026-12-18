# Drop Rush — Native arcade cues (0.12.1)

The original `bgm-32s.wav`, `glass.wav`, `combo.wav` and `whoosh.wav`
remain unchanged, including the music loop and existing match playback.
Ten new short effects are rendered as deterministic mono 44.1 kHz PCM
in memory and played by prewarmed AVAudioPlayers; no new audio assets,
undocumented system sound IDs, or dependencies.

| Cue | Trigger |
|---|---|
| Grab | Successfully grabbing a block (not tapping empty space). |
| Cross Blast | One or more exact four-block clusters in a resolution, once per resolution. |
| Damage | Losing a life in Endless Flow. |
| Level up | Normal numeric level increase in Endless Flow. |
| Stage up | Opening → Medium or Medium → Hard, instead of the normal level cue. No cue on hard-stage reminders. |
| Fever | Completing five Fever points in Blitz; not each partial bonus. |
| Countdown | Final five seconds of the Blitz match clock, once per remaining second. Regaining more than five seconds starts a fresh countdown. |
| Game Over | Any actual round-ending event, once. No replay when returning from background. |
| Record | The first time the current mode's personal record is exceeded in a run. |
| Start | Starting or restarting a run, not resuming it. |

Game and menu SFX preferences remain independent of BGM. Queued melodic
accents have a bounded wait so old cues cannot accumulate; short tactile
cues do not interrupt match playback. Pause, background, mute and
returning to the menu cancel gameplay cues. The result screen permits the
final damage and game-over sounds to finish. No rules, points, thresholds,
or countdown durations change.

CI tests verify the ten distinct PCM waveforms, fades, peak bounds, record
and countdown deduplication, Fever completion, difficulty stage/level
isolation and the result-audio policy. Test the actual loudness and
perceived sound quality on iPhone.
