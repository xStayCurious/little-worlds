class_name SurfaceCap
extends Capability

## Point pairs [a0, b0, a1, b1, ...], horizontal, relative to the pivot.
@export var segments: PackedVector2Array


func validate() -> PackedStringArray:
	var errors: PackedStringArray = ContentUtil.segment_errors(segments, "SurfaceCap.segments")
	if segments.is_empty():
		errors.append("SurfaceCap.segments is empty")
	return errors
