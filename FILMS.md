# Make a film with Bowerbird

Everything here works from the menus and from the `bowerbird` command. The menus start the same command, so both give the same film. Films go to `~/Videos/Bowerbird`, pictures to `~/Pictures/Bowerbird`. Nothing is ever written over: every step makes a new file.

![Seven pictures from a 17 second film: a bird, a rocket, a coast and a title, with captions](docs/film.jpg)

I made this one on a DGX Spark from start to finish in Bowerbird: the bird from words, three 3D shots, five spoken lines, a title and captions.

## The short way, in the window

1. **Set a scene.** Open a project or start from Coast or Rocket. Choose a style, a palette or a described sky.
2. **Film it.** Choose **Create > Upright film of the 3D scene** for a phone, or **Wide film** for a screen. Eight seconds, 30 pictures a second. The lines **Camera: slow turn**, **push in**, **pull out**, **rise**, **orbit**, **slide** and **reveal** in the same menu choose how the camera moves. Choose one before you film. You can keep working while it draws. The film opens when it is done.
3. **Cut.** **S** splits, **Q** and **W** trim to the playhead, **Delete** closes the gap. **Command+E** (Ctrl+E on Linux) exports the cut without losing quality. Open the exported file to go on.
4. **Join.** **Video > Add a clip or a picture at the end**. A picture stays for three seconds. **Add a clip or a picture with a cross-fade** does the same with half a second of both pictures at once. **Fade in from black, and out at the end** gives the open film a calm beginning and end.
5. **Speak.** **Create > Read words aloud** makes a recording. Move the playhead to where it should start, then **Video > Add a voice or music at the playhead**. Do that once for every line. **Create > New music** and **New sound effect** make a recording too. The music gets as long as the open video.
6. **Caption.** **Create > Captions for the open video** listens and writes an `.srt`. Read it and fix it in any text editor. **Video > Put captions on the picture** draws it into the film.

## The same film from the command line

```sh
bowerbird picture card.png "a satin bowerbird beside blue beads, forest floor" 768x1024
bowerbird shot examples/Neon.omscene rocket.mp4 1080x1920 seconds=4 turn=30
bowerbird shot examples/Sunset.omscene coast.mp4 1080x1920 seconds=4 turn=24
bowerbird say one.wav "I described a bird, and my program drew it."
bowerbird say two.wav "Then I built a rocket."
bowerbird film cut.mp4 1080x1920 card.png@3.5in fade=0.5 rocket.mp4@0.5-3 black=0.6 coast.mp4 black=1 sound=one.wav@0.4 sound=two.wav@3.7
bowerbird captions cut.mp4 words.srt
bowerbird titles cut.mp4 words.srt finished.mp4
```

| Command | What to know |
| --- | --- |
| `shot PROJECT NEW.mp4 SIZE` | `seconds=` from 0.5 to 600. The timeline takes four seconds and then repeats. `turn=` is how many degrees the camera goes round in all, `turn=-30` the other way. `zoom=100` is the camera's own distance. An upright film steps back by itself, `zoom=61`, so that the subject fits. `camera=` plans the camera instead of `turn=`, see below. |
| `camera PROJECT` | Writes down where the project's camera stands, as the first line of a camera file. |
| `film NEW.mp4 SIZE PART...` | Up to 40 parts. `card.png@2.5` holds a picture for 2.5 seconds, `card.png@2.5in` moves slowly closer and `card.png@2.5out` slowly back. `rocket.mp4@0.5-3` uses only that stretch of a clip. `same` as the size takes the first part's. `sound=voice.wav@2.5` adds a recording that starts after 2.5 seconds, up to 32 of them, over the sound that the clips have. `volume=` and `duck` after a recording set how loud it is, [see below](#put-voices-music-and-sounds-together). The film ends with its picture, so check that the picture is long enough. |
| `titles CLIP WORDS.srt NEW.mp4` | Long captions are shared out into short ones of at most 34 letters on an upright film and 64 on a wide one, each shown for its share of the time. |
| `write CLIP WORDS.txt NEW.mp4` | Words anywhere on the picture, for titles, or typed letter by letter. See below. |
| `check FILM.mp4` | Reads the record beside the film and says whether the film is the one it describes. See below. |

A part that has another shape than the film is shown whole, over a soft, darker copy of itself, so no side is blank.

## Fades between the parts

Write a fade between two parts, with its seconds. Without one, the film cuts straight from part to part.

```sh
bowerbird film cut.mp4 1080x1920 black=1 card.png@3in fade=0.5 rocket.mp4 black=0.6 coast.mp4 black=1
```

| Word | What you see | Length of the film |
| --- | --- | --- |
| `fade=0.5` | One picture melts into the next. | Shorter by 0.5 seconds, because both parts show at once. |
| `wipe=0.5` | An edge moves from right to left and uncovers the next picture. | Shorter by 0.5 seconds. |
| `slide=0.5` | The next picture pushes the last one out to the left. | Shorter by 0.5 seconds. |
| `black=0.6` | The picture goes dark for 0.3 seconds, then the next one comes out of the dark for 0.3 seconds. | Stays the same. |
| `white=0.6` | The same through white. | Stays the same. |

- Two parts of 2 seconds with `fade=0.5` between them make a film of 3.5 seconds. With `black=0.5` they make 4 seconds.
- As the first word, `fade=`, `black=` or `white=` brings the film in. As the last word it takes the film out. `fade=` uses black there. The length stays the same.
- The sound of the clips fades together with the picture. A recording from `sound=` does not fade, and its time is counted on the finished film. If you add a `fade=`, everything after it comes earlier, so check the times of your recordings.
- A fade takes 0.1 to 60 seconds, in tenths. It cannot be longer than the part beside it, and a part between two fades must be long enough for both. Two fades need a part between them. `wipe=` and `slide=` need a part on each side.

## Words on the picture

`write` puts words where you want them. Each line of the text file says from which second to which, then how the words look, then a bar and the words:

```
0.5 6   at=6,14 size=4 typed=1.2   | tree at=-1,-0.5
1.0 4   at=50,80 size=10 fade=0.5 bold middle | My film
```

```sh
bowerbird write cut.mp4 words.txt titled.mp4
```

| Word | Meaning |
| --- | --- |
| `at=6,14` | Where the words begin: hundredths of the width from the left, and of the height from the top. |
| `middle` | The place is the middle of the words, not their beginning. |
| `size=4` | How tall the letters are, in hundredths of the height of the film. |
| `typed=1.2` | The letters come one by one, in this many seconds. |
| `fade=0.5` | The words come and go softly. |
| `colour=#ffe0a0`, `bold`, `spread=10` | The colour, thick letters, and space between them. |

Lines that begin with `#` are notes for you. A line with a mistake is named, and no film is made. Words cannot hold `{`, `}` or `\`.

## The record beside a film

`shot`, `film`, `titles` and `write` write a small text file next to the new film, such as `cut.mp4.record`. It lists the words of the command, a fingerprint (SHA-256) of every file that went in, of the finished film and of the programs, the version of `ffmpeg`, the number of pictures and the size. It holds file names only, never your folders. You can read it in any text editor.

```sh
bowerbird check cut.mp4
bowerbird check cut.mp4 again
bowerbird check cut.mp4 again examples
```

- The first line answers whether this is the film in the record, and whether the files it was made from are unchanged. It looks for them beside the film and in the folder you are in.
- `again` makes the film once more in a temporary place, compares picture and sound, and removes it. That takes as long as the first time.
- Files in other folders are found when you name the folders at the end.
- Keep the record with the film when you move it. If you change a film, or even one letter of the record, `check` says so.
- The record is not a signature. Somebody who knows how can write a false one. `again` shows whether a record really makes the film.
- If a record cannot be written, you are told, and the film is still good.

On a DGX Spark, films made with 20 processors came out the same again with 20, with 3 and with 1, byte for byte, because the record keeps the number of threads that packed them. With another number of threads the bytes differ a little. `check` then compares every picture and the sound, and allows only what is too small to see or hear. I have not tried this from one computer to another.

## Make music

```sh
bowerbird music song.wav seconds=45 mood=warm
bowerbird film finished.mp4 same cut.mp4 sound=song.wav@0 volume=60 duck sound=voice.wav@2
```

Bowerbird writes a new piece and plays it on its own instruments. It works out every note: a soft piano, wooden bars, a plucked string, bells, a bass, strings, a wide soft chord and light drums. No recording and nobody else's music goes in.

| Mood | How it is made |
| --- | --- |
| `lonely` | Few piano notes with much room between them, in a dark key. |
| `tender` | Slow piano over soft chords. |
| `warm` | Plucked strings, piano, bass and light drums. |
| `playful` | Wooden bars and short plucked notes that hop, with snaps. |
| `wonder` | Bells that climb. The other instruments come in one after the other. |
| `calm` | Long chords, a few high notes, no beat. |
| `tense` | A low pulse that does not stop, in a dark key. |
| `bright` | A strummed string, bass on every beat, drums. |

- Every piece has a short tune that comes back, a part that grows, and an ending on its home chord. It is never cut off.
- `seconds=` is from 5 to 1800. `tempo=` is from 40 to 200 beats a minute. Without it, the mood chooses.
- `seed=2`, `seed=3` and so on give other pieces in the same mood. The same words give the same music, byte for byte.
- `song.notes.txt` appears beside the music. It lists every section, every chord and every note of the tune with its second, so that you can read what is played.

I have measured this music and nobody has listened to it yet. Every note in the list is in the sound at its pitch, and every mood has the same loudness, -16 LUFS. Whether it is beautiful is for you to hear.

### Music that fits your film

Write down what happens in the film and when, one moment on a line:

```
0      lonely quiet
5.5    build
9      warm hit
13.5   hit
18     wonder
23     quiet
26.5   end
```

```sh
bowerbird music song.wav seconds=30 beats=examples/moments.txt
```

| Word | What the music does at that second |
| --- | --- |
| a mood | Changes to that mood. |
| `build` | Grows until the next moment. |
| `hit` | Plays an accent, and one more instrument comes in. After `build` everything starts at once. |
| `full` | Everybody plays. |
| `quiet` | Only a few instruments go on. |
| `hush` | Almost nothing: one soft chord and one bell. |
| `end` | Plays the last chord and lets it ring until the music is over. |

A line can have several words. Lines that begin with `#` are notes for you. Moments are at least a quarter of a second apart. If a line has a mistake, no music is made and Bowerbird says which line it is.

## Make a small sound

```sh
bowerbird sound
bowerbird sound rain.wav rain seconds=20
bowerbird sound pop.wav pop
```

The first line shows all 28 kinds, from `whoosh` and `pop` to `rain`, `sea`, `fire`, `footsteps` and `birdsong`. They are worked out like the music, with no recordings. `seed=` gives another one of the same kind. These too have been measured and looked at as pictures of their sound. Nobody has listened to them yet.

## Put voices, music and sounds together

Two words can stand right after a `sound=`. They are for that sound only.

| Word | What it does |
| --- | --- |
| `volume=60` | Plays it at 60 percent. 100 is as recorded, 50 is half, and it goes from 1 to 400. |
| `duck` | Steps back while somebody speaks. The music goes down to three tenths, a little before the first word. About a second after the last word it comes back. |

- `duck` listens to recordings with one channel, which is what `say` makes. If there are none, it listens to every other `sound=` that has no `duck`. If there is no other `sound=`, it listens to the sound of the clips.
- Short gaps between words do not bring the music back, so it does not pump.
- The voice may have its own `volume=`. The music listens to it as it was recorded.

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

## Film a model you already have

```sh
bowerbird open duck.glb duck.omscene size=2
bowerbird shot duck.omscene duck.mp4 1080x1920 seconds=4 turn=30
```

`size=2` makes the longest side 2 metres, which suits the camera. [What is kept from a model](README.md#gltf-models).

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
| `sky=100` | How strong the light from the sky and the far lamps is, in hundredths, 0 to 400. At 0 only the things that glow give light. |
| `bright=100` | How bright the finished picture is, in hundredths, 10 to 1000. |
| `floor=off` | Takes away the round studio floor, for a model that brings its own ground or hangs in the air. The ground and the water of a written scene and the floor of a room stay. |
| `on=processor` | Who draws it. `on=chip` is the graphics chip of a DGX Spark (NVIDIA GB10), `on=processor` is the processor. Without this word the chip draws when the computer has one. |
| `filter=off` | Leaves the noise in. Only useful to see how much there is. |

The graphics chip is much faster, and you will not see a difference. A few pixels in a thousand are one step of 255 lighter or darker. If the chip is full, stops, or cannot take a scene, the processor finishes the film and Bowerbird tells you. The record beside the film says where it was drawn, and `check FILM.mp4 again` draws it there again. Macs and other computers always use the processor.

To make something from glass or metal, or to turn it into a lamp, select it in the window and use the **Mesh** menu: **Make it clear glass**, **Make it metal**, **Make it glow**. Its color becomes the color of the glass, the metal or the light. If its points have colors of their own, it glows in those, so one flat plane can be a smooth evening sky. A glTF model brings its own metal, glass and lamps, [and the README says when](README.md#gltf-models). Choosing a color again takes it off. The **Surface** menu gives the selected object wood grain, bricks, cloth and eight other surfaces. A color chosen after that stays with it. The **Around** menu grows a meadow or dry grass on the floor, lets the wind blow, puts water in place of the floor, lets rain fall on it, brings mist and light that is seen in the air, and builds a sunny room. Choosing the same again takes it away. A project with one of these needs this version of Bowerbird. All others are saved as before.

If a project does not open, Bowerbird says why: which object and which value in the file is wrong, that the file ends too early, or what kind of file it is instead.

With `bowerbird-still` the same words come after the size. A sky picture lights the scene too, and its brightest part casts the shadows.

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
- `flower count=4 spread=row` makes a row from left to right, and `partyballoon count=3 colour=red,yellow,blue` gives each one its own color.
- `box count=3 spread=0` makes a stack of three, and what you put on it stands on the top one. `light purple` colours the light. Colours may be `dark-green` or `lightblue`.
- `key NAME FRAME` says where a thing is, or how it feels, at that frame. The film has frames 0 to 120, which is four seconds.
- `held=NAME` puts a thing in somebody's hands, such as `balloon held=girl`. It goes along with them. `high=0` keeps a bird on the ground.
- Animals, people, **Pip** and **robot** are characters. `mood=` changes face, arms and posture, `pose=` is a gesture, `look=` turns head and eyes to a thing, `talk=yes` moves the mouth. All of them can change during the shot.
- `rabbit behind=log pose=hide` crouches behind the log with only the head looking out. `look=around` searches to all sides. Who looks at something that moves follows it with eyes, head and body. `robot count=2 look=robot` makes the two look at each other. Who waves turns to the viewer.
- The snowman has a face and arms of twigs: it can be sad, happy or angry, and it can wave.
- At night a lamp, a candle or a fire paints a pool of light on the ground in the quick looks too.
- In the realistic look, lamps, candles, fires, stars, the moon and evening windows give real light. `glow=2` makes one of them twice as bright, `glow=0` turns it off. `glow=12` lets a single candle light a dark room. A large number, up to 10000, suits a very small thing: `ball size=0.06 made=glow glow=3000` high above is a sun with sharp shadows.
- `made=glass`, `made=metal` and `made=glow` say what a thing is made of. Without a colour, glass is clear and metal is silver. `shine=0.5` makes glass milky and metal dull. The quick looks show plain colours instead.
- In the realistic look the ground goes on to far hills, and `time sunset` has a gold and violet sky.
- `grass meadow`, `grass dry` or `grass short` lets real blades grow on the ground in the realistic look, and `wind light` or `wind strong` moves them. `grass meadow much=1.5` makes it higher. They give shade, and light shines through them. A road or a pond stays free. The quick looks leave the grass out.
- `water calm`, `water ripples` or `water waves` puts real water in place of the ground in the realistic look. `rain light` or `rain heavy` lets drops make rings on it, and a boat that moves leaves a wake. `pond surface=water` turns a pond into real water. The falling drops themselves are not drawn.
- `surface=wood` gives a thing real grain in the realistic look. There are wood, plaster, paper, stone, brick, cloth, bark, soil, brushed, snow and water. It goes on the main part of the thing. With `colour=` it takes that color, without it has the usual one. `ground stone surface=snow` does the same for the ground.
- `mist far`, `mist low` or `mist both` brings mist in the realistic look, `much=0.5` makes it thinner. `beams soft` or `beams strong` lets lamps glow in the air, and sunlight falls in beams between things. Mirrors and glass show no mist behind them.
- `room sunlit` builds a room around the scene, with a wooden floor and a window behind. The sun falls in by day and in the evening. At night it is the moon, so add a `lamp`. It needs the realistic look. Add `beams soft` to see the light in the air.
- `candle`, `lights` and `globe` are there for this. A globe is hollow glass with ground inside, and `at=X,HEIGHT,Z` puts things into it.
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
- A language model on your own computer writes the scene text. Bowerbird checks every line of it, builds the scene, and holds it against your words: is everyone there, in the right place, seen by the camera, and doing what you said? What is missing or wrong it puts right by itself.
- For a new scene, lines that cannot be built are left out, and Bowerbird tells you which. When nothing can be used, the model gets the reason and tries again, up to three times. For a change it always asks again and leaves nothing out at first.
- Small slips of the model are understood, such as `colour=dark green`. The text that is saved is the tidied one.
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
- Every spoken line comes out equally strong, so lines made one by one fit together. Put `volume=60 duck` after the music, so that the words stay clear.

## How long it takes

Three upright shots of four seconds each, 360 pictures, took six minutes on six cores of a DGX Spark, with four samples in each pixel. `shot` uses every core it may use, up to 48. To leave some free, start it with `taskset -c 0-7 nice -n 19 bowerbird shot ...`. Joining and captions take seconds.

On the graphics chip of a DGX Spark the same look is much faster. A film of the glass example with 120 pictures, 1280x720 and `samples=16`, took 21 to 25 seconds, while other programs also used the chip. Twenty busy processor cores needed 3 to 5 seconds for each picture of it. Scenes with many lamps and much glass take longer: four seconds of film at 1920x1080 with `samples=48` took twelve minutes, with other work on the same chip.

## Limits

- 30 pictures a second, up to 1920x1080 or 1080x1920.
- Each step from the Video menu packs the film again. For many parts and voices, one `bowerbird film` command does it all in one go and keeps the most detail.
- In the window the voice is Heart. `bowerbird voices` lists eight, and `bowerbird say` takes one as its last word.
- Without a graphics card a picture can have up to 1024 pixels on each side, so 576x1024 is the largest upright one.
- A fade is counted in tenths of a second. Each one is the same speed from start to end.
- The window has the ready-made moves. Camera files are for the command line.
- The camera does not avoid objects. Do not let it pass through one.
- Ink, Neon and Blueprint draw their sky as a backdrop, so it stays still while the camera turns.
- In the realistic look, glass does not throw bright curved lines of light on the table, and very fine glass keeps a little sparkle when `samples=` is low.
- `ffmpeg` with libx264 packs the film, and with libass draws the captions.
- Captions hear English only, and they make mistakes. Read them.
