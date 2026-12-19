extends RefCounted

# Each tag occupies one row. Times are cumulative, exclusive ends in milliseconds.
static func frame_rect(cell: Array, time_ms: int) -> Rect2i:
	var ends: Array = cell[5]
	var local_ms := time_ms % int(ends.back())
	var column := ends.bsearch(local_ms, false)
	return Rect2i(column * 64, int(cell[0]) * 64, 64, 64)
