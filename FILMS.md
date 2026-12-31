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

## Write a 3D scene down

A scene can be written as a short text, one line for each thing. `bowerbird build` turns it into an ordinary project with separate, named objects that you can open and change in the window.

```
time sunset
ground grass
tree size=1.4
gift front=tree colour=blue trim=yellow
pip mood=curious look=gift
key pip 0 at=-2,0.8
key pip 45 at=-0.8,0.8
key pip 80 mood=excited pose=cheer look=viewer
```

```sh
bowerbird build found.omscene found.txt
bowerbird shot found.omscene found.mp4 1920x1080 seconds=4 turn=15
```

- `bowerbird things` lists everything a scene can have: the things with their sizes, the places, the movements, the times of day and the colours.
- Places are words: `on=table`, `behind=house`, `beside=tree`, `around=campfire`. Things touch by themselves and do not overlap. `at=X,Z` gives an exact place.
- What drives, sails or walks goes round things, not through them: its whole way moves toward the viewer until it is free. Plants and buildings in the sea stand on the island when there is one.
- `box`, then `box on=box`, then `box on=box` makes a stack of three. `light purple` colours the light. Colours may be `dark-green` or `lightblue`.
- `key NAME FRAME` says where a thing is, or how it feels, at that frame. The film has frames 0 to 120, which is four seconds.
- **Pip** and **robot** are characters. `mood=` changes face, arms and posture, `pose=` is a gesture, `look=` turns head and eyes to a thing, `talk=yes` moves the mouth. All of them can change during the shot.
- For a close shot write `camera look=pip zoom=2`. `turn=` and `height=` choose the side to look from.
- A line that cannot be built is refused with its number and the reason, and no file is made.
- The scene text is kept beside the project as `NAME.scene.txt`. Changes that you make by hand in the window are not written back to it.
- A scene that is more than about three units wide is made smaller as a whole, because the soft shadows reach only about four units from the middle.
- The painted sky stands behind the scene. Keep `turn=` in a shot under about 60 degrees, or its edge comes into view.

## Or say it in your own words

Bowerbird can write that text for you. In the window choose Create > New 3D scene from words, or run:

```sh
bowerbird scene snow.omscene "a shy creature stands in the snow at night and looks up at a star, then gets excited and waves at us"
bowerbird scene snow.omscene snow-2.omscene "add a robot on the left that waves back"
```

- The first line makes a new scene. The second one changes a scene that was made with `build` or `scene`, and saves the result under a new name. The first scene stays as it is.
- A language model on your own computer writes the scene text. Bowerbird checks every line of it. When a line cannot be built, the model gets the reason and tries again, up to three times.
- Small slips of the model are understood, such as `colour=dark green`. What only decorates and cannot be built, such as a mood for a cat, is left out, and Bowerbird tells you so. The text that is saved is the tidied one.
- Bowerbird looks for the model at `http://127.0.0.1:18091`. For another address put it in the file `~/.config/bowerbird/writer`, on one line. Any server that speaks the OpenAI chat form over plain http works. For one command you can also set `BOWERBIRD_WRITER`.
- Your words go to that address and nowhere else.
- No model? Then Bowerbird places the things that it knows from your words by itself, says so, and tells you which words it did not understand. Simple sentences work best there: "a red car next to a house, a robot waves at us".
- When the model is busy or still loading, Bowerbird waits for its turn, up to five minutes in all.
- The result is a start, not a finished film. Open `NAME.scene.txt`, change a number or a mood, and build it again under a new name.
- In the window, move one part of a thing and the whole thing moves with it. Undo brings the earlier scene back.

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
- `ffmpeg` with libx264 packs the film, and with libass draws the captions.
- Captions hear English only, and they make mistakes. Read them.
