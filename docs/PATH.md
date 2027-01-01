# The realistic look, inside

`light=real` follows single paths of light backwards from the camera. This page is for whoever changes that code. How to use it is in [FILMS.md](../FILMS.md), and how it runs on a graphics chip is in [CHIP.md](CHIP.md).

## Where things are

| File | What it does |
| --- | --- |
| `src/path_math.om` | Random points, angles, powers, all in 32 bits |
| `src/path_tree.om` | Builds the triangle tree and finds the nearest triangle |
| `src/path_way.om` | Is the way to a light free? Glass lets a part through |
| `src/path_sky.om` | Light from all around as one map, and how to choose a direction from it |
| `src/path_scene.om` | Takes the corners, directions and materials from the editor's scene |
| `src/path_dye.om` | The colors that a model has at its points |
| `src/path_skin.om` | Surface patterns as formulas in space, and where each corner is in them |
| `src/path_wear.om` | Puts a pattern on the surface at hand |
| `src/path_round.om` | Splits the triangles of round things until their corners are too small to see |
| `src/path_land.om` | The far hills and the evening colors behind a written scene |
| `src/path_ground.om` | The ground and the sea of a written scene |
| `src/path_grass.om` | Blades of grass, worked out while a ray passes |
| `src/path_water.om` | Waves, rings of drops and wakes on water |
| `src/path_lamps.om` | Which lamp a place should ask |
| `src/path_learn.om` | Learns, before the picture, from where light comes to each place |
| `src/path_surface.om` | How a surface gives light back |
| `src/path_leaf.om` | Light that goes through a leaf |
| `src/path_trace.om` | One path, from the camera to its end |
| `src/path_clean.om` | Noise filter, halo, film curve |
| `src/path_mend.om` | The filter's last step: dots that stick out from all pixels around them |
| `src/path_more.om` | How sure a pixel is, and which pixels get more samples |
| `src/path_vault.om` | Smooth colors for the painted sky of a written scene |
| `src/path_room.om` | The sunlit room: where rays meet its walls, window and boards, and what is outside |
| `src/path_inside.om` | Light in that room, and the places the sun lights |
| `src/path_mist.om` | Mist, and light seen in the air |
| `src/path_frame.om` | One whole picture, shared by several programs |
| `src/studio_finish.om` | Metal, glass and glow in a project |
| `src/studio_nature.om` | Patterns, grass, wind, water, mist and light in the air in a project |

The editor's own renderer is not touched. Only `bowerbird-still` contains these files.

## The path

1. A ray starts at the camera. Its place in the pixel, its place on the lens and its moment while the shutter is open come from the random points.
2. The tree gives the nearest triangle. The round stage, or the sea of the coast scenes, is a plane that is worked out directly. `floor=off` takes the stage away (`pc_rule 2`), but no ground, sea or room.
3. At a surface, one ray goes straight to a light. A direction of the sky map is chosen by how bright it is, so the sun makes no noise. A glowing triangle is chosen by how bright and how near it is (see Lamps). When both exist, each gets half of the rays.
4. The path then goes on in a direction that suits the surface. Light found this way and light found by step 3 share the credit by their chances (Veach's power rule), so nothing counts twice.
5. From the third bounce on, dim paths end by chance and the others count for more. A path ends after 14 bounces at the latest.

**Surfaces.** A matte body, over it a rough mirror (GGX with Smith's shadowing, visible tiny mirrors only), over it a lacquer. A small table, worked out at the start, tells how much each layer gives back. It returns the light that a simple rough mirror loses, so a white object in white light stays white.

**Glass.** Light turns back or goes through by Fresnel's exact formula and bends by Snell's law. Inside, it loses color with distance. A fifth of the rays turn back at the first wall even where fewer should, each worth less, so that a lamp mirrored in glass is not a handful of dots.

**Round things.** `round_scene` splits a triangle while one of its sides bends by more than a fifth of a pixel. A side that does not is finished: in the next round its two ends are the same, so the answer would be the same. Triangles with three finished sides are only copied. In one scene with many round things this took the splitting from 250 to 53 ms, and the picture is the same to the byte.

**Sky out of focus.** A blurred star is a wide faint disc that few samples find. The first sample of a pixel that reaches the sky looks at it 16 more times, through other places on the lens and at other moments. If the brightest is more than twice the darkest, each later sample looks 12 more times. In one chess picture with 32 samples this took about 7 percent more time and turned ragged stars into round ones.

**What is left out.** A light seen through glass from a matte place is taken straight through, without the bend. So glass throws a tinted, lighter shadow, but not the bright curved lines that a real wine glass throws on a table. A matte place sees polished things a little less polished, and a single sample may add only so much light after the first bounce. Both keep single bright dots away and lose a little light. The tests run without the second one.

## Lamps

The glowing triangles stand in a tree. At each fork `find_lamp` weighs both halves with `lamp_worth`: their light, divided by the square of the distance, times how high they stand over the surface. Then it takes one by chance (after Conty Estevez and Kulla). A half that is all below the horizon is never taken. Different objects part before one object is split, so that a small lamp does not share a branch with pieces of a huge one. `share_of_lamp` walks the same way down and gives the chance of a triangle that a path has met by itself. For light in the air, `lamp_worth` uses the distance from the whole ray.

## Learning where light comes from

In a room most light comes back from one bright patch or enters by a window. A path that leaves a wall finds those only by luck. So `learn_light` first sends paths through the picture, a twelfth as many as the picture has samples and at most 200000, in four rounds. Each round uses what the ones before have found.

Space is cut into cells, about a ninth of the distance from the camera wide, one for each of six ways a surface can face. A cell keeps the light that came from each of 256 directions of equal size. `settle_cell` adds a part of the cells and directions beside it. In the picture half of the paths leave a matte surface in a learned direction. `weigh_surface` gives the chance of both ways together, so the mean stays the same.

A cell also knows how much light paths find from there on. `worth_going_on` compares that with what the first surface of the path gets. A path that will bring little ends by chance and the others count for more (after Vorba and Krivanek). Without this, few paths carried very much, and a dim wall was full of bright dots. Where lamps give less than a fifth of the light, a surface asks them once and not three times.

After the first round, learning stops when lamps and sky, asked directly, give more than six tenths of the light. Then the picture is drawn as if there were no learning.

On the graphics chip both are one table each, `pl_node` and `gl_way`, because the chip has room for 39 tables in all. They are read only while the picture is drawn. Learning writes, so the processor does it before, and its sums are added in the order of the paths to give the same bytes.

## The ground of a written scene

`bowerbird build` paints the ground as a plate just below the app's floor, and at night as low hills. Both suit the quick look only. `find_ground` finds them by name (`Ground: grass`, `Ground: band 2`, `Sea`) and by their height, hides them, and takes the plate's color back from the paint. The app's round floor then becomes the ground, with boards, slabs or tufts worked out from the place. `Sea` turns on the sea of the coast scenes. At night the sky and the moon of a written scene give four tenths of their light, so that lamps count.

Behind the ground stand two rows of low hills, worked out from the angle alone, so they cost nothing. They take the color of the ground and the light of the sky behind them. Boards and slabs have no hills. In the evening the sky picture is tinted gold near the ground and violet high up. A sky that somebody made is left as it is.

In a written scene at night, or in any picture with less than `sky=100`, most of the light comes from small lamps. There the first matte surface asks for light three times, and four of five questions go to the lamps. `even_odds` counts the three questions too, so the brightness stays the same.

At clear glass a few samples of a pixel turn back and see something else than the rest. In written scenes, and with `sky=` or `bright=`, those samples take the filter's guide of the sample before. Otherwise the filter saw edges where there are none, and left grain on everything behind glass. Older projects keep their pictures to the byte.

## Grass

No blade is stored. The floor is a sheet of square cells, 8.5 centimetres for a meadow, 11 for dry grass, 6 for a lawn. `grass_ahead` cuts the ray to the part below the tallest blade and `walk_cells` goes from cell to cell. The number of a cell chooses 12 blades from `pg_table`, and `four_blades` tests four at once.

Seen from the side, a blade is the curve x = k y^2. A straight line meets it where a quadratic is zero, so one square root is enough. The width goes from full at the root to nothing at the tip. Root and tip stay inside the cell in any wind, so the cells beside it need no look. Far away, a blade is made as wide as four tenths of a pixel, or it would only make noise. There the cell cuts a little off its sides.

From 22 to 42 units away the blades get lower and end, and the floor takes their mean color. Wind is two long waves that run over the field, so neighbors bend together. A road, a pond or a plate that covers the ground keeps the grass away: `cut_grass` looks down once at each of the 512 by 512 places. Things that move do not cut it.

A blade gives back 64 percent of its light at the front and lets 36 percent through, a little yellower. `leaf_gives` is that for light from a lamp or the sky, `leaf_through` for the way on. Both use the same chance, so they share the credit as in step 4.

**On a GPU.** Needed: `pg_table`, `pg_rule`, `pg_ink` and `pg_bare`, all read only. `pg_hit`, `pg_ray` and `pg_work` belong to one path. `know_cell` only remembers what `cell_weather` gives, so call `cell_weather` and leave the memory out. The order is: nearest triangle, floor, then `blade_first` with the nearer of both as its limit. `grass_in_way` goes behind every `way_blocked`.

## Water

The surface stays flat. `water_slope` gives its slope at a place, and that turns the normal, so everything that is mirrored bends with it. The slope is a sum of formulas of place and time. No picture needs the one before.

- Seven plain waves that cross. Calm, ripples and waves differ in size and steepness.
- Rain: each cell of a grid, 1.15 units wide, gets one drop after another, each at another place and moment. A ring is a packet of about three waves that runs outward and fades. Its waves are as steep as 1.1 at first and about 0.4 after a second, so that it shows by night too. It is gone before it is wider than a cell, so nine cells are looked at. Rain has two such grids, heavy rain three.
- Wakes: `ready_wakes` finds the things that reach through the water, and where each was during the last 3.2 seconds, every second picture. From each of those places a ring has been running outward since. Together they make the wedge behind a boat. Parts of one boat count once.

`surface=water` on an object does the same on its upper side. There the color of the object is the color of the depth.

**On a GPU.** `pw_wave`, `pw_rule` and `pw_ring` are read only. `pw_slope` belongs to one path. `water_slope` replaces `load_sea` where `pw_rule` 0 is 1.

## Surface patterns

Each pattern is a formula in space, as if the thing were cut from a block of the stuff. So nothing is stretched and there is no seam. `sk_take` gives every corner its place in the block, from the object at rest. When the object moves, bends or is split into smaller triangles, the pattern goes along. The grain runs along the longest side, except that bark goes upwards. The size of the grain grows with the root of the size of the thing.

`sk_look` gives for a place: height, how bright, how rough, metal or not, joints, sparkle. `sk_dress` asks three times, at the place and a small step along two directions of the surface. The differences in height tilt the normal. After a matte bounce it asks once and leaves the bumps out. Bricks and threads are flat things, so they are laid on the two directions that the surface faces least. On a ball this gives a visible change of direction, but no stretching.

The color of the object is multiplied by the pattern. `natural_inks` has the usual color of each stuff. It is put on the object when the pattern is chosen without a color.

**On a GPU.** `sk_corner` and `sk_cut` are read only. `sk`, `sk_at`, `sk_way` and `sk_flat` belong to one path. The ten `sk_*` pattern functions only use `cloud`, `sk_dot` and `ease`. Water is pattern 11 and goes to `wet_surface`.

## Mist and light in the air

Only the way from the camera to the first surface goes through mist. `mist_over` runs when a path has ended. It weakens the light of the path and adds the light of the mist.

- Far mist gets thinner with height. Its depth has an exact formula.
- Ground mist lies in banks that drift. It is looked at in six places on the way.
- Both give the light of the sky just above the horizon, so the far ground runs into the sky.
- Light in the air: one place on the way asks one lamp, or the sun, as a surface would. Near a lamp, places close to it are more likely (Kulla and Fajardo). So lamps get a glow, and windows and trees cut beams. The sun counts a sixth of what it should, or one setting could not serve both.

This light has no surface color, so the filter for surfaces would harm it. It has four sums of its own and four rounds of a simple mean that respects distance. `lay_mist` adds it before the halo.

What is seen in mirrors and behind glass has no mist.

**On a GPU.** `pm_rule` is read only. `pm_ray` belongs to one path. `pm_sum` is one more output for each pixel. `mist_over` comes after the last bounce and uses the random pairs that follow.

## A sunlit room

`room sunlit` puts a box with a window around the scene. It has no triangles. `room_ahead` works out where a ray leaves the box and whether it meets one of ten small boxes: frame, sill and skirting. A camera outside looks in through the wall before it. For light all walls are closed.

A path alone finds the sun in a room only by luck. So each place asks three questions:

1. Does the sun shine here?
2. What does the sky send through one place in the window? This shares the credit with the path's own way.
3. What comes back from one of the 4096 places the sun lights? `light_spots` works them out before the picture, by sending the sun at the window's frame (after Keller). They are the same in every helper program.

For the third question `pick_spot` weighs 8 of the places, spread evenly over the window, by how much light each would send if nothing were in the way. It asks one of them, the better ones more often, and divides by that chance (Talbot and others). So the mean stays and few questions go to places behind a corner.

A place nearer than 0.3 to a spot would get too much from it, so there the path itself brings the light. `room_asked` keeps the last place that asked. If that was far enough away, the sunlight here is counted already and only the shine of the surface is added.

What comes back from glass and mirrors, and light that glass bends onto the floor, is not in the spots.

At night the lens is opened 3.6 times.

**On a GPU.** `pick_spot` is the same text on both sides; `rm_try` belongs to one path. `rm_rule`, `rm_box` and `rm_spot` are read only once `light_spots` has run. It can stay on the processor: it follows 4096 rays. `rm_hit` and `rm_last` belong to one path. `room_ahead` has no table to walk through and no loop longer than ten.

## Smooth skies and steady glass

- The painted sky of a day is made of 14 strips, each with one color. `paint_vault` lets color and tilt go over from the middle of one strip to the next. A sky whose strips were moved stays as it is.
- The evening sky is a picture with 256 steps for each color. `dusk_smooth` mixes 16 places in fine numbers, for rays that look at the sky. The light it gives is gathered as before.
- A lamp in glass or in polished metal is a line much thinner than a pixel, and few samples meet it. Pixels that show such a surface get more samples in rounds that double, up to 16 times the usual number. See below.

**On a GPU.** `pv_row` is read only. `sky_dusk` was read before already. 
## Where more samples go

`src/path_more.om` decides. After each round `settle` writes down how far a pixel may be off, twice. Place 15 is what the spread of its samples says. Place 14 is what its two halves say: they are two pictures of the same pixel, so their difference is its error. At a sharp edge the second is far smaller, because the samples lie evenly over the pixel.

`doubt_about` turns the spread into a share of what the eye would see, 1 percent of the way from black to white. Glass and polished metal go through one more round always. After that a pixel takes part when the nine pixels around it are unsure on average, not when it is unsure alone: a pixel whose few samples all missed the lamp seems sure, and stopping there would make glass too dark. After a round the sums are brought back to the usual number.

The filter takes the smaller of the two, where the halves of the nine pixels around count as well (`trusted`). Until now it took the spread alone, took sharp glints for noise and smeared them. A step that gave every outline the mean light of nine pixels did the same and is gone. With 512 samples the filter made a bottle worse, from 1.69 to 3.49, and now it leaves it at 1.70.

Measured at 480 by 270 with 32 samples, against 16384 samples: a perfume bottle from 6.07 to 3.03, and with the old way and as much time 4.84. Rain from 1.84 to 1.15, a lantern from 4.83 to 4.11. The bottle takes nearly three times the processor time, rain not quite twice, the lantern the same. On the graphics chip the glass example takes as long as before.

**On a GPU.** A round is `chip_round` with `cp_rows 6` as its number. Before its samples each pixel asks `wants_more`, which reads the nine pixels at place 16 or 17 of `pq_sum`. A round writes the other of the two, and pixels that do not take part copy theirs, so the order of the pixels does not matter. `cp_kept 9` holds the light of the first half while a round goes over several launches.

## Dots that the filter left

Where two walls meet, a pixel shows both. No neighbor faces the same way, so the rounds of the filter found nobody to share its noise with, and a dotted line stayed along the corner. In grass the same happened to single pixels.

`faces_many` tells how far the directions in one pixel spread: their mean is shorter than one of them. Such a pixel takes light from neighbors that face any of these ways.

After the rounds `mend_edges` goes over the picture once. For each color, no pixel may be brighter than the second brightest of its eight neighbors, or darker than the second darkest. A thin line passes, because it goes on in two of them. `noise_at` tells how much chance alone explains, from the samples of nine pixels. What sticks out much further than that is real and stays.

Measured at 480 by 270 with 32 samples, against 16384 samples: dots per 10000 pixels in a dim room from 65 to 24, in grass at night from 16 to 10. The error of the whole picture went from 7.09 to 6.92 in the room and from 4.64 to 4.99 in the grass, which is a little softer now.

**On a GPU.** `do_nine` in `src/chip/on_clean.om` runs as one launch before each round. It writes places 2 and 3 of `sh_rest`, which nothing else needs by then. `do_mend` in `src/chip/on_clean.om` runs as one launch after the last round. It reads `sh_light` and the sums of the samples, and writes `sh_light_to`. What `faces_many` says lies beside the surface color, in `sh_color`.

## Random numbers

They depend on the pixel, the sample and the number of the picture, and on nothing else. Pair `k` of a pixel is a (0,2) sequence, the first two sides of Sobol's, shuffled for that pixel and pair (Laine and Karras). Any program can draw any row of any picture and gets the same bytes.

## Data

All inner arrays are flat and hold 32-bit floats or 32-bit whole numbers. A pointer never appears, only an index.

| Array | Per | Numbers |
| --- | --- | --- |
| `pt_node` | node | 24: least and most x, y, z of four boxes, four at a time |
| `pt_child` | node | 4: a node, a leaf block with the top bit set, or `PT_NONE` |
| `pt_block` | leaf block | 36: corner, first side, second side of four triangles, x4 y4 z4 each |
| `pt_shift` | leaf block | 36: how these change until the shutter closes. Only when something moves |
| `pt_ids` | leaf block | 4: which triangles they are |
| `pt_corner`, `pt_move`, `pt_facing` | triangle | 9 each: corners, their movement, smooth directions |
| `pdye_corner` | triangle | 9: the colors at its corners. Only when an object has such colors |
| `pt_owner` | triangle | 1: its object |
| `sk_corner` | triangle | 9: where its corners are in the pattern. Only when an object has one |
| `sk_cut` | object | 5: which way its longest side goes, one over the size, place in the stuff |
| `pg_table` | four blades | 44: root x and z, facing x and z, height, lean, how far it may lean forward and back, width, tint, whether it grows. 768 rows, made at the start |
| `pg_rule`, `pg_ink` | picture | 16 and 9: size of a cell, height, width, share of blades, wind, time, and the three colors |
| `pg_bare` | place | 1 byte: nothing grows here. 512 by 512 places, 5 centimetres each |
| `pg_known`, `pg_cell` | cell | 1 and 8: numbers of cells already met in this picture. Only saves time |
| `pw_wave`, `pw_rule` | picture | 28 and 8: seven waves; time, rain, color |
| `pw_ring` | ring of a wake | 5: middle x and z, radius, slope, width. At most 768, made for each picture |
| `pm_rule`, `pm_ray` | picture, path | 8 and 7: how thick each mist is; the ray from the camera and where it ended |
| `rm_rule`, `rm_box` | picture | 12 and 60: sun and sky outside, the ten boxes of frame and skirting |
| `rm_spot` | picture | 36864: 4096 places the sun lights, each place 3, direction 3, color 3 |
| `rm_hit`, `rm_last`, `rm_try` | path | 4, 4 and 4: which wall was met; the last place that asked a spot; the way to a spot and its square |
| `pv_row`, `pv_strips` | picture | 128 and 2: height and color of each strip of the painted sky |
| `pc_glassy` | pixel | 1 when it shows glass |
| `pm_sum` | pixel | 4: light in the air, distance. Only when there is mist |
| `pt_made` | object | 16: color, metal, roughness squared, coat, its roughness squared, glass, bend, glow in three colors, brushed, what glass takes in three colors |
| `pk_map` | cell | 3: light from that direction, 512 by 256 cells of equal size |
| `pk_rows`, `pk_cols` | cell | 1: running sums that choose a cell, with `pk_row_from` and `pk_col_from` to start the search |
| `pl_tri` | glowing triangle | 1: which one |
| `pl_node` | node of the lamp tree | 7: middle, half its diagonal squared, light, half its diagonal, and as bits the first of its two halves or a triangle. After the nodes, for each triangle, the turns from the top to it. `pl_turns` tells where those begin |
| `gl_way` | learned cell | 259: its name as bits, mean light from there on, share of the lamps in it, running sum of the light from 256 directions. 8192 cells |
| `gl_sum`, `gl_mean`, `gl_spot` | learned cell | 256, 3 and 5: what came from each direction, sums of light, where the cell is. Only while learning |
| `ps`, `pf` | path | 40 and 24: the state of the one path in work |

The tree is built with 16 bins on each side by surface area, then folded so that each node has four children. When things move, every box covers the way from start to end.

On the graphics chip every ray has its own `ps`, `pf`, `pt_ray` and `pt_hit`. Everything else is read only while a picture is drawn. `one_bounce` is one step of a path and keeps nothing outside those four, `pc_met`, `pc_guide` and the count of random pairs.

## From samples to a picture

Each pixel keeps 14 sums and 4 notes about how sure it is: light, its square, and the color, direction and distance of the first surface that is not a mirror, seen through any mirrors and glass before it. The light is divided by the surface color. Five rounds then take the mean with neighbors 1, 2, 4, 8 and 16 pixels away. A neighbor counts less when its color, direction or distance differs, or when its light differs by more than the noise explains. One pixel alone says little about that, because a lucky sample makes it bright and it would then keep its light for itself. So before each round `doubt_row` works out the mean of nine pixels: these means may differ by 4 times the noise, the pixels themselves by 20 times. After a round neighbors share the same samples, so their mean is less sure than it seems. Where the picture was drawn with learned directions, light comes by way of walls and changes slowly, and there the noise left counts twice. That cut the noise of a sunlit room with 32 samples by a fifth. The surface color is multiplied back in, so textures and outlines stay sharp. Bright lights get a halo, and a curve like that of film brings the result to screen values.

## Exit codes and tests

`bowerbird-still` and `bowerbird shot` end with 48 when there was not enough memory for a realistic picture, and with 2 for a word they do not know.

`sh build.sh --light` runs the proofs. The answers come from formulas that the renderer does not use:

| Check | Allowed difference |
| --- | --- |
| A white object in even white light cannot be seen: matte, lacquer, two metals | 1.2 percent |
| The same for clear and for frosted glass | 0.1 percent |
| A matte plate under a glowing ball, under a dark ball, and under a bright round patch of sky | 0.003 of the light, for the patch 0.002 |
| A lamp with colours at its points, seen, asked, and by the light that it gives a plate | 0.05 of 4, 0.05 of 4, 0.006 |
| A spark 50 times smaller and 2500 times brighter than that ball | 0.003 of the light |
| The same plate with a ball in front of the patch | dark |
| A ray through a glass slab leaves in its old direction, moved aside by Snell's law, at 0, 30 and 60 degrees | 0.0003 |
| What glass gives back at 0, 45, 80 and 89 degrees | 0.004 |
| Noise with 256 samples against 16 | 3.3 to 17 times less. Pure chance gives 4 |
| No sample is negative or no number | none of 98,304 |
| A ray through a meadow meets the same blade as when all blades around are tried, 3000 rays | none |
| Light on a plate under black blades, against the open sky between them, counted | 0.03 |
| Wind bends a blade in every picture, and never by a jump | at most 0.035 of a cell in one picture |
| Slope of water in heavy rain, over 0.0005 units and over a hundredth of a picture | changes by at most 0.05 and 0.02 |
| Patterns on a ball: longest against shortest side of a triangle, pattern over scene | 2 percent |
| Patterns after the thing was moved and turned | the same numbers |
| Even white mist in even white light cannot be seen | 1.2 percent |
| Depth of far mist against a sum of 4000 steps | 0.0005 |
| Glow of a lamp in the air against a sum of 4000 steps | 2 percent |
| A sunlit room with its table of spots against plain paths without, in 8 directions | 3 percent |
| Slope of the evening sky from one direction to the next | 0.0004 |
| A lamp is taken as often as `share_of_lamp` says, and a small near lamp gets its part | 0.01 |
| A learned direction comes as often as `learned_chance` says, and even light stays even with any learning | 1 and 2 percent |
| A hollow ball with a lamp in it, seen from within | 0.006 of the light |
| Sky of a day, step from row to row at 400 rows | 2.5 of 255 |
| Still glass, pixels that jump from picture to picture | 310 of 6144 |
| One program, many programs, and any order give the same bytes | none |

`sh tests/break_light.sh` breaks 39 things, one at a time, and shows that the check for each one fails.
