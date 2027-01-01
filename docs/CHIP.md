# The realistic look on the graphics chip

On an NVIDIA GB10 (the chip of the DGX Spark) `light=real` runs on the graphics chip. This page is for whoever changes that code. How to use it is in [FILMS.md](../FILMS.md), and how the light is worked out is in [PATH.md](PATH.md).

There is no CUDA, Vulkan or other outside program in it. `src/chip` holds a small compiler, written in Omega. While Bowerbird is built, it reads the same `src/path_*.om` files that the processor's program is made of, and writes them as instructions for the chip. So a change in a surface or a light reaches both.

## Where things are

| File | What it does |
| --- | --- |
| `src/chip/chip_words.om` to `chip_main.om` | The compiler: words, steps, flow, tidying, registers, instructions, and the finished unit |
| `src/chip/on_ray.om` | The way through the triangle tree, for 32 rays side by side |
| `src/chip/on_path.om` | One bounce of a path, with every kind of work in one place |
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

A program can read 39 tables at most. Each takes two of the 78 registers that all rays share. With more of them the compiler stops and says so.

## How a picture is drawn

1. The processor gets the scene, its tree and the sky ready, as always.
2. The tables go to the chip. For the next picture of a film the large ones are still there.
3. Every ray of a team of 32 has one pixel. As soon as one path ends, the next sample begins. A launch covers a band of rows and at most 32 samples of each pixel, so one launch takes about a tenth of a second or less. It is never so small that part of the chip has nothing to do. What a pixel has to remember goes from one launch to the next. When the scene has glass or metal, up to four more rounds go to the pixels that are still unsure, as on the processor.
4. Rays that leave a loop at different times wait for each other at its end. The stacks of the rays take 32, 64 or 100 KB in each unit, as much as the tree needs.
5. The filter, the mist, the halo and the film curve run in one go, and only the finished pixels come back.

Programs that share a film take turns on the chip. While one draws, the others get their next scene ready. The turn is a lock on the chip's device file, so films from two copies of Bowerbird wait for each other too, and a turn ends when its program ends.

Some lists are still made by the processor before the chip starts: the tree, the tree of the lamps, what was learned about the light of a dim room, the table of grass blades, the rings that a wake leaves, and the sunlit places of a room. All light and all surfaces are worked out on the chip.

## Many kinds of work in one team

The 32 rays of a team run one program together. Rays at different places of it wait for each other. So each kind of work should stand in the program once, and not once for each surface:

- All soft lumps of all patterns are made in one loop. `sk_sizes` says how many a pattern needs and how they are stretched.
- All questions about light (sun, window, sunlit places, sky, lamps) go through one loop with one walk through the tree.
- Patterns, water and the limits of a surface share the same last step.
- Grass takes one blade after the other. The processor takes four at once and remembers cells, but the blades are the same.

`forget_work` in `on_path.om` clears what belongs to one bounce. Without it these numbers would hold registers while the ray walks through the tree.

## Same picture, not same bytes

The chip rounds the last digit of a division, a root or a sine in its own way. The random numbers are the same ones, so a pixel of a finished picture is almost always the same, and now and then one step of 255 away. The same command on the chip gives the same bytes every time, for any number of programs.

Grass and the sunlit room differ a little more. A ray that passes the edge of a blade or of the sun's disc by less than a rounding error meets it on one side and not on the other, and the rest of that path is another one. About one path in a hundred does this on a meadow. It is chance and not a mistake: without the filter the difference got smaller with every step from 16 to 1024 samples, and the chip's pictures were neither lighter nor darker on the whole.

`sh build.sh --chip` compares 26 kinds of pictures. Most may be 0.02 steps apart on average, with at most 10 of 10000 pixels off by more than 3 steps. Grass and rooms may be 0.4 steps apart with 340 such pixels, which is what they differ without the filter, but at most 0.06 steps lighter or darker on the whole. It also measures the distance from a picture with 4096 samples, which has to fall in the same way on both. `sh tests/break_chip.sh` breaks 16 things, one at a time, and shows that the test finds each one. It also stops the chip in the middle, fills it, and gives it a tree that is too deep.

## When the chip cannot do it

The processor draws the picture from the beginning, with the bytes of `on=processor`, and one sentence says why. That happens when the chip is full or does not answer within ten seconds, when a ray would need more than 128 places on its stack, or when the tables need more than 5 GB.

`bowerbird-still chip` ends with 0 when this computer has such a chip and with 1 when not. In its film form `bowerbird-still` ends with 61, 62 or 63 when all pictures are there but the processor had to help: no chip, too large a scene, or a chip that was full or stopped. `bowerbird shot` turns that into the sentence.
