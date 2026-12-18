// The mast bends, and the sail's luff sleeve with it: shared by mast.gdshader and
// sail_cloth.gdshaderinc. Both meshes have the mast along +y; x points back along the boom, z
// across the sail. The mast bends two ways:
// - back, above the boom: a sail is cut with a curved luff and the downhaul bends the mast into
//   it. The rigged shape, fixed: it grows with the square of the height above the boom (the flat
//   sail in sail.glb is drawn forward by exactly this, build_rig_models.py mast_bend(), so it
//   stays);
// - to leeward (across): the rigged mast's set plus the sail's load (RigFlex, the wind tunnel's
//   law at the masthead), with the shape of a beam on two supports (graphics overhaul R2.0): the
//   mast stands on a joint at its foot (free to turn) and is held sideways at the boom (the boom,
//   the sailor's arms and the harness), and the sail loads the part above the boom. So above the
//   boom it leans (it turns at the boom) as well as curves, and between the foot and the boom it
//   bows a little the other way (RigFlex.mast_bend_share(), the same formula).
// RigVisuals (rig_visuals.gd) sets the instance uniforms on the mast and the sail, and the
// heights: the foot and the boom stay where the simulation has them, and so do the boom's clamp
// and the clew. The flat sail in sail.glb is drawn forward by the back bend (build_rig_models.py),
// so the rigged sail has the real outline.

// How far the masthead is bent back and across (toward the sail's +z: RigVisuals gives it the
// leeward side), m.
instance uniform float mast_bend_aft_m : instance_index(5) = 0.0;
instance uniform float mast_bend_across_m : instance_index(6) = 0.0;
uniform float mast_length_m = 4.6;
// The boom's height: the mast bends back above it, and it is the second support, m.
uniform float mast_bend_start_m = 0.3;
// The mast foot's height in the mesh's axes (0 for the mast; the sail's model may sit lifted or
// stretched on the mast, RigVisuals.fit_sail()), m.
uniform float mast_foot_height_m = 0.0;


// The mast's sideways bend at height y as a share of the masthead's: a beam pinned at the foot and
// held at the boom, an even load on the part above the boom (RigFlex.mast_bend_share()). With
// r = (foot to boom) / (boom to masthead): above the boom, at a share s of the way to the masthead,
// (4 r s + s^2 (6 - 4 s + s^2)) / (4 r + 3); below it, at a share t of the way up from the foot,
// -2 r^2 t (1 - t^2) / (4 r + 3).
float mast_bend_share(float y) {
	float span = max(mast_bend_start_m - mast_foot_height_m, 0.01);
	float overhang = max(mast_length_m - mast_bend_start_m, 0.01);
	float r = span / overhang;
	if (y <= mast_bend_start_m) {
		float t = clamp((y - mast_foot_height_m) / span, 0.0, 1.0);
		return -2.0 * r * r * t * (1.0 - t * t) / (4.0 * r + 3.0);
	}
	float s = clamp((y - mast_bend_start_m) / overhang, 0.0, 1.0);
	return (4.0 * r * s + s * s * (6.0 - 4.0 * s + s * s)) / (4.0 * r + 3.0);
}


// How far the mast at height y has moved from straight.
vec3 mast_bend(float y) {
	float s = clamp((y - mast_bend_start_m) / (mast_length_m - mast_bend_start_m), 0.0, 1.0);
	return vec3(mast_bend_aft_m * s * s, 0.0, mast_bend_across_m * mast_bend_share(y));
}
