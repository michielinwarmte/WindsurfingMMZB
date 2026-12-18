// The mast bends, and the sail's luff sleeve with it: shared by mast.gdshader and
// sail_cloth.gdshaderinc. Both meshes have the mast foot at their origin and the mast along +y;
// x points back along the boom, z across the sail. Above the boom the mast bends two ways:
// - back: a sail is cut with a curved luff and the downhaul bends the mast into it. The rigged
//   shape, fixed: it grows with the square of the height above the boom (the flat sail in
//   sail.glb is drawn forward by exactly this, build_rig_models.py mast_bend(), so it stays);
// - to leeward (across): the rigged mast's set plus the sail's load (RigFlex, the wind tunnel's
//   law), with a cantilever's shape: held at the boom by the boom and the sailor's hands, under
//   an even load along it, y = s^2 (6 - 4 s + s^2) / 3 (RigFlex.cantilever_shape(), the same).
// RigVisuals (rig_visuals.gd) sets the instance uniforms on the mast and the sail, and the
// start at the boom: the boom's clamp and the clew stay where the simulation has them. The
// flat sail in sail.glb is drawn forward by this bend (build_rig_models.py), so the rigged
// sail has the real outline.

// How far the masthead is bent back and across (toward the sail's +z: RigVisuals gives it the
// leeward side), m.
instance uniform float mast_bend_aft_m : instance_index(5) = 0.0;
instance uniform float mast_bend_across_m : instance_index(6) = 0.0;
uniform float mast_length_m = 4.6;
// The mast bends above this height; below it is straight, m.
uniform float mast_bend_start_m = 0.3;


// A cantilever's bend under an even load, as a share of its tip's, at a share s of its length.
float cantilever_shape(float s) {
	return s * s * (6.0 - 4.0 * s + s * s) / 3.0;
}


// How far the mast at height y has moved from straight.
vec3 mast_bend(float y) {
	float s = clamp((y - mast_bend_start_m) / (mast_length_m - mast_bend_start_m), 0.0, 1.0);
	return vec3(mast_bend_aft_m * s * s, 0.0, mast_bend_across_m * cantilever_shape(s));
}
