shader_type spatial;
// The rendered loft out in the void, where its cut holds the slice: no room's fog on it.
render_mode fog_disabled;
#define VOID
#include "res://materials/loft_render.gdshaderinc"
