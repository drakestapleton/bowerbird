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

begin; model; says 'cat\ndragon size=2\n'; says 'cat\nbird above=cat\n'
with scene a.omscene 'a cat and a bird'
expect 0 'a repaired answer'; said 'Tries: 2.'
grep -aqF 'line 2: I do not know the word \"dragon\"' ../asked || fail 'the exact reason was not sent back'
clean
begin; model; says 'dragon\n'
with scene a.omscene 'a cat'
[ "$asked" = 4 ] || fail "three refusals took $asked requests"
stepped_in 'three refusals' 'three times. The last reason: line 1: I do not know the word "dragon"'

begin; model; says '<think>the cat\nneeds a hat</think>Here it is:\n```text\ncat\n```\nEnjoy!'
with scene a.omscene 'a cat'
expect 0 'thinking and a fence'; [ "$(cat a.scene.txt)" = cat ] || fail "fence: $(cat a.scene.txt)"
clean
begin; model
raw 'HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n10\r\n{"choices":[{"me\r\n1c\r\nssage":{"content":"cat\\nd"}}\r\n2\r\n]}\r\n0\r\n\r\n'
says 'cat\ndog\n'
with scene a.omscene 'a cat'
expect 0 'a reply in parts'; said 'Tries: 2.'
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
begin; model; body '429 Too Many Requests' '{}'
with scene a.omscene 'a cat'; stepped_in 'a server that stays busy' 'was busy with other work'
begin; model; raw '@hang'
with scene a.omscene 'a cat'; stepped_in 'no reply' 'took too long'
[ $(($(date +%s) - started)) -lt 30 ] || fail 'waiting for a silent server took too long'

# Scene texts that try something
bad() { begin; model; says "$1"; with scene a.omscene 'a cat'; stepped_in "$2" 'three times'; [ ! -e ../evil ] || fail "$2 made a file"; }
bad 'cat name=../evil\n' 'a path for a name'
bad '../evil.omscene\n' 'a path for a thing'
bad 'cat; touch ../evil\n' 'a command'
bad 'cat colour=$(touch ../evil)\n' 'a command for a colour'
bad 'cat\n\u0000\u0001' 'signs that are not text'
bad 'tree count=99999999999\n' 'too many trees'
bad 'cat size=1e300\n' 'an endless cat'
bad '' 'an empty scene'
bad 'I am sorry, I cannot do that.' 'only talk'
begin; body '200 OK' '{"data":[{"id":"x\",\"stream\":true,\"y\":\"../../evil\n"}]}'; says 'cat\n'
with scene a.omscene 'a cat'; expect 0 'a strange model name'
grep -aqF '{"model":"x\",\"stream\":true' ../asked || fail 'the model name was not sent back as text'
clean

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
words 'a ball beside a robot that waves' 'ball beside=robot' 'robot pose=wave'
words 'a robot and a creature talk to each other' 'robot look=pip talk=yes' 'pip look=robot talk=yes'
words 'a cake on a round table' 'cake on=table' 'table'
words 'a rocket takes off from a hill' 'rocket do=rise' 'hill'
words 'a sleepy cat' 'cat'
want 51 env BOWERBIRD_WRITER=$nobody "$bird" scene a.omscene 'justice and freedom'; only ''
want 2 env BOWERBIRD_WRITER=https://127.0.0.1:1 "$bird" scene a.omscene 'a cat'; said 'https is not supported'; only ''
want 2 env BOWERBIRD_WRITER=$nobody "$bird" scene a.txt 'a cat'; only ''
want 2 env BOWERBIRD_WRITER=$nobody "$bird" scene a.omscene '   '; only ''
want 2 env BOWERBIRD_WRITER=$nobody "$bird" scene a.omscene; only ''
want 3 env BOWERBIRD_WRITER=$nobody "$bird" scene no-folder/a.omscene 'a cat'; only ''
echo "PASS bowerbird scene: $count runs with good, broken, endless, silent and hostile answers. No answer ever left a wrong file"
