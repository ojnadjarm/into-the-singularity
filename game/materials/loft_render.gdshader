shader_type spatial;
// The rendered loft (loft_render.gdshaderinc) where its cut holds the slice: no discard, so the depth pass draws it as
// plain stone (T2292); Loft4.fit takes loft_render_seam.gdshader past its ends.
#include "res://materials/loft_render.gdshaderinc"
