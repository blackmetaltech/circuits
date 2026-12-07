# Play this (CIRCUITS 0.7.0, branch layer-0.7)

Not released. Play it, then say "release" or what to change.

## Run it
```
git checkout layer-0.7
make run SAVE=fresh      # a new empty save in build/fresh-data; your own save is not touched
make run SAVE=continue   # go on with that same separate save
```
First start builds the engine and imports the assets (a minute or two). The window opens at 1000x640; resize it as you like,
the text follows the window. Other options:
- `make run SAVE=fresh LOW=1`: the lighter renderer on the integrated GPU.
- `make run SAVE=fresh CLASSIC=1`: the old 2D look.
- `make run LEVEL=3-2` (any job id, or R-1 to R-7): open one job straight away; that run does not touch any save.

## First ten minutes
1. Title: Jobs. Before job 1-1 three idea cards open: what flows in a circuit, how a resistor holds current back, why an LED
   needs a resistor. Each has a small live demo (try the cell and resistor buttons). Next goes on, Skip closes them, "How it
   works" on the ticket (I, or LT on a pad) shows them again any time.
2. 1-1, the torch: Open the case, click a part in the bin to take it, click a hole to put it down, Wire to join legs, then
   Power and Test. Wheel zooms, right-drag turns the view, middle-drag pans, right-click on a part removes it, Shift+wheel on a
   part, or on the part in your hand, changes its value.
3. Go on to 1-2 and 1-3.

## Then a repair
In a campaign the repairs open after chapter 6. To go straight to one: `make run LEVEL=R-1` (or R-2 to R-7).
- R-1 cassette player plays slow. Measure the motor, fix the part that sets its speed.
- R-2 CD player is dark. Measure the laser current, fix it.
- R-3 television: read the safety card, discharge the tube and the filter capacitor, then fix it. The bench refuses anything
  unsafe and says why.
- R-4 boombox: one speaker is silent. Measure each side, find the open coupling capacitor, fit one of 470 uF or more.
- R-5 handheld game: it plays, then dims and restarts when the sound comes on. Measure the battery, fix the contact.
- R-6 video recorder (mains): read the safety card, the set stays behind the isolation box. The fuse has opened; find out why before you replace it.
- R-7 pager: it stays silent. Measure the converter, find what starves the switch of base current.

## What to try, in this order
1. R-7, then R-4: the two with the clearest before and after. Measure first, fit the part, press Test.
2. R-5 and R-6: try a wrong fix first (on R-6, replace only the fuse) and read why it stays broken.
3. 6-7, the exam: work the three predictions from the card, lock them, then build and let the bench mark you.
4. 4-4, your own 3.3 V rail: the board is empty; the panel on the case says what it must give.
5. Any job: hold a lead with the Scope probe or Meter leads tool and drag it. The cable lies down on the mat and does not cross the case.

## What is new since 0.6
- The look: leads are ropes that lie on the mat and go over the case wall; instruments, cases and the parts bin are redrawn;
  the work view puts the board first (key 1 shows the whole bench).
- Chapter 6, Op-Amp Alley (6-1 to 6-7), and seven repair jobs on old gadgets (R-1 to R-7).
- Idea cards before every job that brings in something new, with live demos from the engine.
- Camera: the wheel only zooms; one drag does one thing; the camera never ends up inside an instrument.
- Ctrl+Shift+wheel steps a part's value by ten.
- Play fixes from hand play H1 to H55 (see the CHANGELOG).

## Known rough
- No coach UI in the new look (H51).
- The meter's range knob can only be reached in view 5 (H55).
- On R-5 and R-7 the "SERVICE TRAY" label is partly covered and the toolbar runs over the meter's buttons.
- On R-6 the scope ground lead sometimes logs "no clean curve" while you drag it.
- Art: the look audit scored 43 views at a mean of 7.0 in round 4. 4-4, 6-6 and 6-7 were under 7 then.
- Chapters 7 and 8 are not built: the campaign goes from chapter 6 to the repairs.
- Hand-played to a pass by mouse and key: 1-1, R-1, 3-2, 2-3, 4-1, 5-3, 6-2, R-2 and R-3 (1-1, 3-2 and R-3 again on 12-01), then R-4,
  R-5, R-6, R-7, 6-7 and 4-4 on 12-07 and 12-08. The automatic flows reach a pass on every job and check every result against
  the engine. Pad and touch were not played by hand, and not at all on R-4 to R-7. Nobody has listened to the sounds.
- On 3-2 the idea card's demo uses 4.2 V, 2.1 V and 16 kohm; the job has 5 V, 2.5 V and 10 kohm. Some idea-card labels overlap
  their pictures (6-2 card 1, 2-3 card 2).
- On a long ticket the scrollbar sits over the price.
- The wire check: see docs/look2/audit-1206/BUGS.md (W1, W2) for the leads that are still not clean.
