# The realistic look on the graphics chip

On an NVIDIA GB10 (the chip of the DGX Spark) `light=real` runs on the graphics chip. This page is for whoever changes that code. How to use it is in [FILMS.md](../FILMS.md), and how the light is worked out is in [PATH.md](PATH.md).

There is no CUDA, Vulkan or other outside program in it. `src/chip` holds a small compiler, written in Omega. While Bowerbird is built, it reads the same `src/path_*.om` files that the processor's program is made of, and writes them as instructions for the chip. So a change in a surface or a light reaches both.

## Where things are

| File | What it does |
| --- | --- |
| `src/chip/chip_words.om` to `chip_main.om` | The compiler: words, steps, flow, tidying, registers, instructions, and the finished unit |
| `src/chip/on_ray.om` | The way through the triangle tree, for 32 rays side by side |
| `src/chip/on_path.om` | The jobs of a ray: meet a surface, ask for light, go on. Every kind of work stands in one place |
| `src/chip/on_park.om` | What a ray puts aside while it walks through the tree |
| `src/chip/on_grass.om`, `on_skin.om`, `on_places.om` | Grass, surface patterns, and water, rooms and the evening sky |
| `src/chip/on_picture.om` | First program: the samples of all pixels |
| `src/chip/on_clean.om` | Second program: noise filter, halo, film curve |
| `src/chip/on_math.om`, `on_sheets.om` | Instructions the chip has of its own, and what both programs share |
| `src/chip/on_open.om`, `on_stack.om`, `on_two.om`, `on_launch.om`, `on_draw.om` | The processor's side: opening the chip, sending tables, starting work, fetching the picture |
| `tools/on_chip.om`, `tools/on_none.om` | The choice between chip and processor. The second one is for computers without this chip |

The first function with a name counts. The `on_*.om` files stand before the shared files, so their functions take the place of those with the same name.

**When you change the order of random numbers or of the steps in `path_trace.om` or `path_clean.om`, change `on_path.om` or `on_clean.om` too.** `tests/chip.sh` finds it when you forget.

## What the compiler expects

It knows the part of Omega that these files use. All calls are written out in place. Loops with a fixed count of 12 or less, or marked `unroll`, are written out too. Whole numbers and real numbers have 32 bits: `ulong` becomes 32 bits and `f64` becomes `f32`. Notes at the top of a program tell it more:

| Note | Meaning |
| --- | --- |
| `note CHIP NAME word` | The names in the finished unit begin with this word |
| `note CHIP MEMORY arrays` | The chip writes these arrays |
| `note CHIP HELD arrays` | They exist on the chip only |
| `note CHIP KEEP arrays` | They change only with the sky, so a film sends them once |
| `note CHIP STACK arrays` | They lie in the fast memory of a unit, one for each ray |
| `note CHIP COUNT array 24 size 2` | Only 24 times `get size 2` numbers of it are in use |

The chip has 80 uniform registers. The 36 tables that are used most have two each. Any others are reached from the first table, which costs one addition. All tables together have to stay below 4 GB.

## How a picture is drawn

1. The processor gets the scene, its tree and the sky ready, as always.
2. The tables go to the chip. For the next picture of a film the large ones are still there.
3. Every ray of a team of 32 has one pixel. As soon as one path ends, the next sample begins. A launch covers a band of rows and at most 32 samples of each pixel, so one launch takes about a tenth of a second or less. It is never so small that part of the chip has nothing to do. What a pixel has to remember goes from one launch to the next. When the scene has glass or metal, up to four more rounds go to the pixels that are still unsure, as on the processor.
4. Rays that leave a loop at different times wait for each other at its end. Each ray has 16 places for its stack in the fast memory of its unit. The few that need more keep the rest in the ordinary memory.
5. The filter, the mist, the halo and the film curve run in one go, and only the finished pixels come back.

Programs that share a film take turns on the chip. While one draws, the others get their next scene ready. The turn is a lock on the chip's device file, so films from two copies of Bowerbird wait for each other too, and a turn ends when its program ends. A picture that takes longer than two seconds lets the others go first between two launches. Copies from before the end of December 2026 locked another file. Do not let one of them make a film beside a newer copy: they do not wait for each other, and both get many times slower.

When another program uses the chip, every launch waits for it, however short the launch is. So few long launches are better than many short ones. The time for a row is taken from the best launch of the picture, because the others also hold the time of the other program.

Some lists are still made by the processor before the chip starts: the tree, the tree of the lamps, what was learned about the light of a dim room, the table of grass blades, the rings that a wake leaves, and the sunlit places of a room. All light and all surfaces are worked out on the chip.

## Jobs

Each ray of a team has one job at a time: walk through the tree, meet what was found, ask for light, go on, or begin a new sample. In every round the team counts the jobs and does the one that most of its rays wait for. The walk stops when too few rays still walk, and goes on later. The random numbers of a ray do not depend on this order, so neither does the picture.

While a ray walks, its surface and the sums of its pixel wait in the ordinary memory. So a team needs at most 168 registers, and twelve teams fit in one unit. With 169 it would be eight. The build says how many registers a program takes (`CHIP_REGISTERS`, three less than what the chip counts).

A team stops after 100000 rounds, far more than any picture needs. Then the picture is not taken, and the processor draws it. So a mistake can not keep the chip busy for ever.

## Many kinds of work in one team

The 32 rays of a team run one program together. Rays at different places of it wait for each other. So each kind of work should stand in the program once, and not once for each surface:

- All soft lumps of all patterns are made in one loop. `sk_sizes` says how many a pattern needs and how they are stretched.
- All questions about light (sun, window, sunlit places, sky, lamps) go through one loop with one walk through the tree.
- Patterns, water and the limits of a surface share the same last step.
- Grass takes one blade after the other. The processor takes four at once and remembers cells, but the blades are the same.

The numbers of a node or of four triangles are fetched together and only then worked with. So a ray waits for the memory once and not for each number.

`forget_work` in `on_path.om` clears what belongs to one bounce. Without it these numbers would hold registers while the ray walks through the tree.

## Same picture, not same bytes

The chip rounds the last digit of a division, a root or a sine in its own way. The random numbers are the same ones, so a pixel of a finished picture is almost always the same, and now and then one step of 255 away. The same command on the chip gives the same bytes every time, for any number of programs.

Grass and the sunlit room differ a little more. A ray that passes the edge of a blade or of the sun's disc by less than a rounding error meets it on one side and not on the other, and the rest of that path is another one. About one path in a hundred does this on a meadow. It is chance and not a mistake: without the filter the difference got smaller with every step from 16 to 1024 samples, and the chip's pictures were neither lighter nor darker on the whole.

`sh build.sh --chip` compares many kinds of pictures. Most may be 0.02 steps apart on average, with at most 10 of 10000 pixels off by more than 3 steps. Grass and rooms are drawn with 64 samples instead of 16 and may be 0.3 steps apart with 200 such pixels, but at most 0.06 steps lighter or darker on the whole. It also measures the distance from a picture with 4096 samples, which has to fall in the same way on both. `sh tests/break_chip.sh` breaks one thing after another, one at a time, and shows that the test finds each one. It also stops the chip in the middle, fills it, cuts its work short, and refuses a scene.

## When the chip cannot do it

The processor draws the picture from the beginning, with the bytes of `on=processor`, and one sentence says why. That happens when the chip is full or does not answer within ten seconds, when there is not enough memory to look at the tree, or when the tables need more than 4 GB.

On a crowded computer the driver sometimes has no memory for a new program for a moment (its error 81). Nothing was drawn yet, so Bowerbird gives everything back and asks again, five times in about four seconds. Only then does the processor take over. After a launch has begun, nothing is tried again.

`bowerbird-still chip` ends with 0 when this computer has such a chip and with 1 when not. In its film form `bowerbird-still` ends with 61, 62 or 63 when all pictures are there but the processor had to help: no chip, too large a scene, or a chip that was full or stopped. `bowerbird shot` turns that into the sentence.
