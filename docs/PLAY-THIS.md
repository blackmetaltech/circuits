# Play this (CIRCUITS, branch layer-0.7)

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

## What is new since 0.6
- Wires: leads hang as ropes, lie on the mat, go over the case wall, and no longer pass through instrument cases or boards.
- Repairs (chapter 9): a cassette player, a CD player and a television, each with its own fault, a wrong fix that stays
  broken with the reason, and the gadget working again when it is right.
- Idea cards before every job that brings in something new: chapters 1-6 and the repairs, with live demos from the engine.
- Camera: the board fills more of the view; the wheel only zooms; one drag does one thing; the camera never ends up inside or
  behind an instrument.
- The television's safety card is a centred card over a dimmed bench until you have read it. Zoomed in so far that the parts
  bin leaves the screen, a Parts bin key (2) brings it back. Test points name themselves under the meter. The schematic (Tab)
  draws chips and op-amps as boxes with named pins.
- Cards: the ticket scrolls instead of shrinking and stops above the parts bin; the repair card stays clear of the
  instruments; text keeps its size when you resize the window; Next on the idea cards stays in one place.
- Fixed wrong lines in the job texts (the LED line in 1-1, the base current in 5-1, the rails in 6-1 and 6-6), and hints no
  longer give the answer.

## Known rough
- Art: the look audit scores the jobs 5.1 of 10 on average against a target of 7; no job reaches 7. The repairs score 5-6.
- Wires: leads rest in calm curves on the mat, the board and each other, and no lead goes through an instrument. Still wrong: the red
  lead on R-3 bends in square steps into its cup; the mains flex has no plug at the isolation box, and on 4-1 the blue flex crosses the
  parts; on 3-2 the scope probe's cable loops outside the case's left wall and runs tight round the button; on 5-1 the yellow lead curls at
  the case rim; on R-1 the black lead lies on the board's wires and over the tray's front label. When a probe or meter lead is moved, its
  cable now stays on screen (the old line follows the tip) until the new curve is laid. Moving the scope probe far (over about 6 cm) now lays
  its cable again (Q37 fixed); while you keep dragging, the cable is a stretched copy of its old line, which can cross the button or the
  case wall, and the new curve appears once your hand is still. The wire check fails 24 of 850 checks, none of them a lead through an
  object by more than 0.58 mm. Art read of the leads: 5 of 10.
- R-3: the isolation box now stands left of the tray with its plate to you; the parts bin is right of the tray. The repair card now docks left under
  the ticket on R-1, R-2 and R-3 and covers no instrument, parts bin or board at 1280x800, 1920x1080 and 2560x1440; the ticket above it
  scrolls.
- On a long ticket the scrollbar sits over the price.
- Chapters 7 and 8 are not built: the campaign goes from chapter 6 to the repairs.
- Hand-played to a pass by mouse and key: 1-1, R-1, 3-2, 2-3, 4-1, 5-3, 6-2, R-2 and R-3 (1-1, 3-2 and R-3 again on 12-01 after the new
  lead shapes). Not hand-played: the other jobs. The automatic flows
  reach a pass on all 33 jobs and check every result against the engine. Pad and touch were not played by hand.
- On 3-2 the idea card's demo uses 4.2 V, 2.1 V and 16 kohm; the job has 5 V, 2.5 V and 10 kohm. The first resistor on 3-2
  lands behind the arcade button in the first view. Some idea-card labels overlap their pictures (6-2 card 1, 2-3 card 2).
- The title still says v0.6.0 (set at release).
