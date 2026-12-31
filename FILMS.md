# Make a film with Bowerbird

Everything here works from the menus and from the `bowerbird` command. The menus start the same command, so both give the same film. Films go to `~/Videos/Bowerbird`, pictures to `~/Pictures/Bowerbird`. Nothing is ever written over: every step makes a new file.

![Seven pictures from a 17 second film: a bird, a rocket, a coast and a title, with captions](docs/film.jpg)

I made this one on a DGX Spark from start to finish in Bowerbird: the bird from words, three 3D shots, five spoken lines, a title and captions.

## The short way, in the window

1. **Set a scene.** Open a project or start from Coast or Rocket. Choose a style, a palette or a described sky.
2. **Film it.** Choose **Create > Upright film of the 3D scene** for a phone, or **Wide film** for a screen. Eight seconds, 30 pictures a second. The lines **Camera: slow turn**, **push in**, **pull out**, **rise**, **orbit**, **slide** and **reveal** in the same menu choose how the camera moves. Choose one before you film. You can keep working while it draws. The film opens when it is done.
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
| `shot PROJECT NEW.mp4 SIZE` | `seconds=` from 0.5 to 600. The timeline takes four seconds and then repeats. `turn=` is how many degrees the camera goes round in all, `turn=-30` the other way. `zoom=100` is the camera's own distance. An upright film steps back by itself, `zoom=61`, so that the subject fits. `camera=` plans the camera instead of `turn=`, see below. |
| `camera PROJECT` | Writes down where the project's camera stands, as the first line of a camera file. |
| `film NEW.mp4 SIZE PART...` | Up to 40 parts. `card.png@2.5` holds a picture for 2.5 seconds, `card.png@2.5in` moves slowly closer and `card.png@2.5out` slowly back. `rocket.mp4@0.5-3` uses only that stretch of a clip. `same` as the size takes the first part's. `sound=voice.wav@2.5` adds a recording that starts after 2.5 seconds, up to eight of them, over the sound that the clips have. The film ends with its picture, so check that the picture is long enough. |
| `titles CLIP WORDS.srt NEW.mp4` | Long captions are shared out into short ones of at most 34 letters on an upright film and 64 on a wide one, each shown for its share of the time. |

A part that has another shape than the film is shown whole, over a soft, darker copy of itself, so no side is blank.

## Plan the camera

A ready-made move needs no file, and fits any project and any length:

```sh
bowerbird shot examples/Sunset.omscene coast.mp4 1920x1080 seconds=4 camera=reveal
```

| Move | What the camera does |
| --- | --- |
| `push-in` | Moves closer. |
| `pull-out` | Starts close and moves back. |
| `rise` | Starts low, near the floor, and goes up. |
| `orbit` | Goes round, ten degrees in each second, at least 20 and at most once around. |
| `slide` | Moves sideways, from left to right. |
| `reveal` | Starts close and low at one side, and ends on the whole scene. |

For your own move, write a small text file in any plain text editor. Each line is one place of the camera:

```
0      turn=-20 tilt=4 distance=3 look=0,-0.2,0
2.5    turn=20 tilt=12 distance=5.5 look=0,0.2,0
4      distance=3
```

```sh
bowerbird camera examples/Neon.omscene > move.txt
bowerbird shot examples/Neon.omscene rocket.mp4 1080x1920 camera=move.txt
```

The first command writes the project's own view as line one, so you only add lines. [examples/rocket-camera.txt](examples/rocket-camera.txt) is a finished example with a cut.

| Word | Meaning |
| --- | --- |
| the first number | The second at which the camera is there, from 0 to 600. |
| `turn=` | Degrees around the scene. 90 is a quarter of the way round. To go on past a full circle, write 370, not 10. |
| `tilt=` | Degrees up. 0 is level, 85 looks almost straight down, below 0 looks up from below. The camera always stays above the floor. |
| `distance=` | How far the camera is from the point it looks at. Half the number is twice as close. |
| `look=` | The point it looks at: right, up, front. The floor is at height -1. |
| `lens=` | As on a photo camera. 20 sees wide, 30 is Bowerbird's own, 85 brings far things close. |
| `straight` | Goes to this place at an even speed. |
| `cut` | Jumps to this place. It may have the same second as the line before. |

- What a line leaves out stays as it was. A line with only a second holds the camera still until then.
- The camera starts and stops gently, passes through every place without a jerk, and never swings past a place.
- Without `seconds=` the film is as long as the last line says. With a longer `seconds=` the camera stays at the last place, and a shorter one stops early.
- Lines that begin with `#` are notes for you.
- An upright film steps back here too, so one file works for both shapes. `zoom=` moves the whole path closer or farther.
- If a line has a mistake, no film is made and Bowerbird says which line it is.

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
- The window has the ready-made moves. Camera files are for the command line.
- The camera does not avoid objects. Do not let it pass through one.
- Ink, Neon and Blueprint draw their sky as a backdrop, so it stays still while the camera turns.
- `ffmpeg` with libx264 packs the film, and with libass draws the captions.
- Captions hear English only, and they make mistakes. Read them.
