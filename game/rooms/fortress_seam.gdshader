shader_type spatial;
// The fortress's loft past its ends: its seam's strokes discarded.
render_mode fog_disabled;
#define VOID
#define SEAM
#include "res://materials/loft_render.gdshaderinc"
