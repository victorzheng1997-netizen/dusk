// actor.gdshader without the wind, for people standing about on a map
// (Walker). Lamps can then keep their shadows from one frame to the next.
// amp_px, bob_px and pulse_speed do nothing here.
shader_type spatial;
#define ACTOR_LIGHT
#define STILL
#include "res://world/shaders/sway.gdshaderinc"
