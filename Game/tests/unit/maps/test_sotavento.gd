extends GutTest
## Fuerteventura, Sotavento (backlog E04.S12, package P2; Documentation/reports/spots/sotavento/PLAN.md):
## the height grid and the water level (the tide), the terrain drawn from the grid (HeightTerrain), the
## spot's start on the water, the sailing scene, the start menu's button, and what makes it the PWA's
## spot: the buildings from OpenStreetMap, the event site and the Slalom X course (PLAN.md section 6).
## Points are in the spot's frame (REGCAN95 / UTM 28N, metres east and north).

const SPOT_PATH: String = "res://maps/sotavento/spot.tres"
const GRID_PATH: String = "res://maps/sotavento/terrain/near_heights.json"
const FAR_GRID_PATH: String = "res://maps/sotavento/terrain/far_heights.json"
const ENVIRONMENT_PATH: String = "res://maps/sotavento/environment_sotavento.tres"
const SAIL_SCENE: String = "res://maps/sotavento/sail_sotavento.tscn"
## The René Egli Center, the PWA event site: the game's origin.
const CENTRE: Vector2 = Vector2(574164.0, 3112474.0)
## 100 m out from the centre towards the sea (bearing 125): the lagoon's floor, about 0.45 m above mean
## sea level; 225 m out: the bar's crest, about 1.4 m (spot_build.py, the config's lagoon and bar heights,
## checked against photos at high and low tide: PLAN.md section 6).
const LAGOON_FLATS: Vector2 = Vector2(574246.0, 3112417.0)
const BAR: Vector2 = Vector2(574348.0, 3112345.0)

var _spot: Spot
var _saved_values: SettingsValues
var _saved_path: String


func before_all() -> void:
	_spot = load(SPOT_PATH)


func before_each() -> void:
	# The tests use their own settings and never write the player's settings file.
	_saved_values = GameSettings.values
	_saved_path = GameSettings.path
	GameSettings.values = SettingsValues.new()
	GameSettings.path = "user://test_sotavento_settings.cfg"


func after_each() -> void:
	GameSettings.values = _saved_values
	GameSettings.path = _saved_path


func _height(grid: TerrainGrid, east_north: Vector2) -> float:
	var at: Vector3 = _spot.map_config.lv95_to_game(east_north.x, east_north.y, 0.0)
	return grid.height_at(at.x, at.z)


func test_the_origin_is_the_pwa_event_site() -> void:
	assert_eq(_spot.map_config.origin_east_m, CENTRE.x)
	assert_eq(_spot.map_config.origin_north_m, CENTRE.y)
	assert_eq(_spot.map_config.lake_level_m, 0.0, "the game's zero is mean sea level")


func test_the_water_level_floods_the_lagoon_and_not_the_bar() -> void:
	var grid: TerrainGrid = TerrainGrid.load_from(GRID_PATH)
	var flats_m: float = _height(grid, LAGOON_FLATS)
	var bar_m: float = _height(grid, BAR)
	assert_between(flats_m, 0.2, 0.86, "the lagoon's floor between mean sea level and mean high water")
	assert_gt(bar_m, 1.25, "the bar's crest above spring high water (a thin strip at high tide)")
	assert_lt(bar_m, 2.0, "and no higher: the high-tide photos show a low bar")
	grid.lower_by(1.1)
	assert_lt(_height(grid, LAGOON_FLATS), -0.3, "the lagoon one sheet of water at the session's high water")
	assert_gt(_height(grid, BAR), 0.0, "the bar stays dry")
	assert_almost_eq(_height(grid, BAR), bar_m - 1.1, 1e-4)


func test_the_lagoon_is_drained_at_low_water() -> void:
	var grid: TerrainGrid = TerrainGrid.load_from(GRID_PATH)
	grid.lower_by(-0.8)
	assert_gt(_height(grid, LAGOON_FLATS), 0.5, "dry at mean low water: you walk out to the sea")


func test_the_environment_applies_the_water_level() -> void:
	var environment: EnvironmentConfig = (load(ENVIRONMENT_PATH) as EnvironmentConfig).duplicate()
	environment.water_level_m = 0.4
	var lowered: TerrainGrid = environment.depth_grid()
	var plain: TerrainGrid = TerrainGrid.load_from(GRID_PATH)
	assert_almost_eq(_height(lowered, BAR), _height(plain, BAR) - 0.4, 1e-4)


func test_the_start_is_in_the_event_area() -> void:
	var environment: EnvironmentConfig = (load(ENVIRONMENT_PATH) as EnvironmentConfig).duplicate()
	environment.water_level_m = _spot.water_level_m
	var grid: TerrainGrid = environment.depth_grid()
	var start: Vector3 = _spot.start_position()
	assert_lt(grid.height_at(start.x, start.z), -3.0, "deep enough for the fin, room to bear away")
	assert_lt(start.distance_to(Vector3.ZERO), 600.0, "in front of the event site")
	var tower: Vector3 = _spot.map_config.lv95_to_game(PwaEventSite.TOWER.x, PwaEventSite.TOWER.y, 0.0)
	assert_lt(Vector2(start.x - tower.x, start.z - tower.z).length(), 260.0, "off the judges' tower (Max: start in the event area)")
	# The start heading runs out to sea: deeper water 300 m ahead.
	var ahead: Vector3 = start + 300.0 * Vector3(sin(deg_to_rad(_spot.start_heading_deg)), 0.0, -cos(deg_to_rad(_spot.start_heading_deg)))
	assert_lt(grid.height_at(ahead.x, ahead.z), grid.height_at(start.x, start.z), "deeper ahead")


func test_the_far_grid_has_the_jandia_mountains_and_the_deep_sea() -> void:
	var far: TerrainGrid = TerrainGrid.load_from(FAR_GRID_PATH)
	assert_not_null(far)
	var lowest: float = INF
	var highest: float = -INF
	for row: int in range(0, far.rows, 16):
		for column: int in range(0, far.columns, 16):
			var height: float = far.height_at(far.x0_m + column * far.cell_m, far.z0_m + row * far.cell_m)
			lowest = minf(lowest, height)
			highest = maxf(highest, height)
	assert_gt(highest, 600.0, "the Jandia ridge (Pico de la Zarza, 807 m)")
	assert_lt(lowest, -1000.0, "the deep channel off the island")


func test_a_grid_mesh_has_its_squares_and_its_skirt() -> void:
	var quads: int = 4
	var mesh: ArrayMesh = HeightTerrain.grid_mesh(100.0, quads)
	var arrays: Array = mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var border: int = 4 * quads
	assert_eq(vertices.size(), (quads + 1) * (quads + 1) + border, "the grid and a skirt vertex under each border vertex")
	assert_eq(indices.size(), quads * quads * 6 + border * 12, "two triangles a square, four a skirt piece (both faces)")
	var skirt: int = 0
	for mark: Vector2 in marks:
		if mark.x > 0.5:
			skirt += 1
	assert_eq(skirt, border)
	assert_almost_eq(vertices[0], Vector3(-50.0, 0.0, -50.0), Vector3.ONE * 1e-4, "centred on its origin")


func test_the_terrain_builds_its_chunks_from_the_grid() -> void:
	var terrain: HeightTerrain = HeightTerrain.new()
	terrain.heights_json = GRID_PATH
	terrain.chunk_m = 4000.0
	terrain.levels = [Vector2(100.0, 3000.0), Vector2(400.0, 0.0)]
	terrain.water_level_m = 1.1
	add_child_autofree(terrain)
	# 12 km a side in chunks of 4 km: 3 x 3, two detail levels each.
	assert_eq(terrain.get_child_count(), 18)
	var first: MeshInstance3D = terrain.get_child(0) as MeshInstance3D
	assert_eq(first.visibility_range_end, 3000.0)
	assert_gt(first.custom_aabb.size.y, 50.0, "the box holds the heights the shader lifts the mesh to")
	assert_almost_eq(terrain.material.get_shader_parameter("height_offset_m"), terrain.grid.height_offset_m(), 1e-6)
	assert_almost_eq(terrain.material.get_shader_parameter("water_level_m"), 1.1, 1e-6)


func test_the_sailing_scene_sails_at_sotavento() -> void:
	var scene: SailingScene = (load(SAIL_SCENE) as PackedScene).instantiate()
	add_child_autofree(scene)
	await wait_physics_frames(3)
	var windsurfer: WindsurferNode = scene.get_node("Windsurfer")
	assert_almost_eq(windsurfer.environment.water_level_m, _spot.water_level_m, 1e-6)
	assert_almost_eq(windsurfer.wind_config.from_bearing_deg, _spot.wind_from_deg, 1e-6, "the trade wind's direction")
	assert_true(windsurfer.sim.water is LakeWaveField, "the spot's own sea, grown over its fetch")
	assert_not_null(scene.shore_grid, "the shore check reads the depth grid")
	var terrain: HeightTerrain = scene.get_node("Map/NearTerrain")
	assert_almost_eq(terrain.water_level_m, _spot.water_level_m, 1e-6, "the terrain at the same water level")


func test_the_start_menu_offers_sotavento() -> void:
	var start_menu_script: GDScript = load("res://ui/start_menu.gd")
	var play_options: Dictionary = start_menu_script.get_script_constant_map()["PlayOption"]
	GameSettings.values.last_play_option = play_options["SAIL_SOTAVENTO"]
	var menu: Node = (load("res://ui/start_menu.tscn") as PackedScene).instantiate()
	add_child_autofree(menu)
	var button: Button = menu.get_node("%SailSotaventoButton")
	assert_eq(button.text, "Sotavento")
	assert_true(button.has_focus(), "the last choice has the focus")
	assert_eq(start_menu_script.get_script_constant_map()["SAIL_SOTAVENTO_SCENE"], SAIL_SCENE)


func test_the_settings_remember_the_sotavento_choice() -> void:
	var saved: SettingsValues = SettingsValues.new()
	saved.last_play_option = 6
	var config: ConfigFile = ConfigFile.new()
	saved.write_to(config)
	var loaded: SettingsValues = SettingsValues.new()
	loaded.read_from(config)
	assert_eq(loaded.last_play_option, 6)


func test_the_buildings_stand_on_the_ground_by_the_event_site() -> void:
	var buildings: SpotBuildings = SpotBuildings.new()
	buildings.buildings_json = "res://maps/sotavento/buildings.json"
	add_child_autofree(buildings)
	assert_gt(buildings.count, 300, "the hotels, Costa Calma and the event tent from OpenStreetMap")
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://maps/sotavento/buildings.json"))
	var tallest: float = 0.0
	var tents: int = 0
	for building: Dictionary in info["buildings"]:
		tallest = maxf(tallest, float(building["height_m"]))
		assert_gt(float(building["base_m"]), 0.4, "no building stands in the water")
		if building["kind"] == "tent":
			tents += 1
	assert_almost_eq(tallest, 24.0, 0.01, "the Paradisus hotel's main block: eight floors")
	assert_gt(tents, 0, "the event's big tent")


func test_the_pwa_course_loads_from_the_spots_folder() -> void:
	var course: Course = RaceCourses.load_named("pwa_slalom_x", _spot.map_config, _spot.courses_folder)
	assert_not_null(course, "res://maps/sotavento/courses/pwa_slalom_x.json")
	var environment: EnvironmentConfig = (load(ENVIRONMENT_PATH) as EnvironmentConfig).duplicate()
	environment.water_level_m = 0.0
	var grid: TerrainGrid = environment.depth_grid()
	for mark: CourseMark in course.marks:
		var depth_m: float = -grid.height_at(mark.position.x, mark.position.y)
		assert_gt(depth_m, 2.0, "mark %s in water deep enough to race, even at mean sea level" % mark.id)
		# The course rebuilt from the stream's replays (27 November 2026) is 2.7 km long: its start lies
		# about 2.3 km up the coast and out from the event site, and it finishes in front of the tower.
		assert_lt(Vector2(mark.position.x, mark.position.y).length(), 2600.0, "within reach of the event site")


func test_the_event_site_puts_its_buoys_on_the_water() -> void:
	var site: PwaEventSite = PwaEventSite.new()
	site.map_config = _spot.map_config
	site.heights_json = GRID_PATH
	site.course_json = "res://maps/sotavento/courses/pwa_slalom_x.json"
	site.water_level_m = _spot.water_level_m
	add_child_autofree(site)
	# Six buoys (the two line ends' pins and four gybe marks), two committee boats, four box corners.
	assert_eq(site.buoy_count(), 12)
	assert_not_null(site.get_node_or_null("JudgesTower"))
	site.show_course_buoys(false)
	assert_false(site.get_node("CourseBuoys").visible, "a race on the course draws its own marks")


## The sea built for a wind of 20 kt from a bearing, at the session's water level; far: with the far
## fetch beyond the map (sea.json) or without (the map's edge as land, as a lake has it).
func _sea_for(from_deg: float, far: bool) -> LakeWaves:
	var environment: EnvironmentConfig = (load(ENVIRONMENT_PATH) as EnvironmentConfig).duplicate()
	environment.water_level_m = _spot.water_level_m
	if not far:
		environment.sea_path = ""
	var wind: WindConfig = WindConfig.new()
	wind.speed_kt = 20.0
	wind.from_bearing_deg = from_deg
	return environment.lake_waves_for(null, wind)


func test_the_wind_sea_grows_over_the_channel_beyond_the_map() -> void:
	# SIMAR 10's point off the bar's apex (game x, z); the region's tool gives 71 km of water from the
	# NE there and the growth law Hs 1.41 m, Tp 5.6 s at 20 kt (PLAN.md, P3).
	var simar_10: Vector2 = Vector2(-970.0, 5632.0)
	var with_far: Vector3 = _sea_for(45.0, true).sea_at(simar_10.x, simar_10.y)
	var without: Vector3 = _sea_for(45.0, false).sea_at(simar_10.x, simar_10.y)
	assert_gt(with_far.z, 40000.0, "the NE fetch reaches across the channel")
	assert_lt(without.z, 15000.0, "without the far fetch it stops at the map's edge")
	assert_between(with_far.x, 1.1, 1.7, "Hs from the NE at 20 kt off the bar")
	assert_between(with_far.y, 4.8, 6.4, "Tp from the NE")
	gut.p("SIMAR 10, 20 kt from the NE: fetch %.1f km, Hs %.2f m, Tp %.1f s (without the far fetch: %.1f km, %.2f m, %.1f s)" % [
		with_far.z / 1000.0, with_far.x, with_far.y, without.z / 1000.0, without.x, without.y])


func test_the_beach_is_flat_in_the_offshore_trade_wind() -> void:
	# The trade wind from the NNE blows off the land in front of the event site: its fetch there is
	# short and the water flat, the chop growing further out (the region's tool: 0.1 km at the start).
	var sea: LakeWaves = _sea_for(25.0, true)
	var start: Vector3 = _spot.start_position()
	var at_start: Vector3 = sea.sea_at(start.x, start.z)
	var simar_10: Vector3 = sea.sea_at(-970.0, 5632.0)
	assert_lt(at_start.x, 0.35, "small chop in front of the tower")
	assert_gt(simar_10.x, at_start.x + 0.1, "growing further out")
	gut.p("20 kt from the NNE: at the start Hs %.2f m (fetch %.1f km), off the bar Hs %.2f m, Tp %.1f s (fetch %.1f km)" % [
		at_start.x, at_start.z / 1000.0, simar_10.x, simar_10.y, simar_10.z / 1000.0])


func test_the_course_carries_the_chop_the_wind_makes() -> void:
	# The chop on the PWA course in the usual NNE trade peaks at 1.6 to 2.0 s (4 to 6 m crests). The wind
	# sea's trains must carry most of the growth law's Hs there as waves the board floats on, not as the
	# picture's shading (Max: "check the way chop is build it seems to small"; the octaves 64 to 8 m
	# carried 19 to 40 %). The course's marks and the start (the frame's metres east and north).
	var sea: LakeWaves = _sea_for(25.0, true)
	var out: PackedFloat64Array = PackedFloat64Array()
	var places: Dictionary = {"the start": Vector2(574672.0, 3112684.0), "the finish": Vector2(574779.0, 3112591.0),
		"mark 1": Vector2(575267.0, 3113463.0), "mark 4": Vector2(575402.0, 3112741.0), "the start boat": Vector2(575759.0, 3113621.0)}
	for place: String in places:
		var at: Vector3 = _spot.map_config.lv95_to_game(places[place].x, places[place].y, 0.0)
		var law: Vector3 = sea.sea_at(at.x, at.z)
		sea.amplitudes_at(at.x, at.z, out)
		var variance: float = 0.0
		for band: int in sea.wind_band_count:
			variance += out[band] * out[band] / 2.0
		var carried: float = 4.0 * sqrt(variance)
		assert_gt(carried, 0.75 * law.x, "%s: the trains carry the chop (law Hs %.2f m at %.1f s)" % [place, law.x, law.y])
		gut.p("20 kt NNE, %s: the law's chop Hs %.2f m at %.1f s, the trains carry %.2f m (%.0f %%)" % [
			place, law.x, law.y, carried, 100.0 * carried / law.x])


func test_shoaling_follows_linear_theory() -> void:
	# A 7.1 s swell: unchanged in deep water, a little lower at intermediate depth, higher in the
	# shallows (Ks = sqrt(cg_deep / cg); in 1 m the shallow-water limit sqrt(5.54 / 3.13) = 1.33).
	assert_almost_eq(LakeWaves.shoaling_coefficient(7.1, 500.0), 1.0, 1e-6)
	assert_between(LakeWaves.shoaling_coefficient(7.1, 10.0), 0.9, 0.96)
	assert_between(LakeWaves.shoaling_coefficient(7.1, 1.0), 1.25, 1.4)


func test_the_swell_off_the_spot_is_the_wave_models() -> void:
	# The default (swell_at_spot): the longer waves the wave model has in the deep water off the spot on
	# windy summer trade days, Hs 0.7 m at 17 kt (Max: "about 0.7 m" on the PWA course) growing 0.033 m a
	# knot (9.28), at 5.6 s from 60 degrees.
	# Out from the judges' tower in deep water it is that; at the start, bent and shoaled, about the same.
	var sea: LakeWaves = _sea_for(25.0, true)
	assert_eq(sea.swell_count, 2, "two trains: their beat makes the sets")
	assert_eq(sea.physics_count, 6, "the physics floats on the swell and the four wind trains")
	var tower: Vector3 = _spot.map_config.lv95_to_game(TOWER.x, TOWER.y, 0.0)
	var out_to_sea: Vector2 = WaveField.direction_for_bearing(OUT_TO_SEA_DEG)
	var deep: Vector2 = Vector2(tower.x, tower.z) + out_to_sea * 2500.0
	var start: Vector3 = _spot.start_position()
	var simar_10: Vector2 = Vector2(-970.0, 5632.0)
	# 20 kt: 0.70 m at 17 kt and 0.033 m a knot more (9.28): 0.80 m.
	assert_almost_eq(sea.swell_height_at(deep.x, deep.y), 0.80, 0.03, "off the event site, in deep water: the wave model's for 20 kt")
	# At the start, 5 m deep, the bottom has turned it some 30 degrees: its crests spread along the beach
	# (Kr about 0.85) and it is in the shallow-but-not-yet-steepening depths (Ks about 0.93).
	assert_between(sea.swell_height_at(start.x, start.z), 0.4, 0.75, "at the start: bent and shoaled")
	var periods: Array[float] = []
	for k: int in 2:
		periods.append(sqrt(TAU * sea.wavelength_m[sea.wind_band_count + k] / 9.81))
	var set_waves: float = (periods[0] + periods[1]) / 2.0 / absf(periods[1] - periods[0])
	assert_between(set_waves, 8.0, 12.0, "about ten waves a set")
	gut.p("the swell off the spot (0.7 m, 5.6 s, from 60 deg): off the event site %.2f m, at the start %.2f m, off the bar %.2f m (the wind sea there %.2f m); sets of %.0f waves" % [
		sea.swell_height_at(deep.x, deep.y), sea.swell_height_at(start.x, start.z), sea.swell_height_at(simar_10.x, simar_10.y),
		sea.sea_at(simar_10.x, simar_10.y).x, set_waves])


func test_the_swell_grows_with_the_wind() -> void:
	# Max: "the chop and swell seem still a bit low for 25 knots". The wave model 12 km off the bar over the
	# summer trade hours of 2024-2025: the swell 0.57 m at 10-14 kt, 0.68 m at 14-18, 0.80 m at 18-22, 0.90 m
	# at 22-28; 0.033 m a knot through them (9.28). Off the event site in deep water at 12, 17 and 25 kt.
	var tower: Vector3 = _spot.map_config.lv95_to_game(TOWER.x, TOWER.y, 0.0)
	var deep: Vector2 = Vector2(tower.x, tower.z) + WaveField.direction_for_bearing(OUT_TO_SEA_DEG) * 2500.0
	var expected: Dictionary = {12.0: 0.535, 17.0: 0.70, 25.0: 0.964}
	for kt: float in expected:
		var environment: EnvironmentConfig = (load(ENVIRONMENT_PATH) as EnvironmentConfig).duplicate()
		environment.water_level_m = _spot.water_level_m
		var wind: WindConfig = WindConfig.new()
		wind.speed_kt = kt
		wind.from_bearing_deg = 25.0
		var sea: LakeWaves = environment.lake_waves_for(null, wind)
		assert_almost_eq(sea.swell_hs_offshore_m, expected[kt], 0.002, "%.0f kt off the spot" % kt)
		assert_almost_eq(sea.swell_height_at(deep.x, deep.y), expected[kt], 0.03, "and in deep water off the event site")
		gut.p("%.0f kt: the swell off the spot %.2f m, at the start %.2f m" % [kt, sea.swell_hs_offshore_m,
			sea.swell_height_at(_spot.start_position().x, _spot.start_position().z)])


## The sea with an open ocean's swell (swell_at_spot false: the island's exposure shelters and turns it,
## 9.20) of 0.8 m at 6.5 s from `swell_from_deg`, in 20 kt from the NNE.
func _sea_with_ocean_swell(swell_from_deg: float) -> LakeWaves:
	var environment: EnvironmentConfig = (load(ENVIRONMENT_PATH) as EnvironmentConfig).duplicate()
	environment.water_level_m = _spot.water_level_m
	environment.lake_waves = environment.lake_waves.duplicate() as LakeWavesConfig
	environment.lake_waves.swell_at_spot = false
	environment.lake_waves.swell_hs_m = 0.8
	environment.lake_waves.swell_period_s = 6.5
	environment.lake_waves.swell_from_deg = swell_from_deg
	var wind: WindConfig = WindConfig.new()
	wind.speed_kt = 20.0
	wind.from_bearing_deg = 25.0
	return environment.lake_waves_for(null, wind)


func test_the_north_atlantic_swell_does_not_reach_the_spot() -> void:
	# A NW swell from the open ocean: the island is in the way (exposure 0 at Sotavento).
	var sea: LakeWaves = _sea_with_ocean_swell(315.0)
	assert_lt(sea.swell_height_at(-970.0, 5632.0), 0.05, "the NW swell blocked by the island")
	# The open ocean's trade swell from 36 degrees, through the island's shelter alone: what the hours
	# through the shelter give off the bar (0.23 m), too small to see (9.21).
	var trade: LakeWaves = _sea_with_ocean_swell(36.0)
	assert_between(trade.swell_height_at(-970.0, 5632.0), 0.1, 0.35, "the open ocean's trade swell, sheltered")


# ---------------------------------------------------------------- the swell bent by the bottom (9.21)

## The judges' tower on the beach (the frame's metres east and north) and the beach's normal out to sea
## there: the beach runs 013/193 degrees (PLAN.md section 6).
const TOWER: Vector2 = Vector2(574470.0, 3112700.0)
const OUT_TO_SEA_DEG: float = 103.0


## The direction (degrees, FROM, as the wind) a wave vector (x, z) comes from.
func _from_deg(kx: float, kz: float) -> float:
	return fposmod(rad_to_deg(atan2(-kx, kz)), 360.0)


## How far (degrees) a swell from `from_deg` comes in off the beach's normal at the tower.
func _off_the_normal_deg(from_deg: float) -> float:
	return absf(rad_to_deg(angle_difference(deg_to_rad(from_deg), deg_to_rad(OUT_TO_SEA_DEG))))


func test_the_trade_swell_arrives_from_the_ene() -> void:
	# The island hides the middle of an open-ocean trade swell's spread (from 36 degrees in the channel):
	# only its eastern side gets through, so it arrives from the ENE, as the coastal study's model finds
	# the waves at Sotavento (from the ENE and NE; spot_sea.py --check: 70 degrees off the bar). The
	# default swell, given as it is off the spot, arrives from its own 60 degrees.
	var started_ms: int = Time.get_ticks_msec()
	var sea: LakeWaves = _sea_with_ocean_swell(36.0)
	var built_ms: int = Time.get_ticks_msec() - started_ms
	assert_between(sea.swell_arrival_from_deg, 55.0, 85.0, "from the ENE")
	assert_eq(_sea_for(25.0, true).swell_arrival_from_deg, 60.0, "the default swell, off the spot: from its own direction")
	gut.p("the trade swell from 36 deg in the channel arrives from %.0f deg; the sea built in %d ms (the swell's phase in %d and %d sweeping rounds)" % [
		sea.swell_arrival_from_deg, built_ms, sea.swell_field.rounds[0], sea.swell_field.rounds[1]])


func test_near_the_event_beach_the_swell_runs_in_towards_it() -> void:
	# A rider on the PWA course: "out into the swell and in to the beach over the back of a swell". From
	# the judges' tower straight out to sea: in deep water the swell comes from 60 degrees, about 40
	# degrees off the beach's normal; in the shallows the bottom has turned it to come in nearly straight, and its
	# crests are closer together (the wavelength of its period in that depth).
	var sea: LakeWaves = _sea_for(25.0, true)
	var tower: Vector3 = _spot.map_config.lv95_to_game(TOWER.x, TOWER.y, 0.0)
	var out_to_sea: Vector2 = WaveField.direction_for_bearing(OUT_TO_SEA_DEG)
	var wave: PackedFloat64Array = PackedFloat64Array()
	var deep_length: float = sea.wavelength_m[sea.wind_band_count]
	var checked_shallow: int = 0
	for distance: float in [100.0, 150.0, 200.0, 300.0, 450.0, 700.0, 1000.0, 1500.0, 2500.0, 4000.0]:
		var x: float = tower.x + out_to_sea.x * distance
		var z: float = tower.z + out_to_sea.y * distance
		var depth: float = sea.map.value_at(sea.map.depth_m, x, z)
		sea.swell_field.local_wave(0, x, z, wave)
		var length: float = TAU / Vector2(wave[1], wave[2]).length()
		var from: float = _from_deg(wave[1], wave[2])
		var off: float = _off_the_normal_deg(from)
		var surf: float = sea.map.value_at(sea.swell_surf, x, z)
		gut.p("%5.0f m out, %5.1f m deep: from %3.0f deg (%2.0f off the normal), crests %3.0f m apart, swell Hs %.2f m, breaking %.2f" % [
			distance, depth, from, off, length, sea.swell_height_at(x, z), surf])
		if depth > 1.0 and depth < 6.0:
			assert_lt(off, 20.0, "%.0f m out (%.1f m deep): turned to come in nearly straight" % [distance, depth])
			assert_lt(length, 0.85 * deep_length, "and its crests closer together than in deep water")
			var in_this_depth: float = TAU / SwellRefraction.wave_number(sea.swell_omega[0], depth)
			assert_almost_eq(length, in_this_depth, 0.05 * in_this_depth, "as far apart as its period's waves are in this depth")
			checked_shallow += 1
		if depth > 60.0:
			assert_gt(off, 20.0, "%.0f m out (%.0f m deep): from the ENE, at an angle to the beach" % [distance, depth])
	assert_gt(checked_shallow, 0, "the line crosses the shallows")


func test_the_lagoon_is_sheltered_from_the_swell() -> void:
	# At high water the lagoon is one sheet of water behind the bar: the swell breaks on the bar's outer
	# face and what comes through the openings spreads out, so the lagoon stays flat (the freestyle's
	# water at the PWA).
	var sea: LakeWaves = _sea_for(25.0, true)
	var flats: Vector3 = _spot.map_config.lv95_to_game(LAGOON_FLATS.x, LAGOON_FLATS.y, 0.0)
	var outside: Vector3 = _spot.start_position()
	var in_lagoon: float = sea.swell_height_at(flats.x, flats.z)
	assert_lt(in_lagoon, 0.06, "next to nothing in the lagoon")
	assert_gt(sea.swell_height_at(outside.x, outside.z), in_lagoon + 0.03, "more outside the bar, at the start")
	gut.p("swell Hs in the lagoon %.3f m, at the start %.3f m" % [in_lagoon, sea.swell_height_at(outside.x, outside.z)])


func test_the_bent_swell_in_the_physics_is_the_one_in_the_picture() -> void:
	# The shader evaluates the swell at a vertex's rest point from the grid; the physics at the asked
	# point takes the local plane wave there. Near the beach, where the swell turns most: the point the
	# vertex lands on is the asked point, and the heights agree within a millimetre. And sample_at answers
	# as the three queries do.
	var field: LakeWaveField = LakeWaveField.new(_sea_for(25.0, true))
	var tower: Vector3 = _spot.map_config.lv95_to_game(TOWER.x, TOWER.y, 0.0)
	var out_to_sea: Vector2 = WaveField.direction_for_bearing(OUT_TO_SEA_DEG)
	var along: Vector2 = WaveField.direction_for_bearing(13.0)
	var samples: PackedFloat64Array = WaterSurface.new_samples(1)
	var worst: float = 0.0
	var tallest: float = 0.0
	for i: int in 300:
		var x: float = tower.x + out_to_sea.x * (120.0 + i * 1.7) + along.x * (i * 2.3 - 300.0)
		var z: float = tower.z + out_to_sea.y * (120.0 + i * 1.7) + along.y * (i * 2.3 - 300.0)
		var t: float = 40.0 + i * 0.7
		var height: float = field.height_at(x, z, t)
		var rest: Vector2 = field.rest_point_at(x, z, t)
		field.waves_at(rest.x, rest.y, t)  # as the shader at the vertex: the chop on the swell there too
		var at_rest: Vector3 = field.displacement_at(rest.x, rest.y, t)
		var landed: Vector2 = rest + Vector2(at_rest.x, at_rest.z)
		assert_almost_eq(landed.x, x, 0.002, "the vertex lands on the asked point")
		assert_almost_eq(landed.y, z, 0.002)
		worst = maxf(worst, absf(at_rest.y - height))
		tallest = maxf(tallest, absf(height - field.base_height_m))
		if i % 30 == 0:
			WaterSurface.forget_samples(samples)
			field.sample_at(x, z, t, samples, 0)
			assert_eq(WaterSurface.sample_height(samples, 0), field.height_at(x, z, t), "sample_at's height as height_at's")
			assert_eq(WaterSurface.sample_normal(samples, 0), field.normal_at(x, z, t), "and its normal as normal_at's")
	assert_gt(tallest, 0.05, "there are waves here")
	assert_lt(worst, 0.001, "worst height difference %.5f m" % worst)


func test_the_chop_rides_on_the_swell() -> void:
	# A short wave on a long one is higher on the long wave's crest and lower in its trough (Longuet-Higgins
	# and Stewart 1960): each wind train's amplitude times 1 + sum A K sin(theta) over the swell's trains.
	# At the start, over two minutes (a dozen sets): the factor is exactly that, it is above 1 on the
	# swell's crests and below in its troughs, and a set's crests carry visibly more chop than its troughs.
	var field: LakeWaveField = LakeWaveField.new(_sea_for(25.0, true))
	var start: Vector3 = _spot.start_position()
	var least: float = INF
	var most: float = 0.0
	var on_crests: float = 0.0
	var in_troughs: float = 0.0
	for step: int in 2400:
		var t: float = step * 0.05
		field.amplitudes_for(start.x, start.z)
		var own: float = field.amplitude[0]
		var expected: float = 1.0
		var swell_height: float = 0.0
		for s: int in field.lake.swell_count:
			var i: int = field.swell_train(s)
			var theta: float = field.k[i] * (field.dir_x[i] * start.x + field.dir_z[i] * start.z) + field.phase[i] - field.omega[i] * t
			expected += field.amplitude[i] * field.k[i] * sin(theta)
			swell_height += field.amplitude[i] * sin(theta)
		field.waves_at(start.x, start.z, t)
		var factor: float = field.amplitude[0] / own
		assert_almost_eq(factor, expected, 1e-9, "1 + sum A K sin(theta)")
		least = minf(least, factor)
		most = maxf(most, factor)
		if swell_height > 0.15:
			on_crests += 1.0 if factor > 1.0 else 0.0
		elif swell_height < -0.15:
			in_troughs += 1.0 if factor < 1.0 else 0.0
	assert_gt(on_crests, 0.0, "the swell's crests come by")
	assert_gt(in_troughs, 0.0, "and its troughs")
	assert_gt(most / least, 1.05, "a set's crests carry visibly more chop than its troughs")
	gut.p("the chop at the start on the swell: from %.3f to %.3f times its own (crest to trough %.2f)" % [least, most, most / least])


func test_the_swell_rears_up_towards_the_beach() -> void:
	# Max: "the swell grows when getting closer to the beach". In nearly no wind (so the chop does not hide
	# it), over three minutes of sets, the highest the water rises at 5, 3.5 and 2 m of depth out from the
	# judges' tower: the swell's crests rise towards the beach (shoaling in the last metres, its nearshore
	# shape's peaked crests, Kweon and Goda's nonlinear shoaling in the last metres, the breaker index 0.9 rather than the
	# random sea's 0.6), its crests closer together. And
	# its orbits there are flat ellipses: it moves sideways a / tanh(kh).
	var environment: EnvironmentConfig = (load(ENVIRONMENT_PATH) as EnvironmentConfig).duplicate()
	environment.water_level_m = _spot.water_level_m
	environment.lake_waves = environment.lake_waves.duplicate() as LakeWavesConfig
	environment.lake_waves.swell_hs_per_kt = 0.0  # the swell at its 0.7 m: these look at its shape, not the wind's growth
	var calm: WindConfig = WindConfig.new()
	calm.speed_kt = 2.0
	calm.from_bearing_deg = 25.0
	var field: LakeWaveField = LakeWaveField.new(environment.lake_waves_for(null, calm))
	var tower: Vector3 = _spot.map_config.lv95_to_game(TOWER.x, TOWER.y, 0.0)
	var out_to_sea: Vector2 = WaveField.direction_for_bearing(OUT_TO_SEA_DEG)
	var crests: Array[float] = []
	var shapes: Array[Vector2] = []
	var lines: Array[String] = []
	for distance: float in [200.0, 100.0, 45.0]:
		var x: float = tower.x + out_to_sea.x * distance
		var z: float = tower.z + out_to_sea.y * distance
		var depth: float = field.lake.map.value_at(field.lake.map.depth_m, x, z)
		var highest: float = 0.0
		for step: int in 1800:
			highest = maxf(highest, field.height_at(x, z, step * 0.1) - field.base_height_m)
		crests.append(highest)
		field.amplitudes_for(x, z)
		var i: int = field.swell_train(0)
		var tanh_kh: float = field.omega[i] * field.omega[i] / (9.81 * field.k[i])
		assert_almost_eq(field.steepness[i] / field.k[i], field.amplitude[i] / tanh_kh, 1e-9, "%.0f m out: it moves sideways a / tanh(kh)" % distance)
		var hs: float = field.lake.swell_height_at(x, z)
		var nonlinear: Vector2 = NearshoreWaveShape.ruessink(NearshoreWaveShape.ursell(hs, field.k[i], tanh_kh))
		shapes.append(nonlinear)
		lines.append("%.0f m out, %.1f m deep: the highest crest %.2f m above the still water, crests %.0f m apart, sideways %.1f times, skewness %.2f, asymmetry %.2f (the front face steep below 0)" % [
			distance, depth, highest, TAU / field.k[i], 1.0 / tanh_kh, nonlinear.x * cos(nonlinear.y), nonlinear.x * sin(nonlinear.y)])
	for line: String in lines:
		gut.p(line)
	assert_gt(crests[2], crests[0], "the crests rise towards the beach")
	# Its nearshore shape (9.27): 2 m deep its crests peak (skewness, B cos(psi)); it leans forward only in
	# the last metre or so (test_the_swell_gains_height_in_the_last_metres()).
	assert_gt(shapes[2].x * cos(shapes[2].y), shapes[0].x * cos(shapes[0].y) + 0.2, "its crests peaked near the beach")


func test_the_swell_gains_height_in_the_last_metres() -> void:
	# Kweon and Goda's nonlinear shoaling (9.25): at the grid's nodes 0.8 to 1.6 m deep near the event beach
	# where the swell has not broken there, the swell is taller than linear theory alone (the grid's 32 m cells hold this strip in about one cell, so the nodes are measured).
	var environment: EnvironmentConfig = (load(ENVIRONMENT_PATH) as EnvironmentConfig).duplicate()
	environment.water_level_m = _spot.water_level_m
	environment.lake_waves = environment.lake_waves.duplicate() as LakeWavesConfig
	environment.lake_waves.swell_hs_per_kt = 0.0  # the swell at its 0.7 m: these look at its shape, not the wind's growth
	var calm: WindConfig = WindConfig.new()
	calm.speed_kt = 2.0
	calm.from_bearing_deg = 25.0
	var sea: LakeWaves = environment.lake_waves_for(null, calm)
	var field: SwellRefraction = sea.swell_field
	var deep_length: float = TAU * 9.81 / (field.omega[0] * field.omega[0])
	var tower: Vector3 = _spot.map_config.lv95_to_game(TOWER.x, TOWER.y, 0.0)
	var gains: Array[float] = []
	var leans: Array[float] = []
	for i: int in field.columns * field.rows:
		var depth: float = sea.map.depth_m[i]
		var at: Vector2 = Vector2(field.x0_m + (i % field.columns) * field.cell_m, field.z0_m + int(i / float(field.columns)) * field.cell_m)
		if depth < 0.8 or depth > 1.6 or at.distance_to(Vector2(tower.x, tower.z)) > 700.0 or field.breaking[0][i] >= 1.0:
			continue
		var refracted: float = 0.7 / 4.0 * sqrt(field.squeeze[0][i])
		if refracted <= 0.0 or field.amplitude[0][i] <= 0.0:
			continue
		var k: float = SwellRefraction.wave_number(field.omega[0], depth)
		var linear: float = SwellRefraction.shoaling(field.omega[0], k, depth)
		gains.append(field.amplitude[0][i] / (refracted * linear))
		# Its shape there (9.27): Ruessink's asymmetry, B sin(psi), from the swell's Hs and the Ursell number.
		var hs: float = 4.0 * sqrt(0.5 * (field.amplitude[0][i] * field.amplitude[0][i] + field.amplitude[1][i] * field.amplitude[1][i]))
		var nonlinear: Vector2 = NearshoreWaveShape.ruessink(NearshoreWaveShape.ursell(hs, k, tanh(k * depth)))
		leans.append(nonlinear.x * sin(nonlinear.y))
	assert_gt(gains.size(), 3, "nodes in the strip")
	gains.sort()
	# Some lie behind a shallower spot where the swell already broke (less energy carried on): the middle one.
	assert_gt(gains[gains.size() / 2], 1.05, "taller than linear theory alone")
	assert_gt(gains.back(), 1.15, "up to well above it")
	leans.sort()
	assert_lt(leans[leans.size() / 2], -0.15, "and leaning forward there: its front face steep (9.27)")
	gut.p("its asymmetry there %.2f to %.2f (the middle %.2f; 0 a symmetric wave, -0.82 a bore)" % [leans[0], leans.back(), leans[leans.size() / 2]])
	gut.p("%d nodes 0.8 to 1.6 m deep, not yet broken: the swell %.0f to %.0f %% taller than linear shoaling alone (the middle %.0f %%)" % [
		gains.size(), 100.0 * (gains[0] - 1.0), 100.0 * (gains.back() - 1.0), 100.0 * (gains[gains.size() / 2] - 1.0)])


## The chop's correlation along the crests of its strongest train at the start, `distances_m` away
## (the wind trains' heights' correlation: sum a² cos(k d . s) / sum a², linear theory's for a sum of
## trains), and the strongest train's length (m).
func _chop_correlation_along_crests(field: LakeWaveField, distances_m: Array[float]) -> Array[float]:
	var start: Vector3 = _spot.start_position()
	field.amplitudes_for(start.x, start.z)
	var wind: int = field.swell_train(0) if field.lake.swell_count > 0 else field.count  # the chop's trains come first
	var strongest: int = 0
	for i: int in wind:
		if field.amplitude[i] > field.amplitude[strongest]:
			strongest = i
	var along_crest: Vector2 = Vector2(-field.dir_z[strongest], field.dir_x[strongest])
	var correlation: Array[float] = []
	for distance: float in distances_m:
		var sum: float = 0.0
		var energy: float = 0.0
		for i: int in wind:
			var a2: float = field.amplitude[i] * field.amplitude[i]
			sum += a2 * cos(field.k[i] * distance * (field.dir_x[i] * along_crest.x + field.dir_z[i] * along_crest.y))
			energy += a2
		correlation.append(sum / energy)
	correlation.append(field.wavelength[strongest])
	return correlation


func test_the_chop_has_short_crests() -> void:
	# Real chop has short, broken crests (Max: "long straight crests"): each wind train is three parts
	# sharing its energy, turned by the measured spreading of wind waves (Donelan-Banner). Along the
	# crests of the strongest train, a long-crested sea stays the same (correlation 1); the chop's
	# correlation falls below a half within two of its wavelengths. The energy of every train is kept.
	var sea: LakeWaves = _sea_for(25.0, true)
	assert_eq(sea.crest_parts, 3)
	var field: LakeWaveField = LakeWaveField.new(sea)
	assert_eq(field.count, 4 * 3 + 2, "four trains of three parts, and the swell's two")
	var start: Vector3 = _spot.start_position()
	field.amplitudes_for(start.x, start.z)
	var bands: PackedFloat64Array = PackedFloat64Array()
	sea.amplitudes_at(start.x, start.z, bands)
	for band: int in 4:
		var energy: float = 0.0
		for part: int in 3:
			energy += field.amplitude[band * 3 + part] * field.amplitude[band * 3 + part]
		assert_almost_eq(energy, bands[band] * bands[band], 1e-9, "train %d's energy shared by its parts" % band)
	var turns: Array[String] = []
	for band: int in 4:
		var side: float = rad_to_deg(absf(sea.part_turn_rad[band * 3 + 1]))
		assert_between(side, 10.0, 70.0, "train %d's side parts turned by the spreading" % band)
		turns.append("%.0f m: %.0f deg" % [sea.wavelength_m[band], side])
	var distances: Array[float] = [0.0, 0.5, 1.0, 1.5, 2.0, 3.0]
	var strongest_m: float = _chop_correlation_along_crests(field, [0.0]).back()
	var lags: Array[float] = []
	for multiple: float in distances:
		lags.append(multiple * strongest_m)
	var with_parts: Array[float] = _chop_correlation_along_crests(field, lags)
	var environment: EnvironmentConfig = (load(ENVIRONMENT_PATH) as EnvironmentConfig).duplicate()
	environment.water_level_m = _spot.water_level_m
	environment.lake_waves = environment.lake_waves.duplicate() as LakeWavesConfig
	environment.lake_waves.crest_parts = 1
	var wind: WindConfig = WindConfig.new()
	wind.speed_kt = 20.0
	wind.from_bearing_deg = 25.0
	var long_crested: Array[float] = _chop_correlation_along_crests(LakeWaveField.new(environment.lake_waves_for(null, wind)), lags)
	assert_lt(with_parts[4], 0.5, "the chop's crests broken within two wavelengths")
	assert_gt(long_crested[4], 0.95, "one part a train: long straight crests")
	gut.p("the side parts' spread: %s" % ", ".join(turns))
	gut.p("the chop's correlation along its crests at 0, 0.5, 1, 1.5, 2 and 3 of its %.0f m wavelength: %s (one part a train: %s)" % [
		strongest_m, ", ".join(with_parts.slice(0, 6).map(func(v: float) -> String: return "%.2f" % v)),
		", ".join(long_crested.slice(0, 6).map(func(v: float) -> String: return "%.2f" % v))])


func test_the_bent_swell_has_no_steps() -> void:
	# The surface across the shallows, every 0.25 m at one moment: no jump between two neighbours bigger
	# than the steepest slope there allows (the phase and the heights run on across the grid's cells).
	var field: LakeWaveField = LakeWaveField.new(_sea_for(25.0, true))
	var tower: Vector3 = _spot.map_config.lv95_to_game(TOWER.x, TOWER.y, 0.0)
	var out_to_sea: Vector2 = WaveField.direction_for_bearing(OUT_TO_SEA_DEG)
	var before: float = field.height_at(tower.x + out_to_sea.x * 100.0, tower.z + out_to_sea.y * 100.0, 30.0)
	var worst_step: float = 0.0
	for i: int in range(1, 3200):
		var distance: float = 100.0 + i * 0.25
		var height: float = field.height_at(tower.x + out_to_sea.x * distance, tower.z + out_to_sea.y * distance, 30.0)
		worst_step = maxf(worst_step, absf(height - before))
		before = height
	# The steepest a wave is allowed to be is k a = pi / 7, a slope of 0.45 for each train: six trains
	# at most 2.7, 0.67 m over a 0.25 m step; a real step (a crest torn apart) would show as a jump of a
	# good part of the waves' height between two points.
	assert_lt(worst_step, 0.08, "the largest change over 0.25 m: %.3f m" % worst_step)
