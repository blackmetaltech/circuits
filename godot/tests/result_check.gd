extends RefCounted
## QA: a job's result as the player sees it equals the engine's benchResult for the same build. Returns the mismatches (empty = equal).
## wb: the Workbench after run_test(); w0: wallet_minor before the test (-1 = not known: the wallet check is skipped).
static func mismatches(wb: Workbench, w0 := -1) -> Array:
	var bad: Array = []
	var r: Dictionary = wb.backend.last_result
	if r.is_empty(): return ["no benchResult on the backend"]
	if bool(r.get("pass", false)) != wb.backend.passed: bad.append("pass: engine %s, bench %s" % [str(r.get("pass")), str(wb.backend.passed)])
	var pay := int(r.get("pay", 0)); var pt := str(r.get("payText", ""))
	if pay > 0:
		if wb.paid_text() != pt: bad.append("paid text '%s' != engine payText '%s'" % [wb.paid_text(), pt])
		if w0 >= 0 and wb.backend.wallet_minor - w0 != pay: bad.append("wallet moved %d, engine pay %d" % [wb.backend.wallet_minor - w0, pay])
		# the money the player is told is the money the engine paid: the note (or a card line) names the same amount
		var seen := wb.note.contains(pt)
		for lb in wb.find_children("*", "Label", true, false): if (lb as Label).is_visible_in_tree() and (lb as Label).text.contains(pt): seen = true
		if not seen: bad.append("no label or note on screen names the engine's pay '%s' (note: %s)" % [pt, wb.note.left(60)])
	var stars := int(r.get("stars", 0))
	if int(wb.backend.ticket.get("stars", 0)) != stars: bad.append("stars: engine %d, ticket %d" % [stars, int(wb.backend.ticket.get("stars", 0))])
	return bad
