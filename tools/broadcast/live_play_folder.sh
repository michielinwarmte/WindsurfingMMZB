#!/usr/bin/env bash
# Makes the play folder of the live slalom week (Documentation/reports/broadcast/EVENT_WEEK_PLAN.md)
# from the release build in .release/ (tools/release.sh build): the game, the commentary's speech
# program and voice, the launchers and a README.
#
#   tools/broadcast/live_play_folder.sh "<play folder>" ["<older play folder>"] ["<voice pack folder>"]
#
# A voice pack (tools/broadcast/voice_pack/make_pack.py: the real commentator's cloned voice, every line
# of one heat made ahead of time; COMMENTARY_V2_PLAN.md) is copied in as voice_pack_heat1/ with its own
# launcher "0 SHOWCASE". It holds his voice: such a play folder is for Max's PC, not to be passed on.
#
# The older play folder gives body.cfg and push_and_body.cfg (the mouse body's settings Max plays
# with); without it the play launchers use a small settings file with the mouse body on.
# Run it again after a new build: the game's files and the launchers are written again, the
# settings files that are already there are kept (the game saves Max's changes to them).
set -euo pipefail
source "$(dirname "$0")/../common.sh"

dest="${1:?usage: tools/broadcast/live_play_folder.sh <play folder> [<older play folder>] [<voice pack folder>]}"
older="${2:-}"
pack="${3:-}"
release="$REPO_ROOT/.release"
if [[ ! -f "$release/wsim.exe" || ! -f "$release/wsim.pck" ]]; then
	echo "No release build in $release: run tools/release.sh build first." >&2
	exit 1
fi
mkdir -p "$dest"
cp "$release/wsim.exe" "$release/wsim_console.exe" "$release/wsim.pck" "$dest/"
if [[ -f "$release/tts/piper/piper.exe" ]]; then
	rm -rf "$dest/tts"
	cp -r "$release/tts" "$dest/tts"
else
	echo "NO SPEECH PROGRAM in $release/tts: the commentary will be subtitles only (tools/release.sh tts)."
fi

# The settings files: Max's own from an older play folder, else small ones with the mouse body on.
for cfg in body.cfg push_and_body.cfg; do
	if [[ -f "$dest/$cfg" ]]; then
		continue
	fi
	if [[ -n "$older" && -f "$older/$cfg" ]]; then
		cp "$older/$cfg" "$dest/$cfg"
	else
		printf '[body]\r\nmouse_body=true\r\npush_on_mouse=2\r\n' > "$dest/$cfg"
	fi
done
# The broadcast's settings: Max's play settings with the sound set for a broadcast (his play
# settings have the master volume at 5 %: the commentator would not be heard), and the spot's sea at
# 0.7 of its height, as in Max's own settings and as the test heats of 27 November were sailed
# (crests up to about 1.0 m in 30 kt; at 1.0 they are 1.5 m).
if [[ ! -f "$dest/live.cfg" ]]; then
	sed -e 's/^master_volume=.*/master_volume=0.6/' -e 's/^wind_volume=.*/wind_volume=0.3/' \
		-e 's/^water_volume=.*/water_volume=0.4/' -e 's/^sail_volume=.*/sail_volume=0.3/' \
		-e 's/^lake_wave_scale=.*/lake_wave_scale=0.7/' \
		"$dest/push_and_body.cfg" > "$dest/live.cfg"
	if ! grep -q '^lake_wave_scale=' "$dest/live.cfg"; then
		printf '\r\n[waves]\r\nlake_wave_scale=0.7\r\n' >> "$dest/live.cfg"
	fi
	if ! grep -q '^master_volume=' "$dest/live.cfg"; then
		printf '\r\n[audio]\r\nmaster_volume=0.6\r\nwind_volume=0.3\r\nwater_volume=0.4\r\nsail_volume=0.3\r\ncommentary_volume=1.0\r\n' >> "$dest/live.cfg"
	fi
fi

# A launcher: its file name, the settings file, the game's options, then the lines of its remark.
launcher() {
	local name="$1" cfg="$2" options="$3"
	shift 3
	{
		echo "@echo off"
		for line in "$@"; do
			echo "rem $line"
		done
		echo 'cd /d "%~dp0"'
		echo "set \"cfg=%~dp0$cfg\""
		echo 'set "cfg=%cfg:\=/%"'
		echo "start \"\" \"wsim.exe\" -- $options \"--settings=%cfg%\""
	} | sed 's/$/\r/' > "$dest/$name.bat"
}

eight="persona:mara,persona:hana,persona:kofi,persona:liv,persona:noor,persona:tobias,persona:lena,persona:sven"
week="--spot=sotavento --course=pwa_slalom_x --skippers=$eight --spectate=1 --tv=1 --screen=tv --wind=30 --event=sotavento_2026"
keys="Keys: B the ladder (the bracket with the results), Shift+B the standings, H the screen (full / TV / clean), V the commentary on or off, Shift+V the voice alone, T the TV director, Tab next board, L leader, 5-9 a TV shot by hand, - + 0 speed, P freeze, N names, I the AI's head."

if [[ -n "$pack" ]]; then
	rm -rf "$dest/voice_pack_heat1"
	mkdir -p "$dest/voice_pack_heat1"
	cp "$pack"/*.wav "$dest/voice_pack_heat1/"
	launcher "0 SHOWCASE - the real commentator's voice, heat 1 (a test)" live.cfg "$week --event_new=1 --event_save=voice_showcase --commentary_voice_pack=voice_pack_heat1" \
		"A showcase of the commentary in the real commentator's own voice: a test clone (Chatterbox), every line of round 1, heat 1 made ahead of time." \
		"A new week in its own save every time (your saved week is not touched), so it always starts with round 1, heat 1, the heat the voice was made for." \
		"After heat 1 the other heats have other sailors: the commentator then only says the lines without a name. Start this again for heat 1." \
		"HIS VOICE: keep this folder on this PC, do not pass it on (the voice is a test with his OK, not for release)." \
		"$keys"
fi
launcher "1 LIVE - the Sotavento slalom week (goes on where it stopped)" live.cfg "$week" \
	"The live broadcast of the game's slalom week at Sotavento: 64 sailors, 16 heats of 8 per elimination, 11 eliminations." \
	"Heat after heat by itself: a 60 s countdown, the race, the result, the next heat. The TV director films, the commentator talks (a computer voice, NOT the real commentator's) with subtitles." \
	"The week is saved after every heat: start this again and it goes on with the next heat." \
	"$keys"
launcher "2 LIVE - a NEW Sotavento slalom week from heat 1" live.cfg "$week --event_new=1" \
	"The same broadcast, but a new week from the first heat of elimination 1 (the saved week is replaced)." \
	"$keys"
launcher "3 LIVE - the Sotavento slalom week, subtitles only (no voice)" live.cfg "$week --commentary_voice=0" \
	"The same broadcast without the computer voice: the commentary as subtitles only." \
	"$keys"
launcher "4 Watch one Sotavento slalom heat (TV director and commentary, 8 AI boards)" live.cfg \
	"--spot=sotavento --course=pwa_slalom_x --skippers=$eight --spectate=1 --tv=1 --screen=tv --wind=30 --prestart=60" \
	"One heat of eight of the game's own characters on the Sotavento course, no event round it. R: a new race." \
	"$keys"
launcher "5 Sail at Sotavento yourself (body on the mouse)" push_and_body.cfg "--spot=sotavento" \
	"Sail at Sotavento yourself, the push gauge and the body on the mouse (settings in push_and_body.cfg next to this file)." \
	"The game saves to push_and_body.cfg if you change a setting; your own settings are not touched."
launcher "6 Start the game - push and body on the mouse" push_and_body.cfg "" \
	"The start menu with the push gauge AND the body on the mouse (settings in push_and_body.cfg next to this file)."

# The README: what this build is, how to start it, the keys, what is not there yet. The part under
# "KNOWN" comes from tools/broadcast/live_known.txt when it is there (the state of the night).
commit="$(git -C "$REPO_ROOT" log -1 --format='%h, %cd' --date=format:'%d %B %Y %H:%M')"
branch="$(git -C "$REPO_ROOT" rev-parse --abbrev-ref HEAD)"
if [[ -n "$(git -C "$REPO_ROOT" status --porcelain -- Game tools)" ]]; then
	commit="$commit, plus changes not committed yet"
fi
{
	cat <<EOF
Windsurf MMZB - the live slalom week at Sotavento
=================================================

Build: branch $branch at $commit (not pushed, not merged into main).

What it is
----------
The game's own slalom world cup at Fuerteventura, Sotavento, as a live broadcast: 64 sailors,
11 eliminations of 16 heats, the ladder as the tour runs it: round 1 (heats 1-4) is seeds 33-64;
in round 2 (heats 5-8) the first four of one round-1 heat meet four of seeds 17-32; in the
quarter-finals (heats 9-12) the first four of one round-2 heat meet four of seeds 1-16; then
2 semi-finals, the losers' final and the winners' final. The first four of a heat go through.
From the second elimination on, seeds 1-16 are the last elimination's semi-finalists. Every heat is sailed on the
water by eight AI sailors, filmed by the TV director (set to the pictures of the real 2026 streams)
and talked through by the commentator: his lines as subtitles, and said by a computer voice.
The voice is NOT the real commentator's: a ready-made British computer voice. His own voice waits
for his yes.

Start
-----
EOF
	if [[ -n "$pack" ]]; then
		cat <<EOF
0 SHOWCASE - the real commentator's voice, heat 1 (a test).bat
    The commentary in the real commentator's own voice (a test clone, made with his OK; keep this
    folder on this PC). Round 1, heat 1 of a new week in its own save, every line made ahead of
    time ($(ls "$pack"/*.wav | wc -l) lines, each checked). The words are still the game's present
    lines; his own sentences and the storylines come next (COMMENTARY_V2_PLAN.md). After heat 1
    only the lines without a name have his voice: start it again for heat 1.

EOF
	fi
	cat <<EOF
1 LIVE - the Sotavento slalom week (goes on where it stopped).bat
    The broadcast. It runs by itself: a 60 s countdown, the heat, the result, the next heat
    (a heat is over when its fourth board is home: the four who go through; a final when all
    eight are, or a minute after its winner).
    The week is saved after every heat; start it again and it goes on with the next heat.
2 LIVE - a NEW Sotavento slalom week from heat 1.bat
    The same, from the first heat of elimination 1 (the saved week is replaced).
3 LIVE - the Sotavento slalom week, subtitles only (no voice).bat
4 Watch one Sotavento slalom heat (TV director and commentary, 8 AI boards).bat
5 Sail at Sotavento yourself (body on the mouse).bat
6 Start the game - push and body on the mouse.bat

On the screen
-------------
One board at the top left: the heat, its clock, the eight in their order with the gap to the
leader, a green line under the fourth (the cut: the four above it go through), the board the
camera follows in orange; before the start where each sailor comes from (his seed, or his place
in the heat before); after the heat who goes through. In a heat four go through from, the camera
and the commentator follow the fight for fourth first when there is one.

Keys while watching
-------------------
B       the ladder of this elimination as a bracket, with the results: who goes to which heat
        (B again: away)
Shift+B the last elimination's result and the standings (they also come up by themselves when
        the next elimination begins, and at the end of the week)
H       the screen: full (every card and the keys) / TV (what a viewer needs) / clean
V       the commentary on or off;  Shift+V  the voice alone (subtitles stay)
T       the TV director on or off;  5 to 9  one TV shot by hand;  1 to 4  your own cameras
Tab, L  the next board, the leader
- + 0   slower, faster, normal speed;  P  freeze
N       the names above the boards;  I  the AI's head (what a skipper is doing)
R       this heat again with a new start

The results as text
-------------------
After every heat the week writes its results (the standings of all 64 with every elimination's
points, each elimination's first sixteen, the ladder being sailed) to
  %APPDATA%\\Godot\\app_userdata\\Windsurfing Simulator\\event_week_sotavento_2026_results.txt

The sound
---------
The live launchers use live.cfg next to this file: your play settings with the master volume at
60 % and the wind, water and sail sounds lower, so the commentator is heard (your play settings
have the master volume at 5 %). Change it in Settings > Audio (Commentary has its own slider).
The speech program is in the tts folder next to wsim.exe; without it there are subtitles only.

On another PC
-------------
Unzip the folder anywhere and keep its files together (wsim.exe, wsim.pck and the tts folder side
by side). Windows may say the program is unknown: More info > Run anyway. Each PC keeps its own
saved week (in %APPDATA%\Godot\app_userdata\Windsurfing Simulator), so there the week starts at
heat 1. The first heats speak a little later while the voice makes its lines; after that most
lines come straight from the disk.

EOF
	if [[ -f "$REPO_ROOT/tools/broadcast/live_known.txt" ]]; then
		cat "$REPO_ROOT/tools/broadcast/live_known.txt"
	fi
} | sed 's/\r$//' | sed 's/$/\r/' > "$dest/README.txt"

echo "Play folder: $dest"
ls -1 "$dest" | sed 's/^/  /'
du -sh "$dest" | cut -f1
