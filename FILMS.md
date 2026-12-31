# Make a film with Bowerbird

Everything here works from the menus and from the `bowerbird` command. The menus start the same command, so both give the same film. Films go to `~/Videos/Bowerbird`, pictures to `~/Pictures/Bowerbird`. Nothing is ever written over: every step makes a new file.

![Seven pictures from a 17 second film: a bird, a rocket, a coast and a title, with captions](docs/film.jpg)

I made this one on a DGX Spark from start to finish in Bowerbird: the bird from words, three 3D shots, five spoken lines, a title and captions.

## The short way, in the window

1. **Set a scene.** Open a project or start from Coast or Rocket. Choose a style, a palette or a described sky.
2. **Film it.** Choose **Create > Upright film of the 3D scene** for a phone, or **Wide film** for a screen. Eight seconds, 30 pictures a second. You can keep working while it draws. The film opens when it is done.
3. **Cut.** **S** splits, **Q** and **W** trim to the playhead, **Delete** closes the gap. **Command+E** (Ctrl+E on Linux) exports the cut without losing quality. Open the exported file to go on.
4. **Join.** **Video > Add a clip or a picture at the end**. A picture stays for three seconds.
5. **Speak.** **Create > Read words aloud** makes a recording. Move the playhead to where it should start, then **Video > Add a voice or music at the playhead**. Do that once for every line.
6. **Caption.** **Create > Captions for the open video** listens and writes an `.srt`. Read it and fix it in any text editor. **Video > Put captions on the picture** draws it into the film.

## The same film from the command line

```sh
bowerbird picture card.png "a satin bowerbird beside blue beads, forest floor" 768x1024
bowerbird shot examples/Neon.omscene rocket.mp4 1080x1920 seconds=4 turn=30
bowerbird shot examples/Sunset.omscene coast.mp4 1080x1920 seconds=4 turn=24
bowerbird say one.wav "I described a bird, and my program drew it."
bowerbird say two.wav "Then I built a rocket."
bowerbird film cut.mp4 1080x1920 card.png@3.5in rocket.mp4@0.5-3 coast.mp4 sound=one.wav@0.4 sound=two.wav@3.7
bowerbird captions cut.mp4 words.srt
bowerbird titles cut.mp4 words.srt finished.mp4
```

| Command | What to know |
| --- | --- |
| `shot PROJECT NEW.mp4 SIZE` | `seconds=` from 0.5 to 600. The timeline takes four seconds and then repeats. `turn=` is how many degrees the camera goes round in all, `turn=-30` the other way. `zoom=100` is the camera's own distance. An upright film steps back by itself, `zoom=61`, so that the subject fits. |
| `film NEW.mp4 SIZE PART...` | Up to 40 parts. `card.png@2.5` holds a picture for 2.5 seconds, `card.png@2.5in` moves slowly closer and `card.png@2.5out` slowly back. `rocket.mp4@0.5-3` uses only that stretch of a clip. `same` as the size takes the first part's. `sound=voice.wav@2.5` adds a recording that starts after 2.5 seconds, up to eight of them, over the sound that the clips have. The film ends with its picture, so check that the picture is long enough. |
| `titles CLIP WORDS.srt NEW.mp4` | Long captions are shared out into short ones of at most 34 letters on an upright film and 64 on a wide one, each shown for its share of the time. |

A part that has another shape than the film is shown whole, over a soft, darker copy of itself, so no side is blank.

## The realistic look

```sh
bowerbird shot examples/Glass.omscene glass.mp4 1280x720 seconds=4 turn=20 light=real samples=32 aperture=20
```

`light=real` follows the light itself. Shadows are soft, colors reach the things beside them, glass bends what is behind it, and a lamp lights the scene. It works with every project and always uses the Studio style, so Ink, Neon and Blueprint are not used. Coast scenes stand in a real sea.

| Word | What it does |
| --- | --- |
| `samples=64` | How often each pixel looks for light, 1 to 16384. 16 is good for a try, 64 for most films, 256 for glass and for blurred backgrounds. Twice as many take twice as long. |
| `aperture=0` | How wide the lens opens, 0 to 200. At 0 everything is sharp. 5 is gentle, 35 turns lights far away into soft discs. |
| `focus=100` | Where it is sharp, in hundredths of the way to the middle of the scene. 80 is nearer, 150 is farther. |
| `blur=50` | How much moving things and a moving camera smear, in hundredths of the time of one picture. 0 is none. |
| `filter=off` | Leaves the noise in. Only useful to see how much there is. |

To make something from glass or metal, or to turn it into a lamp, select it in the window and use the **Mesh** menu: **Make it clear glass**, **Make it metal**, **Make it glow**. Its color becomes the color of the glass, the metal or the light. Choosing a color again takes it off. A project with one of these needs this version of Bowerbird. All others are saved as before.

With `bowerbird-still` the same words come after the size. A sky picture lights the scene too, and its brightest part casts the shadows.

## What makes a film easy to watch

- Upright, 1080x1920, for a phone.
- `turn=` of 20 to 30 degrees over four seconds is calm. Over 60 is hard to look at.
- One idea in a caption. If a sentence is long, give its picture more seconds.
- Leave half a second before the first word and after the last.
- Every spoken line comes out equally strong, so lines made one by one fit together. Music does not: make it quieter before you add it.

## How long it takes

Three upright shots of four seconds each, 360 pictures, took six minutes on six cores of a DGX Spark, with four samples in each pixel. `shot` uses every core it may use, up to 48. To leave some free, start it with `taskset -c 0-7 nice -n 19 bowerbird shot ...`. Joining and captions take seconds.

## Limits

- 30 pictures a second, up to 1920x1080 or 1080x1920.
- Each step from the Video menu packs the film again. For many parts and voices, one `bowerbird film` command does it all in one go and keeps the most detail.
- In the window the voice is Heart. `bowerbird voices` lists eight, and `bowerbird say` takes one as its last word.
- Without a graphics card a picture can have up to 1024 pixels on each side, so 576x1024 is the largest upright one.
- Hard cuts only. No fades between clips.
- The camera goes round the point it looks at. It has no keys of its own yet.
- Ink, Neon and Blueprint draw their sky as a backdrop, so it stays still while the camera turns.
- In the realistic look, glass does not throw bright curved lines of light on the table, and very fine glass keeps some sparkle unless `samples=` is high.
- `ffmpeg` with libx264 packs the film, and with libass draws the captions.
- Captions hear English only, and they make mistakes. Read them.
