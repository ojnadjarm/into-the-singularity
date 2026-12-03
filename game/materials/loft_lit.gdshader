shader_type spatial;
// The painted loft (loft_lit.gdshaderinc) where its cut holds the slice: no discard, so the depth pass draws it as
// plain stone (T2292); Loft4.fit takes loft_lit_seam.gdshader past its ends.
#include "res://materials/loft_lit.gdshaderinc"
