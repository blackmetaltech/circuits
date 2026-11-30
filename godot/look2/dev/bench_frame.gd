class_name BenchFrame
## Frame measures of the bench at the camera's current pose (canvas px, 1920 wide): the board, the parts on it, the scope, the
## meter's display and the bin's tags. Used by tests/look2_bench_frame_flow.gd and look2/dev/frame_measure.gd.

static func rect_of(cam: Camera3D, pts: Array, asp: float) -> Rect2:
	var lo := Vector2(INF, INF); var hi := Vector2(-INF, -INF)
	for q: Vector3 in pts:
		var p := FrameCheck.point(cam, q, asp); lo = lo.min(p); hi = hi.max(p)
	return Rect2(lo, hi - lo)

static func union(rs: Array) -> Rect2:
	var out := Rect2(); var first := true
	for r: Rect2 in rs:
		if first: out = r; first = false
		else: out = out.merge(r)
	return out

## The board's pad field (pad centres), what the board covers on screen.
static func board_rect(wb: Workbench, asp: float) -> Rect2:
	var b := wb.board
	var pts: Array = []
	for c in [Vector2i(0, 0), Vector2i(b.w - 1, 0), Vector2i(0, b.h - 1), Vector2i(b.w - 1, b.h - 1)]: pts.append(b.pad_world(c.x, c.y))
	return rect_of(wb.cam, pts, asp)

## The parts on the board: the union of each part's pin pads (a part's body is about its pad span).
static func parts_rect(wb: Workbench, asp: float) -> Rect2:
	var pts: Array = []
	for p in wb.backend.parts:
		for q in p.pins: pts.append(wb.board.pad_world(int(q[0]), int(q[1])))
	if pts.is_empty(): return Rect2()
	return rect_of(wb.cam, pts, asp)

## The scope's cabinet (not its probe lead).
static func scope_rect(wb: Workbench, asp: float) -> Rect2: return rect_of(wb.cam, wb.scope.body_corners(), asp)

static func dmm_lcd_rect(wb: Workbench, asp: float) -> Rect2: return rect_of(wb.cam, wb.dmm.lcd_corners(), asp)

## Does the meter's display face the camera? cos of the angle between the glass normal and the way to the eye.
static func dmm_facing(wb: Workbench) -> float:
	return wb.dmm.jack_dir().dot((wb.cam.global_position - wb.dmm.lcd_centre()).normalized())

static func tag_rects(wb: Workbench, asp: float) -> Array:
	var out: Array = []
	if wb.sort_box == null: return out
	for c in wb.sort_box.tag_corners(): out.append(rect_of(wb.cam, c, asp))
	return out

## Em height (canvas px, 1920 wide) of each bin tag's text at the camera's pose.
static func tag_px(wb: Workbench, asp: float) -> Array:
	var out: Array = []
	if wb.sort_box == null: return out
	var focal := (1920.0 / asp * 0.5) / tan(deg_to_rad(wb.cam.fov * 0.5))
	for l: Label3D in wb.sort_box._labels:
		if is_instance_valid(l) and l.is_inside_tree(): out.append(float(l.font_size) * l.pixel_size * focal / l.global_position.distance_to(wb.cam.global_position))
	return out

static func report(wb: Workbench, asp: float, id: String) -> String:
	var h := 1920.0 / asp
	var br := board_rect(wb, asp); var pr := parts_rect(wb, asp); var sr := scope_rect(wb, asp); var lr := dmm_lcd_rect(wb, asp)
	var tags := tag_rects(wb, asp)
	var tmin := 1e9; var tmax := -1e9; var txmin := 1e9
	for r: Rect2 in tags: tmax = maxf(tmax, r.end.y); txmin = minf(txmin, r.position.x)
	return "%s %.2f  board x%d-%d y%d-%d (%d%% of frame)  parts x%d-%d y%d-%d (%d%% of board)  scope top y%d  lcd x%d-%d y%d-%d face %.2f  tags max y %d min x %d" % [id, asp, br.position.x, br.end.x, br.position.y, br.end.y, int(br.get_area() * 100.0 / (1920.0 * h)), pr.position.x, pr.end.x, pr.position.y, pr.end.y, int(pr.get_area() * 100.0 / maxf(br.get_area(), 1.0)), sr.position.y, lr.position.x, lr.end.x, lr.position.y, lr.end.y, dmm_facing(wb), tmax, txmin]
