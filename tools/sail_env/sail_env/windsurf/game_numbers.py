"""The numbers the fork takes from the game (SPEC.md section 2), read from the game's own files.

    python -I -m sail_env.windsurf.game_numbers          # (from tools/sail_env) re-reads the game, writes game_numbers.json

The fork never types these numbers in twice: `load()` reads `game_numbers.json`, which this script writes from the
GDScript constants and the wind-shadow resource. Run it again after the game changes one of them.
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[3]  # tools/sail_env/sail_env/windsurf -> the repository
GAME = REPO / "Game"
JSON_PATH = HERE / "game_numbers.json"

# (key in the JSON, file under Game/, the name in that file). A GDScript `const NAME: float = 1.0` or `var NAME: float = 1.0`,
# or a `.tres` line `name = 1.0`.
SOURCES = [
    ("rules.hull_m", "race/race_rules.gd", "HULL_M"),
    ("rules.contact_m", "race/race_rules.gd", "CONTACT_M"),
    ("rules.closing_ms", "race/race_rules.gd", "CLOSING_MS"),
    ("rules.near_m", "race/race_rules.gd", "NEAR_M"),
    ("rules.zone_m", "race/race_rules.gd", "ZONE_M"),
    ("rules.incident_s", "race/race_rules.gd", "INCIDENT_S"),
    ("rules.board_incident_s", "race/race_rules.gd", "BOARD_INCIDENT_S"),
    ("rules.time_penalty_s", "race/race_rules.gd", "TIME_PENALTY_S"),
    ("rules.full_turn_deg", "race/race_rules.gd", "FULL_TURN_DEG"),
    ("shadow.length_m", "config/wind_shadow_default.tres", "length_m"),
    ("shadow.deficit", "config/wind_shadow_default.tres", "deficit"),
    ("shadow.half_width_m", "config/wind_shadow_default.tres", "half_width_m"),
    ("shadow.spread_deg", "config/wind_shadow_default.tres", "spread_deg"),
    ("shadow.full_until_m", "config/wind_shadow_default.tres", "full_until_m"),
    ("shadow.most_deficit", "config/wind_shadow_default.tres", "most_deficit"),
    ("shadow.stern_bend_deg", "config/wind_shadow_default.tres", "stern_bend_deg"),
    ("slalom.wait_upwind_m", "race/race_courses.gd", "SLALOM_WAIT_UPWIND_M"),
    ("slalom.farthest_crossing_m", "race/race_courses.gd", "SLALOM_FARTHEST_CROSSING_M"),
    ("slalom.dive_twa_deg", "race/race_courses.gd", "SLALOM_DIVE_TWA_DEG"),
    ("slalom.line_inset_m", "race/race_courses.gd", "SLALOM_LINE_INSET_M"),
    ("area.across_m", "race/sailing_area.gd", "ACROSS_M"),
    ("area.downwind_m", "race/sailing_area.gd", "DOWNWIND_M"),
    ("area.slalom_upwind_m", "race/sailing_area.gd", "SLALOM_UPWIND_M"),
    ("area.spawn_apart_m", "race/sailing_area.gd", "SPAWN_APART_M"),
    ("drops.anywhere_margin_m", "dev/run_race.gd", "ANYWHERE_MARGIN_M"),
    ("drops.anywhere_open_m", "dev/run_race.gd", "ANYWHERE_OPEN_M"),
    ("drops.irons_deg", "dev/run_race.gd", "DROP_IRONS_DEG"),
    ("drops.close_deg", "dev/run_race.gd", "DROP_CLOSE_DEG"),
    ("score.at_s", "dev/run_race.gd", "START_SCORE_AT_S"),
    ("driver.full_stick_deg", "race/learned_skipper.gd", "TWA_FULL_STICK_DEG"),
    ("driver.dead_band_deg", "race/learned_skipper.gd", "TWA_DEAD_BAND_DEG"),
    ("driver.request_every_s", "race/learned_skipper.gd", "TACK_REQUEST_EVERY_S"),
    ("driver.tack_hold_s", "race/learned_skipper.gd", "TACK_HOLD_S"),
    ("driver.clear_tack_from_deg", "race/learned_skipper.gd", "CLEAR_TACK_FROM_DEG"),
    ("driver.clear_tack_to_deg", "race/learned_skipper.gd", "CLEAR_TACK_TO_DEG"),
    ("controller.tack_up_to_twa_deg", "windsurfer/player_controller.gd", "tack_up_to_twa_deg"),
    ("controller.manoeuvre_timeout_s", "windsurfer/player_controller.gd", "manoeuvre_timeout_s"),
    ("shore.step_m", "race/shore_lookout.gd", "STEP_M"),
    ("shore.room_m", "race/shore_lookout.gd", "ROOM_M"),
    ("shore.deep_m", "race/shore_lookout.gd", "DEEP_M"),
]

# Read from the game's code by eye on 18 December 2026, not by a pattern (a literal inside a function, or a knot
# written as a division): SPEC.md section 2.
FIXED = {
    "knot_ms": 1852.0 / 3600.0,             # SimMath.KNOT_MS
    "area.spawn_inside_m": 20.0,            # SailingArea.random_point(rng, 20.0) in spawn_places()
    "controller.gybe_ends_below_deg": 120.0,  # the literal 120.0 in PlayerController._manoeuvre_turn()
}


def read_value(text: str, name: str) -> float:
    """The number a GDScript constant or variable, or a .tres property, is set to."""
    patterns = [
        r"^\s*(?:const|var)\s+%s\s*:\s*float\s*=\s*([-+0-9.eE]+)" % re.escape(name),
        r"^\s*%s\s*=\s*([-+0-9.eE]+)\s*$" % re.escape(name),
    ]
    for pattern in patterns:
        m = re.search(pattern, text, re.M)
        if m:
            return float(m.group(1))
    raise KeyError(name)


def export() -> dict:
    """Read every number of SOURCES from the game's files (raises if one is missing)."""
    numbers = dict(FIXED)
    cache = {}
    for key, rel, name in SOURCES:
        if rel not in cache:
            cache[rel] = (GAME / rel).read_text(encoding="utf-8")
        numbers[key] = read_value(cache[rel], name)
    return dict(sorted(numbers.items()))


def load(path: Path = JSON_PATH) -> dict:
    """The numbers as the fork uses them (a flat dict, keys as in SPEC.md section 2)."""
    return json.loads(Path(path).read_text(encoding="utf-8"))


def main(argv=None) -> int:
    numbers = export()
    JSON_PATH.write_text(json.dumps(numbers, indent=1) + "\n", encoding="utf-8")
    print("wrote %s (%d numbers)" % (JSON_PATH, len(numbers)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
