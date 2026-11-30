# Play this (CIRCUITS, branch layer-0.7)

Not released. Play it, then say "release" or what to change.

## Run it
```
git checkout layer-0.7
make run SAVE=fresh      # a new empty save in build/fresh-data; your own save is not touched
make run SAVE=continue   # go on with that same separate save
```
First start builds the engine and imports the assets (a minute or two). The old 2D look: `make run SAVE=fresh CLASSIC=1`.

## Ten minutes
1. Start a new game. Before job 1-1 a few idea cards open: what current, voltage and resistance are, with a small live demo on
   each. Next goes on, Skip closes them. "How it works" on the ticket (or I, or LT on a pad) shows them again any time.
2. Play 1-1 to 1-3 on the bench: wheel zooms, a drag does one thing, right-click removes, Shift+wheel changes a value.
3. Then try the repairs (chapter 9). In a campaign they open after 6-7; to go straight to one:
   `make run SAVE=fresh LEVEL=R-1` (or R-2, R-3; any job id works the same way, e.g. LEVEL=3-2).
   - R-1 cassette player plays slow. Measure the motor, fix the part that sets its speed.
   - R-2 CD player is dark. Measure the laser current, fix it.
   - R-3 television: read the safety card, discharge the tube and the filter capacitor, then fix it. The bench refuses
     anything unsafe.

## What is new since 0.6
- Leads hang as ropes: they lie on the mat, go over the case wall once, and no longer pass through instrument cases or boards.
- Idea cards before every job that brings in something new, chapters 1-6 and the repairs (46 + 8 cards, live demos from the engine).
- Repairs chapter: a cassette player, a CD player and a television, each with its own fault, a wrong fix that stays broken and the
  reason why, and the gadget working again when it is right.
- Camera: the wheel only zooms; one drag does one thing. The board fills more of the view.
- Ticket and result cards: shorter, never shrink their text, no raw names; a part that burns smokes on the bench.
- Fixed wrong lines in the job texts (the LED line in 1-1, the base current in 5-1, the rails in 6-1 and 6-6), and hints no
  longer give the answer.

## Known rough
See the end of this file (filled in at the hand-over gate).
