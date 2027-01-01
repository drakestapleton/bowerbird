#!/bin/sh
# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Drake Stapleton <drake@aienos.com>
# bowerbird scene: words become a scene through a language model. Here a stand-in server answers, well and badly.
# usage: scene.sh PROGRAMS_FOLDER FAKE_WRITER
set -eu
scene=$1/bowerbird-scene
bird=$1/bowerbird
fake=$2
d="$(mktemp -d "${TMPDIR:-/tmp}/bowerbird-words.XXXXXX")"
server=
trap '[ -z "$server" ] || kill "$server" 2>/dev/null || true; rm -rf "$d"' EXIT INT TERM
mkdir "$d/out"
cd "$d/out"
fail() { echo "FAIL bowerbird scene: $*"; exit 1; }
count=0
port=$((20000 + $$ % 20000))
export BOWERBIRD_WRITER_SECONDS=5
unset BOWERBIRD_WRITER || true

# The replies of the server, one after the other.
begin() { : > ../replies; }
raw() { printf "$1" >> ../replies; printf '\n====\n' >> ../replies; }
body() { # STATUS JSON
  printf 'HTTP/1.1 %s\r\nContent-Type: application/json\r\nContent-Length: %s\r\n\r\n' "$1" "${#2}" >> ../replies
  printf '%s\n====\n' "$2" >> ../replies
}
model() { body '200 OK' '{"object":"list","data":[{"id":"stand-in"}]}'; }
says() { body '200 OK' "{\"choices\":[{\"index\":0,\"message\":{\"role\":\"assistant\",\"content\":\"$1\"}}]}"; }
# with ARGUMENTS: run bowerbird-scene against a server with these replies. The exit code goes to got.
with() {
  tries=0
  while :; do
    port=$((port + 1)); tries=$((tries + 1))
    # The last server's READY must be gone. Else this one is stopped before it has begun, and the test waits for it for ever.
    : > ../asked
    "$fake" "$port" < ../replies > ../asked & server=$!
    for wait in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
      grep -aq '^READY' ../asked && break
      kill -0 "$server" 2>/dev/null || break
      sleep 0.05
    done
    grep -aq '^READY' ../asked && break
    kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true; server=
    [ "$tries" -lt 20 ] || fail "the stand-in server did not start"
  done
  job=$1; shift; got=0
  "$scene" "$job" "http://127.0.0.1:$port" "$@" > ../said 2>&1 || got=$?
  kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true; server=
  asked=$(grep -ac '^#### request' ../asked || true)
  count=$((count + 1))
}
expect() { [ "$got" = "$1" ] || fail "$2: expected exit $1, got $got: $(cat ../said)"; }
said() { grep -qF -- "$1" ../said || fail "expected '$1', got: $(cat ../said)"; }
only() { [ "$(ls -A | tr '\n' ' ')" = "$1" ] || fail "unexpected files: $(ls -A)"; }
clean() { rm -f ./*; }
# The plain word matcher must have stepped in, and its project must be there.
stepped_in() {
  expect 0 "$1"; said 'plain word matching'; said "$2"
  only 'a.omscene a.scene.txt '
  grep -q '^cat' a.scene.txt || fail "$1: the word matcher did not place the cat: $(cat a.scene.txt)"
  clean
}

begin; model; says 'time night\ntable\ncat on=table colour=black\n'
with scene a.omscene 'a black cat on a "table" at night \ here'
expect 0 'a good answer'; said 'Written by stand-in. Tries: 1.'
[ "$asked" = 2 ] || fail "a good answer took $asked requests"
printf 'time night\ntable\ncat on=table colour=black\n' | cmp - a.scene.txt || fail 'the scene text is not the answer'
grep -aqF 'a black cat on a \"table\" at night \\ here' ../asked || fail 'the words did not reach the server as text'
grep -aqF '  cat: ' ../asked || fail 'the server was not told about the things'
"$scene" build b.omscene a.scene.txt > /dev/null; cmp a.omscene b.omscene || fail 'the saved text gives another project'
with scene a.omscene 'a cat'; expect 3 'an old project'; [ "$asked" = 0 ] || fail 'the server was asked although the name was taken'
cmp a.omscene b.omscene || fail 'an old project was changed'
clean

begin; model; says 'cat\nzorp size=2\n'
with scene a.omscene 'a cat and a bird'
expect 0 'a word that nobody knows'; said 'Tries: 1.'; said 'I left out what cannot be built'
[ "$asked" = 2 ] || fail "a word that nobody knows took $asked requests"
printf 'cat\nbird\n' | cmp - a.scene.txt || fail "the bird of the wish was not added: $(cat a.scene.txt)"
clean
begin; model; says 'zorp\n'; says 'cat\nbird above=cat\n'
with scene a.omscene 'a cat and a bird'
expect 0 'a repaired answer'; said 'Tries: 2.'
grep -aqF 'line 1: I do not know the word \"zorp\"' ../asked || fail 'the exact reason was not sent back'
clean
begin; model; says 'zorp\n'
with scene a.omscene 'a cat'
[ "$asked" = 4 ] || fail "three refusals took $asked requests"
stepped_in 'three refusals' 'three times. The last reason: line 1: I do not know the word "zorp"'

begin; model; says '<think>the cat\nneeds a hat</think>Here it is:\n```text\ncat\n```\nEnjoy!'
with scene a.omscene 'a cat'
expect 0 'thinking and a fence'; [ "$(cat a.scene.txt)" = cat ] || fail "fence: $(cat a.scene.txt)"
clean
begin; model
raw 'HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n10\r\n{"choices":[{"me\r\n1c\r\nssage":{"content":"cat\\nd"}}\r\n2\r\n]}\r\n0\r\n\r\n'
with scene a.omscene 'a cat'
expect 0 'a reply in parts'; said 'Tries: 1.'; [ "$(cat a.scene.txt)" = cat ] || fail "a reply in parts became: $(cat a.scene.txt)"
clean
begin; model; body '400 Bad Request' '{"error":"unknown setting"}'; says 'cat\n'
with scene a.omscene 'a cat'
expect 0 'a server without extra settings'; said 'Tries: 1.'
clean

# Answers that are of no use
odd() { with scene a.omscene 'a cat'; stepped_in "$1" 'cannot be used'; }
begin; raw 'hello'; odd 'not HTTP'
begin; raw ''; odd 'silence'
begin; raw 'HTTP/1.1 200 OK\r\nContent-Length: 500\r\n\r\n{"data"'; odd 'a reply that stops early'
begin; raw 'HTTP/1.1 200 OK\r\nContent-Length: 99999999999999999999\r\n\r\n{}'; odd 'a length that is too large'
begin; raw 'HTTP/1.1 200 OK\r\nContent-Length: -5\r\n\r\n{}'; odd 'a length below zero'
begin; raw 'HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\nffffffffffffffff\r\n{}'; odd 'a part that is too large'
begin; body '200 OK' '<html>welcome</html>'; odd 'a web page'
begin; body '200 OK' '{"models":[]}'; odd 'other names'
begin; body '200 OK' '{"data":[]}'; odd 'no model'
begin; body '200 OK' '{"data":[{"id":7}]}'; odd 'a number for a name'
begin; body '302 Found' '{}'; odd 'sent elsewhere'
begin; model; body '500 Oh No' '{"error":"out of memory"}'; odd 'a server error'
begin; model; body '200 OK' '{"choices":[{"message":{"content":null}}]}'; odd 'no text'
begin; model; body '200 OK' '{"choices":{"message":{"content":"cat"}}}'; odd 'another form'
begin; model; body '200 OK' "$(printf '%020000d' 0 | tr 0 '[')"; odd 'very deep'
begin; model; body '200 OK' "{\"choices\":[$(printf '%030000d' 0 | sed 's/0/0,/g')0]}"; odd 'very many pieces'
begin; model; says "$(printf '%0200000d' 0)"; odd 'a text that is too long'
begin; raw '@endless'; odd 'a head without end'
begin; model; raw 'HTTP/1.1 200 OK\r\n\r\n{"choices":"@endless'; raw 'x'; odd 'half a reply'
begin; model; raw 'HTTP/1.1 200 OK\r\n\r\n\n@endless'; odd 'a reply without end'
started=$(date +%s)
begin; model; body '503 Service Unavailable' '{"error":"busy"}'; says 'cat\n'
with scene a.omscene 'a cat'; expect 0 'a server that was busy once'; said 'Tries: 1.'; clean
begin; body '503 Service Unavailable' '{"error":{"message":"Loading model","code":503}}'; model; says 'cat\n'
with scene a.omscene 'a cat'; expect 0 'a server that is still loading'; said 'Tries: 1.'; clean
begin; model; body '429 Too Many Requests' '{}'
with scene a.omscene 'a cat'; stepped_in 'a server that stays busy' 'was busy with other work'
begin; model; raw '@hang'
with scene a.omscene 'a cat'; stepped_in 'no reply' 'took too long'
[ $(($(date +%s) - started)) -lt 40 ] || fail 'waiting for a silent server took too long'

# Scene texts that try something
bad() { begin; model; says "$1"; with scene a.omscene 'a cat'; stepped_in "$2" 'three times'; [ ! -e ../evil ] || fail "$2 made a file"; }
# These have a part that can be used. The rest is left out, which the user is told, and it never becomes a file.
partly() { # ANSWER RESULT TRIES WHAT
  begin; model; says "$1"; with scene a.omscene "${wish:-a cat}"
  expect 0 "$4"; said "Tries: $3."; said 'I left out what cannot be built'
  only 'a.omscene a.scene.txt '; [ "$(cat a.scene.txt)" = "$2" ] || fail "$4 became: $(cat a.scene.txt)"
  [ ! -e ../evil ] || fail "$4 made a file"; clean
}
partly 'cat name=../evil\n' 'cat' 1 'a path for a name'
partly 'cat colour=$(touch ../evil)\n' 'cat' 1 'a command for a colour'
partly 'tree count=99999999999\n' 'cat' 1 'too many trees, and nobody asked for one'
partly 'cat\n\u0000\u001b[2J\u0001\n' 'cat' 1 'signs that are not text'
grep -q '[[:cntrl:]]' ../said && fail 'strange signs reached the screen'
partly 'cat turn=1e300\n' 'cat' 1 'an endless cat'
bad '../evil.omscene\n' 'a path for a thing'
bad 'cat; touch ../evil\n' 'a command'
bad '' 'an empty scene'
bad 'I am sorry, I cannot do that.' 'only talk'
begin; body '200 OK' '{"data":[{"id":"x\",\"stream\":true,\"y\":\"../../evil\n"}]}'; says 'cat\n'
with scene a.omscene 'a cat'; expect 0 'a strange model name'
grep -aqF '{"model":"x\",\"stream\":true' ../asked || fail 'the model name was not sent back as text'
clean

# Near misses that models make. The saved text is ordinary scene text, and the strict reader takes it.
means() { # ANSWER LINE...
  begin; model; says "$1"; text=$1; shift
  with scene a.omscene 'justice'; expect 0 "$text"; said 'Tries: 1.'
  for line in "$@"; do printf '%s\n' "$line"; done | cmp -s - a.scene.txt || fail "the answer '$text' became: $(cat a.scene.txt)"
  "$scene" build b.omscene a.scene.txt > /dev/null || fail "the strict reader refused what '$text' became"
  cmp a.omscene b.omscene || fail 'the saved text gives another project'
  clean
}
means 'time: evening\nground=beach\ncat\n' 'time sunset' 'ground sand' 'cat'
means '- cat at = 1, 2, size=2,\n2. dog at=(0,1)\n' 'cat at=1,2' 'dog at=0,1'
means 'ball colour=dark green\nbox color=rusty red\ncone yellow\n' 'ball colour=dark-green' 'box color=red' 'cone colour=yellow'
means 'flower name=rosie colour=red\ntable\nflower rosie on=table\n' 'flower name=rosie colour=red on=table' 'table'
means 'flower rosie\nkey 0 rosie at=0,0\nkey rosie frame=40.5 at=1,0\nkey rosie 150 at=1,1\n' 'flower name=rosie' 'key rosie 0 at=0,0' 'key rosie 40 at=1,0' 'key rosie 120 at=1,1'
means 'tree1 at=0,0\ntree2 at=2,0\n' 'tree at=0,0 name=tree1' 'tree at=2,0 name=tree2'
means 'table\ncat on table\n' 'table' 'cat on=table'
means 'balloon colour=red\nballoon do=rising\ntree size=1\ntree at=1,1\n' 'partyballoon colour=red do=rise' 'tree' 'tree at=1,1'
means 'car name=car\nkey car 0 at=0,0\nkey car 90 at=1,0\ncar do=forward\n' 'car name=car do=forward' 'key car 0 at=0,0' 'key car 90 at=1,0'
means 'pip mood=frightened pose=standing look=camera talk=true\n' 'pip mood=scared pose=auto look=viewer talk=yes'
means 'bench\npip pose=sit\n' 'bench' 'pip pose=sit on=bench'
means 'pip at=1,0.5,0\nbird at=-1,0.5,0\n' 'pip at=1,0' 'bird at=-1,0.5,0'
means 'cat\nkey cat 0 at=0,0,0\nkey cat 40 at=0,1,0\nkey cat 80 at=0,0,0\n' 'cat' 'key cat 0 at=0,0,0' 'key cat 40 at=0,1,0' 'key cat 80 at=0,0,0'
wish='a sleepy ball' partly 'ball mood=sleepy material=wool\nkey ball 40 mood=happy\n' 'ball size=0.45' 1 'feelings of a ball'
wish='a cat, a dog and a bird' partly 'cat\ndog on=dragon\nkey dragon 0 at=1,1\nbird\n' "$(printf 'cat\ndog\nbird')" 1 'a thing that is not there'

# An answer is held against the wish. What is missing is put in, what stands wrong is moved, and nobody is asked again.
fits() { # WISH ANSWER LINE...
  wish=$1; begin; model; says "$2"; answer=$2; shift 2
  with scene a.omscene "$wish"; expect 0 "$wish"; said 'Tries: 1.'
  [ "$asked" = 2 ] || fail "'$wish' took $asked requests"
  for line in "$@"; do grep -qxF -- "$line" a.scene.txt || fail "'$wish': no line '$line' in: $(cat a.scene.txt)"; done
  "$scene" build b.omscene a.scene.txt > /dev/null || fail "the strict reader refused what '$answer' became"
  cmp a.omscene b.omscene || fail "'$wish': the saved text gives another project"
}
gone() { ! grep -q -- "$1" a.scene.txt || fail "'$wish': '$1' is still in: $(cat a.scene.txt)"; }
fits 'a sleepy owl on a stack of books next to a burning candle' 'stack name=books count=3\nowl mood=sleepy on=books\ncandle beside=books\n' \
  'books name=books count=3 spread=0'; gone stack; clean
fits 'a sleepy owl on a stack of books' 'stack name=heap\nowl on=heap\n'; clean
fits 'a boat with two people on a lake' "ground water\nboat\n$(for k in 1 2 3 4 5 6 7 8 9 10 11 12; do printf 'person in=boat\\n'; done)person in=" 'ground water'
[ "$(grep -c '^person' a.scene.txt)" = 2 ] || fail "a reply that ran away left: $(cat a.scene.txt)"; clean
fits 'a boat and a few fish on a lake' "ground water\nboat\n$(for k in 1 2 3 4 5 6 7 8 9 10 11 12; do printf 'fish do=forward\\n'; done)" 'boat'
[ "$(grep -c '^fish' a.scene.txt)" = 3 ] || fail "one line twelve times left: $(cat a.scene.txt)"; clean
fits 'two robots, one is happy and the other is sad' 'robot name=happy robot mood=happy\nrobot name=sad robot mood=sad\nkey happy robot 60 pose=wave\n' \
  'robot name=happy-robot mood=happy' 'robot name=sad-robot mood=sad' 'key happy-robot 60 pose=wave'; clean
fits 'a penguin on a piece of ice in the sea' 'ground water\npenguin on=ice\nice\n' 'penguin on=ice' 'island name=ice colour=ice'; clean
fits 'a bear and a rabbit eat cake at a table' 'table\ncake on=table\nbear on=table\nrabbit on=table\n' 'bear around=table' 'rabbit around=table'; clean
fits 'a small penguin follows its mother' 'penguin name=mother do=forward\npenguin name=baby on=mother size=0.6\n'; gone 'on=mother'; clean
fits 'santa puts a present under a christmas tree' 'tree\ngift under=tree\nsanta\n' 'gift under=tree'; grep -q '^pine' a.scene.txt || fail 'a christmas tree is no fir tree'; clean
fits 'a white boat next to a red pot' 'boat colour=white\npot colour=red\nboat beside=pot\n' 'boat colour=white beside=pot'; clean
fits 'a cowboy rides a brown horse' 'horse colour=brown do=forward\ncowboy on=horse do=forward\n' 'cowboy on=horse'; clean
fits 'a girl builds a tower of blocks' 'girl\nbox colour=red\nbox colour=blue\nbox colour=green\n' 'girl'
[ "$(grep -c '^box.*count=5.*spread=0' a.scene.txt)" = 1 ] || fail "blocks of a tower became: $(cat a.scene.txt)"; clean
fits 'a small robot waters a flower' 'ground grass\nrobot\nflower\nlamp glow=1\n' 'flower'; gone lamp; clean
fits 'a tiny mouse' 'mouse size=0.2\n' 'mouse size=0.5'; clean
fits 'a pigeon walks in front of a man' 'man\npigeon front=man do=forward\n' 'pigeon front=man do=forward high=0'; clean
fits 'a chicken crosses the road' 'road\nchicken\nkey chicken 0 at=-2,0\nkey chicken 60 at=2,0\n' 'road'; [ "$(grep -c '^key chicken [0-9]* at=0.0,' a.scene.txt)" = 2 ] || fail "the chicken went along the road: $(cat a.scene.txt)"; clean
fits 'a cat does a dance' 'cat\nkey cat 40 do=spin\n' 'cat do=spin'; clean

# Kinds of fault that were found with stories that nobody here had seen before
has() { # WISH ANSWER WORDS...
  w=$1; x=$2; shift 2; fits "$w" "$x"
  for line in "$@"; do grep -q -- "$line" a.scene.txt || fail "'$w': no '$line' in: $(cat a.scene.txt)"; done
}
has 'two robots sit at a table with a cake on it and look at each other' 'table\ncake on=table\nrobot name=a around=table pose=sit\nrobot name=b around=table\n' 'robot name=a around=table pose=sit' 'robot name=b around=table pose=sit'; clean
has 'a car drives to a tree at sunset' 'time night\nsky stars\ncar do=forward\ntree\n' 'time sunset'; gone 'sky stars'; clean
has 'a cat sleeps on a chair, with a ball on the floor in front' 'chair\ncat on=chair pose=lie mood=sleepy\nball held=cat\n' 'front=chair'; gone 'held='; clean
has 'a creature is jumping on the sofa' 'sofa\npip do=hop beside=sofa\n' 'on=sofa' 'do=hop'; clean
has 'a rabbit hides behind a log while a fox looks for it' 'log\nrabbit beside=log\nfox\n' 'pose=hide' 'behind=log' 'look=around'; clean
has 'a small creature is scared of a big mushroom' 'mushroom\npip mood=scared look=mushroom\n' 'mushroom size='; clean
has 'a horse stands beside a house' 'house name=barn\nhorse beside=barn\nhouse\n' 'horse beside='
[ "$(grep -c '^house' a.scene.txt)" = 1 ] || fail "a house that nobody asked for stayed: $(cat a.scene.txt)"; clean
has 'a robot on top of a hill at night, with stars above' 'time night\nhill\nrobot on=hill\nstar count=5\n' 'robot'; gone '^star'; clean
has 'three balloons float up over a fence' 'fence\npartyballoon above=fence\npartyballoon above=fence\npartyballoon above=fence\n' 'do=rise'; clean

has 'a cat sleeps on a bed, with a gift on the floor in front of the bed' 'bed\ncat on=bed mood=sleepy pose=lie\ngift on=bed\n' 'gift.*front=bed'; clean
has 'a penguin watches a whale swim by' 'ground water\npenguin look=whale\nwhale do=forward\nkey penguin 60 look=viewer\n' 'look=whale'; gone 'look=viewer'; clean
has 'a boat on a lake' 'ground water\nboat\nfish do=forward\nfish do=forward\n' 'boat'; gone fish; clean

# A change begins with the saved text.
printf 'table\ncat on=table colour=red\n' > old.txt; "$scene" build old.omscene old.txt > /dev/null
cp old.omscene ../old.omscene; cp old.scene.txt ../old.scene.txt; rm old.txt
begin; model; says 'table\ncat on=table colour=blue\n'
with change old.omscene a.omscene 'make the cat blue'
expect 0 'a change'; grep -q blue a.scene.txt || fail 'the change is not in the new text'
grep -aqF 'table\u000acat on=table colour=red' ../asked || fail 'the old scene text was not sent'
rm a.omscene a.scene.txt
begin; raw 'x'; with change old.omscene a.omscene 'make the cat blue'
expect 0 'a change without a model'; said 'plain word matching'
grep -q '^cat on=table colour=blue' a.scene.txt || fail "the plain change: $(cat a.scene.txt)"
cmp old.omscene ../old.omscene && cmp old.scene.txt ../old.scene.txt || fail 'the old scene was changed'
rm a.omscene a.scene.txt old.scene.txt
begin; model; with change old.omscene a.omscene 'make the cat blue'
expect 52 'no text beside the project'; [ "$asked" = 0 ] || fail 'the server was asked without a scene text'
only 'old.omscene '; clean

# No server at all
want() { code=$1; shift; got=0; "$@" > ../said 2>&1 || got=$?; expect "$code" "$*"; count=$((count + 1)); }
nobody=http://127.0.0.1:1
want 0 env BOWERBIRD_WRITER=$nobody "$bird" scene a.omscene 'a small cat on a table'; stepped_in 'nobody there' 'No language model answered'
# words TEXT LINE...: the plain word matcher makes exactly these lines
words() {
  text=$1; shift
  want 0 "$scene" scene $nobody a.omscene "$text"
  for line in "$@"; do printf '%s\n' "$line"; done | cmp -s - a.scene.txt || fail "the plain words '$text' became: $(cat a.scene.txt)"
  clean
}
words 'a shy creature stands in the snow at night and looks up at a star, then gets excited and waves at us' \
  'ground snow' 'time night' 'pip mood=shy look=star' 'key pip 60 mood=excited pose=wave look=viewer' 'star'
words 'a ball beside a robot that waves' 'ball size=0.3 beside=robot' 'robot pose=wave'
words 'a robot and a creature talk to each other' 'robot look=pip talk=yes' 'pip look=robot talk=yes'
words 'a cake on a round table' 'cake on=table' 'table'
words 'a rocket takes off from a hill' 'rocket do=rise' 'hill'
words 'a sleepy cat' 'cat mood=sleepy'
words 'a fox and a crow, the crow sits on a branch' 'fox' 'bird on=tree' 'tree'
words 'a cat sits on the roof of a red house' 'cat on=house pose=sit' 'house colour=red'
words 'a robot carries a box, a dog sits next to a tree' 'robot' 'box held=robot' 'dog beside=tree pose=sit' 'tree'
words 'a knight on a white horse walks past a castle' 'knight on=horse' 'horse colour=white do=forward' 'castle'
words 'a girl blows out the candles on her cake' 'girl' 'candle count=3 on=cake' 'cake'
words 'a tower of blocks next to a boy' 'box count=5 spread=0 beside=boy' 'boy size=1.5'
words 'a nurse gives a teddy bear to a boy who sits on a bed' 'woman do=forward' 'bear size=0.6 held=woman' 'boy on=bed pose=sit' 'bed'
words 'an owl watches a fox from a tree' 'owl on=tree look=fox' 'fox' 'tree'
words 'a turtle carries a tiny house on its back up a hill' 'turtle on=hill' 'house size=0.2 on=turtle' 'hill'
words 'a deer drinks from a lake' 'deer beside=pond' 'pond'
words 'a truck full of pumpkins' 'truck' 'pumpkin count=3 on=truck'
words 'a robot in the rain, then the sun comes out' 'sky storm' 'robot' 'sun do=rise'
words 'a dog in a red car' 'dog on=car' 'car colour=red'
words 'a chef shows a pizza and a dog looks up at it' 'person' 'pizza' 'dog look=pizza'
words 'a fox and a rabbit dance around a campfire' 'fox do=sway around=campfire' 'rabbit do=sway around=campfire' 'campfire'
want 0 "$scene" scene $nobody a.omscene 'a sleepy ball'; said 'It has no face, so its feeling cannot be shown: ball'; clean
words 'a sleepy ball' 'ball size=0.3'
words 'a sad snowman in the snow' 'ground snow' 'snowman mood=sad'
words 'three balloons, red, yellow and blue, float up over a fence' 'partyballoon count=3 colour=red,yellow,blue do=rise above=fence' 'fence'
words 'two robots sit at a table and look at each other' 'robot count=2 around=table pose=sit look=robot' 'table'
words 'a whale swims past a boat with a man in it' 'whale do=forward' 'boat' 'person in=boat'
words 'a boat sails past an island with one palm' 'boat do=forward' 'island' 'palm on=island'
words 'a lion and a rabbit look at each other angrily across a round table with a pizza on it' 'lion around=table mood=angry look=rabbit' 'rabbit around=table mood=angry look=lion' 'table' 'pizza on=table'
words 'two bears sit on a bench with a lamp post beside it' 'bear count=2 on=bench pose=sit' 'bench' 'streetlamp beside=bench'
want 0 "$scene" scene $nobody a.omscene 'a robot in the rain'; said 'Falling rain and snow cannot be shown yet'; clean
words 'four flowers in a row' 'flower count=4 spread=row'
words 'a creature jumps on a sofa' 'pip do=hop on=sofa' 'sofa'
want 51 env BOWERBIRD_WRITER=$nobody "$bird" scene a.omscene 'justice and freedom'; only ''
want 2 env BOWERBIRD_WRITER=https://127.0.0.1:1 "$bird" scene a.omscene 'a cat'; said 'https is not supported'; only ''
want 2 env BOWERBIRD_WRITER=$nobody "$bird" scene a.txt 'a cat'; only ''
want 2 env BOWERBIRD_WRITER=$nobody "$bird" scene a.omscene '   '; only ''
want 2 env BOWERBIRD_WRITER=$nobody "$bird" scene a.omscene; only ''
want 3 env BOWERBIRD_WRITER=$nobody "$bird" scene no-folder/a.omscene 'a cat'; only ''
echo "PASS bowerbird scene: $count runs with good, broken, endless, silent and hostile answers. No answer ever left a wrong file"
