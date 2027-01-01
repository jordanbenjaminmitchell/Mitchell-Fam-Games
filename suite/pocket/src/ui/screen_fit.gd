class_name ScreenFit
extends RefCounted
## Where everything goes for a given window shape. Values are in canvas units, where the height is always 900.
## Numbers on top, the table in the middle, the rule and the Catalysts on the left, the shot on the right, the Elements below.
## A wider phone gives the two side columns more room.

const FRAME := Vector2(1600, 900)
## The table including its wooden rails, as placed in a 1600 wide window.
const TABLE_BOX := Rect2(247, 104, 1104, 634)
const MAX_SIDE := 330.0
const GAP := 10.0
const EDGE := 12.0

static func classic(pad := 0.0) -> Dictionary: return solve(Vector2(FRAME.x, FRAME.y), 0.0, pad)

## `hole` is how far a camera cutout intrudes from a short screen edge. The phone can be turned either way up, so both sides
## leave room for it. `pad` is empty canvas kept below the game for a phone's gesture bar.
static func solve(window: Vector2, hole: float, pad := 0.0) -> Dictionary:
	var width := FRAME.x
	if window.x > 0.0 and window.y > 0.0: width = maxf(FRAME.x, roundf((FRAME.y + pad) * window.x / window.y))
	var side_all := roundf((width - FRAME.x) * 0.5) + TABLE_BOX.position.x
	var margin := clampf(hole, EDGE, side_all - GAP - 210.0)
	var w := minf(side_all - GAP - margin, MAX_SIDE)
	var left := roundf((width - FRAME.x) * 0.5) + TABLE_BOX.position.x
	var right := left + TABLE_BOX.size.x
	return {
		"wide": width > FRAME.x,
		"view": Vector2(width, FRAME.y + pad),
		"pad": pad,
		"frame_x": (width - FRAME.x) * 0.5,
		"table_offset": Vector2(roundf((width - FRAME.x) * 0.5), 0),
		"hud": Rect2(left - GAP - w, 8, right - left + 2 * (GAP + w), 90),
		"left": Rect2(left - GAP - w, 106, w, 786),
		"right": Rect2(right + GAP, 106, w, 786),
		"perks_pos": Vector2(left, 742),
		"perks_size": Vector2(TABLE_BOX.size.x, 152),
		"table_zone": Rect2(left, TABLE_BOX.position.y, TABLE_BOX.size.x, TABLE_BOX.size.y),
	}
