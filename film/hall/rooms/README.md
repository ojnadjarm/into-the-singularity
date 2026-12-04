# A room composed by hand (A14, T2186): `rooms/<id>.py` with `dress(room, kit)`, pieces from `passage.py`

The frame `test_dress` leaves (frozen): under 2.2 m over any floor nothing stands more than 4 cm off a box, and the
same 2.2 m over every box's top (a rock at 3 m bars 2.7..5.2 m over it). No piece lies on a floor that is not the
room's own box (a chamber cell's floor is the chamber's). Every bare face needs a stone within 2 cm: `lunette` and
`band` lay a backing. So the wall is relief to head height and architecture above it: everything jetties at 2.2 m.

## Pieces (m)
- `lower`: plinth 0.32; strips by kind: `wall`, `pier` (pilaster, 2.6 cm proud, pale, base and cap), `shaft` (7 cm
  colonnette), `sunk` (a blind arch's dark field), `shut` (walled-up doorway, small pale courses), `open`.
- `ledge`: string course at 2.2, 0.15 out, 0.125 high, chamfered under, stones 0.6 long. Above it the wall stands
  0.10 out (`JETTY`); arches spring at 2.325 (`SPRING`).
- `arch_head`: two orders of voussoirs (0.13, 0.07), hood mould and label stops round a dark tympanum; `bars`
  mullions, `gone` a share fallen, `shut`. `lunette`: the upper wall round the heads; `pushed` stones askew.
- `vault`: diagonal ribs (0.13 x 0.15) to a boss, four webs in courses, rise 1.3 (a pointed arch rises at least half
  its span); `corbel` under each foot. Under rock: `ceiling` (stone beams 0.16 x 0.18 every 0.5, slabs) and `band`.
- Ruin: `pried` (askew courses over a dark plate), `dead_root` (plain loft), `creep` (flat strap root), holes in
  `vault`/`ceiling`. Fallen blocks at a wall's foot need a collider: not possible here, ask for a box.
- Free arches (`raft.py` `arch`): 0.24 thick across a 3.2 nave (R 1.9), 0.18 between pillars 1.7 apart (R 1.0), spring
  2.45. `flags`, `threshold`, `flakes`: only on the room's own floor boxes. Bodies he holds: oak or stone, iron bands.

## Composing, from where he stands (his start, pitch 0)
1. Stone is dark: `DARK` 0.38 times every tone, then a wall's `gain` paints the zones: 2.4..2.6 where the cold key lands,
   0.18..0.3 beside his lamp. Lit pixels few and crisp: a wide tone range (0.6..1.3) in the lit patch is the sharpness.
2. The cold key enters through the goal (door, break in the ceiling) and draws its shape on stone; 600..3000 W.
3. The flame is a cage lantern hung behind and over him, off any wall (on a wall it is held dim): his shadow leads.
4. The bounce floods a shut cell: scale it (`blink.gd` `SHUT` 0.1). In a 2 m cell his own lamp is a second key.
5. The detail goes above 2.2 m and at the goal; pale against dark at every edge the key touches.
6. Check: `dress.py <id>`, `python -m unittest test_dress`, `tools/art_sheet.sh out.jpg <id>`: dark 75..88 %,
   sharp >= 0.8, then look at it.

## Bent rooms (`bent.py`, T2205): the bend must be the thing seen
- The stone is dark and banded: `band=(every, gain, dim)`, one pale course in three (2.6 against 0.3), one pale row of
  flags in two: the lines the bend curls. Uniform stone hides it.
- A bowl is a cone of w: a lean a unit of w (`sz`) only tilts the lines, as a slope would. `cz` (m a unit of w squared,
  `keys` 7) makes the courses rise either way from his w: they curve, the wall reads as a bowl's side.
- The cold key rakes the whole length the lines run (the bowl: from over his start to the far wall's foot; the twist:
  over his shoulder down the bore's floor), under the ribs' feet (2.26), 600..700 W; dark stays 75..88 % from his start.
- The twist's key is thin (reach under 1.5): a thick one is shadowed at the mouth by the bore's rock beside the cut.

## The ruin kit (T2307)

After a room's own `dress()`, `ruin.apply` lays the kit by rule (`ruin.RULE`): wear on its stones, bays (responds,
strings, corbel tables, figures in aedicules, blind lancets) on free walls over 2.2 m, chains and dead roots from its
ceilings, broken courses under its lips, worn noses on its steps, chunks adrift where he sees out. A room changes the
rule with `RUIN = {...}` in its `rooms/<id>.py` (`{"statues": 0}`, `{"cut": 50_000}`); it never places a kit piece by
hand. The chamber and the hall get it from `export.py` (`RUIN`, `ruin.over`). Check: `python -m unittest test_ruin`.

## The breach (T2322)

`breach.py` opens every room's shell by rule before it is dressed (roof gone but over a fifth of the plan and under a
shaft's or a moon's light, walls sheared in lumps, never under a 1.1 m sill; the game's colliders stay whole). A piece
your `dress()` lays over what is gone is swept; `BREACH = {...}` in `rooms/<id>.py` overrides `breach.RULE`.
`./export.sh` builds every pack: chamber, hall, boxes, dressed rooms, growth, fortress.
