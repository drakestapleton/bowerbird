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
| `src/path_round.om` | Splits the triangles of round things until their corners are too small to see |
| `src/path_land.om` | The far hills and the evening colors behind a written scene |
| `src/path_ground.om` | The ground and the sea of a written scene |
| `src/path_surface.om` | How a surface gives light back |
| `src/path_trace.om` | One path, from the camera to its end |
| `src/path_clean.om` | Noise filter, halo, film curve |
| `src/path_frame.om` | One whole picture, shared by several programs |
| `src/studio_finish.om` | Metal, glass and glow in a project |

The editor's own renderer is not touched. Only `bowerbird-still` contains these files.

## The path

1. A ray starts at the camera. Its place in the pixel, its place on the lens and its moment while the shutter is open come from the random points.
2. The tree gives the nearest triangle. The round stage, or the sea of the coast scenes, is a plane that is worked out directly.
3. At a surface, one ray goes straight to a light. The sky map and the glowing triangles are chosen by how bright they are, so the sun makes no noise. When both exist, each gets half of the rays.
4. The path then goes on in a direction that suits the surface. Light found this way and light found by step 3 share the credit by their chances (Veach's power rule), so nothing counts twice.
5. From the third bounce on, dim paths end by chance and the others count for more. A path ends after 14 bounces at the latest.

**Surfaces.** A matte body, over it a rough mirror (GGX with Smith's shadowing, visible tiny mirrors only), over it a lacquer. A small table, worked out at the start, tells how much each layer gives back. It returns the light that a simple rough mirror loses, so a white object in white light stays white.

**Glass.** Light turns back or goes through by Fresnel's exact formula and bends by Snell's law. Inside, it loses color with distance. A fifth of the rays turn back at the first wall even where fewer should, each worth less, so that a lamp mirrored in glass is not a handful of dots.

**Sky out of focus.** A blurred star is a wide faint disc that few samples find. The first sample of a pixel that reaches the sky looks at it 16 more times, through other places on the lens and at other moments. If the brightest is more than twice the darkest, each later sample looks 12 more times. In one chess picture with 32 samples this took about 7 percent more time and turned ragged stars into round ones.

**What is left out.** A light seen through glass from a matte place is taken straight through, without the bend. So glass throws a tinted, lighter shadow, but not the bright curved lines that a real wine glass throws on a table. A matte place sees polished things a little less polished, and a single sample may add only so much light after the first bounce. Both keep single bright dots away and lose a little light. The tests run without the second one.

## The ground of a written scene

`bowerbird build` paints the ground as a plate just below the app's floor, and at night as low hills. Both suit the quick look only. `find_ground` finds them by name (`Ground: grass`, `Ground: band 2`, `Sea`) and by their height, hides them, and takes the plate's color back from the paint. The app's round floor then becomes the ground, with boards, slabs or tufts worked out from the place. `Sea` turns on the sea of the coast scenes. At night the sky and the moon of a written scene give four tenths of their light, so that lamps count.

Behind the ground stand two rows of low hills, worked out from the angle alone, so they cost nothing. They take the color of the ground and the light of the sky behind them. Boards and slabs have no hills. In the evening the sky picture is tinted gold near the ground and violet high up. A sky that somebody made is left as it is.

In a written scene at night, or in any picture with less than `sky=100`, most of the light comes from small lamps. There the first matte surface asks for light four times, and four of five questions go to the lamps. `even_odds` counts the four questions too, so the brightness stays the same.

At clear glass a few samples of a pixel turn back and see something else than the rest. In written scenes, and with `sky=` or `bright=`, those samples take the filter's guide of the sample before. Otherwise the filter saw edges where there are none, and left grain on everything behind glass. Older projects keep their pictures to the byte.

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
| `pt_made` | object | 16: color, metal, roughness squared, coat, its roughness squared, glass, bend, glow in three colors, brushed, what glass takes in three colors |
| `pk_map` | cell | 3: light from that direction, 512 by 256 cells of equal size |
| `pk_rows`, `pk_cols` | cell | 1: running sums that choose a cell, with `pk_row_from` and `pk_col_from` to start the search |
| `pl_tri`, `pl_sum` | glowing triangle | 1 each: which one, and the running sum of its light |
| `ps`, `pf` | path | 40 and 20: the state of the one path in work |

The tree is built with 16 bins on each side by surface area, then folded so that each node has four children. When things move, every box covers the way from start to end.

On the graphics chip every ray has its own `ps`, `pf`, `pt_ray` and `pt_hit`. Everything else is read only while a picture is drawn. `one_bounce` is one step of a path and keeps nothing outside those four, `pc_met`, `pc_guide` and the count of random pairs.

## From samples to a picture

Each pixel keeps 14 sums: light, its square, and the color, direction and distance of the first surface that is not a mirror, seen through any mirrors and glass before it. The light is divided by the surface color. Five rounds then take the mean with neighbors 1, 2, 4, 8 and 16 pixels away. A neighbor counts less when its color, direction or distance differs, or when its light differs by more than the noise explains. The surface color is multiplied back in, so textures and outlines stay sharp. Bright lights get a halo, and a curve like that of film brings the result to screen values.

## Exit codes and tests

`bowerbird-still` and `bowerbird shot` end with 48 when there was not enough memory for a realistic picture, and with 2 for a word they do not know.

`sh build.sh --light` runs the proofs. The answers come from formulas that the renderer does not use:

| Check | Allowed difference |
| --- | --- |
| A white object in even white light cannot be seen: matte, lacquer, two metals | 1.2 percent |
| The same for clear and for frosted glass | 0.1 percent |
| A matte plate under a glowing ball, under a dark ball, and under a bright round patch of sky | 0.003 of the light, for the patch 0.002 |
| The same plate with a ball in front of the patch | dark |
| A ray through a glass slab leaves in its old direction, moved aside by Snell's law, at 0, 30 and 60 degrees | 0.0003 |
| What glass gives back at 0, 45, 80 and 89 degrees | 0.004 |
| Noise with 256 samples against 16 | 3.3 to 17 times less. Pure chance gives 4 |
| No sample is negative or no number | none of 98,304 |
| One program, many programs, and any order give the same bytes | none |

`sh tests/break_light.sh` breaks eleven things, one at a time, and shows that the check for each one fails.
