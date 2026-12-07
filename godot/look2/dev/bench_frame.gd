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

static func scope_screen_rect(wb: Workbench, asp: float) -> Rect2: return rect_of(wb.cam, wb.scope.screen_corners(), asp)

static func dmm_lcd_rect(wb: Workbench, asp: float) -> Rect2: return rect_of(wb.cam, wb.dmm.lcd_corners(), asp)

## Does the meter's display face the camera? cos of the angle between the glass normal and the way to the eye.
static func dmm_facing(wb: Workbench) -> float:
	return wb.dmm.jack_dir().dot((wb.cam.global_position - wb.dmm.lcd_centre()).normalized())

## The meter's body as seen from the camera: the tilted box of its holster (as look2_frame_flow outlines it).
static func dmm_hull(wb: Workbench, asp: float) -> PackedVector2Array:
	return FrameCheck.box_hull(wb.cam, wb.dmm.get("_tilt"), Vector3(0.096, 0.21, 0.04), Vector3(0, 0, -0.005), asp)

## Screen rects (canvas px) of every terminal, jack and lead end the meter must not cover: the supply's three posts and its OUTPUT and TEST keys,
## the scope's two BNCs and the parked probe's tail and tip. Name -> Rect2.
static func terminal_rects(wb: Workbench, asp: float) -> Dictionary:
	var out := {}
	for i in 3:
		var q: Vector3 = wb.psu.post_world(i)
		out["psu post %d" % i] = rect_of(wb.cam, [q + Vector3(-0.007, -0.007, -0.007), q + Vector3(0.007, 0.007, 0.007)], asp)
	for id in ["psu_output", "psu_test"]:
		var b := wb.psu.find_child("hit_" + id, true, false) as StaticBody3D
		if b == null: continue
		var sz: Vector3 = ((b.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
		var pts: Array = []
		for k in 8: pts.append(b.global_transform * Vector3(sz.x * (0.5 if k & 1 else -0.5), sz.y * (0.5 if k & 2 else -0.5), sz.z * (0.5 if k & 4 else -0.5)))
		out[id] = rect_of(wb.cam, pts, asp)
	for ch in [1, 2]:
		var q: Vector3 = wb.scope.bnc_world(ch)
		out["scope BNC %d" % ch] = rect_of(wb.cam, [q + Vector3(-0.008, -0.008, -0.008), q + Vector3(0.008, 0.008, 0.008)], asp)
	if wb.scope.parked_visible():
		for q: Vector3 in [wb.scope.parked_ends()[2], wb.scope.probe_tip_world()]:
			out["scope probe end"] = out["scope probe end"].merge(rect_of(wb.cam, [q + Vector3(-0.01, -0.01, -0.01), q + Vector3(0.01, 0.01, 0.01)], asp)) if out.has("scope probe end") else rect_of(wb.cam, [q + Vector3(-0.01, -0.01, -0.01), q + Vector3(0.01, 0.01, 0.01)], asp)
	return out

## Names of what the meter's outline overlaps on screen (terminals, jacks, lead ends and the case); empty is clear.
static func dmm_overlaps(wb: Workbench, asp: float) -> Array:
	var hull := dmm_hull(wb, asp); var out: Array = []
	var rs := terminal_rects(wb, asp)
	if wb.case_node != null: rs["the case"] = case_rect(wb, asp)
	for k in rs:
		var r: Rect2 = rs[k]
		if r.size == Vector2.ZERO: continue
		if not Geometry2D.intersect_polygons(hull, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])).is_empty(): out.append(k)
	# the lid lies on the mat beside the case: the meter's feet may not stand on it (their footprints, on the bench plane)
	if wb.case_node != null and not Geometry2D.intersect_polygons(FrameCheck.footprint(wb.dmm), FrameCheck.footprint(wb.case_node.lid)).is_empty(): out.append("the case lid")
	return out

static func tag_rects(wb: Workbench, asp: float) -> Array:
	var out: Array = []
	if wb.sort_box == null: return out
	for c in wb.sort_box.tag_corners(): out.append(rect_of(wb.cam, c, asp))
	return out

## 12-07 (art read): which of the meter's leads ("red", "black") cross a bin tag on screen. The lead's settled line (what the rope last published)
## is projected and walked in 2 px steps; a lead that has no line yet (no probe placed) crosses nothing. Names of the leads that do; empty is clear.
static func leads_over_tags(wb: Workbench, asp: float) -> Array:
	var out: Array = []
	var tags := tag_rects(wb, asp)
	for k in ["red", "black"]:
		var line: PackedVector3Array = wb._last_line.get(k, PackedVector3Array())
		var hit := false
		for i in range(line.size() - 1):
			var a := FrameCheck.point(wb.cam, line[i], asp); var b := FrameCheck.point(wb.cam, line[i + 1], asp)
			var n := maxi(1, int(a.distance_to(b) / 2.0))
			for j in n + 1:
				var q := a.lerp(b, float(j) / n)
				for r: Rect2 in tags:
					if r.has_point(q): hit = true; break
				if hit: break
			if hit: break
		if hit: out.append(k)
	return out

## 12-07 (art read 4): the bin tags the meter's body covers on screen (the right-hand column was cut by the nearer meter). Tag indexes; empty is clear.
static func meter_over_tags(wb: Workbench, asp: float) -> Array:
	var out: Array = []
	var hull := dmm_hull(wb, asp)
	var tags := tag_rects(wb, asp)
	for i in tags.size():
		var r: Rect2 = tags[i]
		var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		for q in Geometry2D.intersect_polygons(hull, poly):
			var a := 0.0
			for j in q.size(): a += (q[j] as Vector2).cross(q[(j + 1) % q.size()]) * 0.5
			if absf(a) > 4.0: out.append(i); break
	return out

## Em height (canvas px, 1920 wide) of each bin tag's text at the camera's pose.
static func tag_px(wb: Workbench, asp: float) -> Array:
	var out: Array = []
	if wb.sort_box == null: return out
	var focal := (1920.0 / asp * 0.5) / tan(deg_to_rad(wb.cam.fov * 0.5))
	for l: Label3D in wb.sort_box._labels:
		if is_instance_valid(l) and l.is_inside_tree(): out.append(float(l.font_size) * l.pixel_size * focal / l.global_position.distance_to(wb.cam.global_position))
	return out

## The customer's case body, its walls (jobs only): what the work view's share-of-width floor in look2_frame_flow measures while the lid is shut or just lifting.
static func case_rect(wb: Workbench, asp: float) -> Rect2: return rect_of(wb.cam, wb._case_corners(), asp) if wb.case_node != null else Rect2()

## The case's lid, once it has settled beside the case (wait for it: the open tween takes 0.9 s).
static func lid_rect(wb: Workbench, asp: float) -> Rect2: return FrameCheck.rect(wb.cam, wb.case_node.lid, asp) if wb.case_node != null else Rect2()

static func report(wb: Workbench, asp: float, id: String) -> String:
	var h := 1920.0 / asp
	var br := board_rect(wb, asp); var pr := parts_rect(wb, asp); var sr := scope_rect(wb, asp); var lr := dmm_lcd_rect(wb, asp)
	var tags := tag_rects(wb, asp)
	var tmin := 1e9; var tmax := -1e9; var txmin := 1e9
	for r: Rect2 in tags: tmax = maxf(tmax, r.end.y); txmin = minf(txmin, r.position.x)
	return "%s %.2f  case %d%% board x%d-%d y%d-%d (%d%% of frame)  parts x%d-%d y%d-%d (%d%% of board)  scope top y%d trace y%d-%d  lcd x%d-%d y%d-%d face %.2f  dmm over %s  tags max y %d min x %d" % [id, asp, int(case_rect(wb, asp).size.x / 19.2), br.position.x, br.end.x, br.position.y, br.end.y, int(br.get_area() * 100.0 / (1920.0 * h)), pr.position.x, pr.end.x, pr.position.y, pr.end.y, int(pr.get_area() * 100.0 / maxf(br.get_area(), 1.0)), sr.position.y, scope_screen_rect(wb, asp).position.y, scope_screen_rect(wb, asp).end.y, lr.position.x, lr.end.x, lr.position.y, lr.end.y, dmm_facing(wb), str(dmm_overlaps(wb, asp)), tmax, txmin]
