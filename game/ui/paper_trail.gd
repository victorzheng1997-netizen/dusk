extends CanvasLayer
## Chapter 2's papers held up close: bills, cards, the will. ChapterTwo shows
## one for each "@pose paper <cue>" that names a document; any other cue
## puts the papers away. Stays above the dialogue and its longest choice menu.
const Journal := preload("res://ui/journal.gd")
const Style := preload("res://ui/menu_style.gd")
var page: Control


func _ready() -> void:
	layer = 8


func display(cue: String) -> void:
	if page:
		page.free()
	page = Control.new()
	page.size = Vector2(640, 360)
	add_child(page)
	var j := Journal.new(page)
	if cue in ["lane_bend", "lane_cross", "search", "aligned", "traces", "retry", "across", "conclusion", "solved"]:
		j.rect(0, 0, 640, 360, Color(Journal.NAVY, 0.55))
		var sketch := preload("res://ui/search_routes.gd").new()
		sketch.cue = cue
		page.add_child(sketch)
		if cue == "retry":
			Controls.click("refuse")
		elif cue in ["aligned", "across", "solved", "traces"]:
			Controls.click("choose")
		else:
			Journal.rustle(self, true)
		return
	if cue in ["puppy", "fridge"]:
		j.rect(0, 0, 640, 360, Color(Journal.NAVY, 0.52))
		j.rect(194, 26, 258, 184, Color(Journal.NAVY, 0.6))
		j.rect(191, 22, 258, 184, Journal.CREAM)
		var print_image := TextureRect.new()
		print_image.texture = preload("res://art/world/props/barney_photo.png")
		print_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		print_image.position = Vector2(200, 31)
		page.add_child(print_image)
		if cue == "fridge":
			var pear := TextureRect.new()
			pear.texture = preload("res://art/world/props/pear_magnet.png")
			pear.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pear.scale = Vector2(2, 2)
			pear.position = Vector2(308, 9)
			page.add_child(pear)
		return
	if cue in ["dispatch_receipt", "seam", "christmas"]:
		if cue != "seam":
			Journal.rustle(self)
		j.rect(0, 0, 640, 360, Color(Journal.NAVY, 0.56))
		j.rect(174, 26, 300, 141, Color(Journal.NAVY, 0.6))
		j.rect(170, 22, 300, 141, Journal.CREAM)
		if cue == "dispatch_receipt":
			j.words("County police    /    Receipt", 191, 32, 270, 23, 16, Journal.WINE)
			j.rect(191, 60, 255, 1, Journal.RULE)
			j.words("Pier repairs    /    Two boards", 191, 67, 265, 22, 14, Journal.INK)
			j.words("Daybook received", 191, 91, 264, 22, 14, Journal.INK)
			j.words("Ticket 318    /    White original", 191, 116, 265, 22, 14, Journal.INK)
			j.rect(191, 138, 204, 2, Journal.WINE)
		elif cue == "seam":
			j.words("Collar lining", 193, 38, 250, 24, 17, Journal.WINE)
			j.words("Split seam by the buckle", 193, 75, 250, 21, 15, Journal.INK)
			j.words("Yellow thread under the lining", 193, 106, 260, 22, 14, Journal.INK)
			j.rect(193, 129, 97, 3, Color("#c39328"))
		else:
			var dog := TextureRect.new()
			dog.texture = preload("res://art/world/chars/lurcher/idle_right_0.png")
			dog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			dog.position = Vector2(180, 26)
			page.add_child(dog)
			j.words("Happy Christmas", 308, 53, 158, 26, 15, Journal.WINE)
			j.words("He’s claimed the sofa.", 308, 91, 155, 48, 13, Journal.INK)
		return
	var leaves := _leaves(cue)
	if leaves.is_empty():
		return
	j.rect(0, 0, 640, 360, Color(Journal.NAVY, 0.58))
	# Lift the binding and the ink together above the five hearing choices.
	if cue in ["fire_report", "fire_mark"]:
		var sheets := Control.new()
		sheets.position.y = -16
		page.add_child(sheets)
		j = Journal.new(sheets)
	j.spread(60, 35, 520, 141, 320, 117)
	for i in 2:
		var x := 85 + i * 253
		var rows: Array = leaves[i]
		Style.print_type(j.text(rows[0], x, 48, 218, 16, Journal.WINE), 14, "Baskerville", 1)
		j.rect(x, 70, 216, 1, Journal.RULE)
		for row in range(1, rows.size()):
			j.words(rows[row], x, 75 + (row - 1) * 21, 218, 21, 14, Journal.INK)
	if cue in ["coat_hem", "coat_sewing"]:
		var coat := TextureRect.new()
		coat.texture = preload("res://art/world/props/cottage_coat.png")
		coat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		coat.position = Vector2(226, 74)
		coat.scale = Vector2(0.875, 0.875)
		page.add_child(coat)
	if cue == "fire_mark":
		j.rect(85, 115, 57, 2, Journal.WINE)
	elif cue in ["fire_crossed", "fire_route", "fire_rota"]:
		j.rect(336, 83, 102, 2, Journal.WINE)
		j.rect(336, 104, 78, 2, Journal.WINE)
	if cue not in ["fire_mark", "fire_crossed", "fire_route", "fire_rota", "fire_corrected"]:
		Journal.rustle(self, true)


func _leaves(cue: String) -> Array:
	match cue:
		"coat_hem", "coat_sewing":
			var edge := ["Inside the fold", "Yellow and white check", "Two rows of tiny stitches", "round the end."] if cue == "coat_sewing" else ["Bottom edge", "Something stiff between", "the lining and the wool."]
			return [["Ada’s coat", "Small, even", "stitches under", "one long loop."], edge]
		"august_shifts":
			return [["14 August   /   Quay", "J. Aldridge    6 am to 6 pm", "T. Lane          6 pm to 6 am"],
				["14 August   /   Ward", "M. Croft       6 pm to 6 am", "R. Shaw         6 am to 6 pm"]]
		"rescue_beds":
			return [["Ring the crew", "Four beds and two places", "in the net loft.", "Coyle can see us coming."],
				["Follow the van", "Four beds. Two stay at", "the practice with Kit.", "Coyle takes the books."]]
		"fire_report", "fire_mark":
			return [["Night team’s copy", "The witness recognised", "the owner of the green coat", "leaving by the back stairs."],
				["Witness interview", "Somebody came past me", "and went down the back stairs.", "I knew that green coat", "straight away."]]
		"fire_corrected":
			return [["Correction on file", "The witness saw someone", "leaving by the back stairs.", "She recognised the green", "coat they wore."],
				["Interview", "Rook    I know the man who", "owns that coat.", "Witness    How tall is he?"]]
		"fire_notes", "fire_crossed", "fire_route", "fire_rota":
			var notes := ["Night shift", "Who let Nell into", "the cannery?"]
			if cue == "fire_route":
				notes.append_array(["Where were you working", "that night?"])
			elif cue == "fire_rota":
				notes.append("Who else was on with you?")
			return [["Grace’s map", "Steps to footbridge", "Tide gauge to footbridge", "Cannery lane to mill"], notes]
		"nell_poster":
			return [["First search poster", "Nell Ashby", "Blue cardigan", "Grey socks"], ["Rook’s notes", "No mention of hair", "Original with Grace", "Copy at Records"]]
		"collection":
			return [["Treatment card", "K03    Ada Morrow", "Please keep his collar", "for me."], ["Collection slip", "Personal effects", "For the council", "Collector    Unnamed"]]
		"invoice":
			return [["Coyle’s books", "906     Paid", "906     Paid"], ["Practice ledger", "906     One payment", "Previous quarter", "Second sheet    COPY"]]
		"requested":
			return [["County treasurer", "Bill 906", "Previous quarter"], ["Request sent", "Transfers", "Signed claims", "Awaiting reply"]]
		"dog_books":
			return [["Treatment card", "K03    Old dog", "A. Morrow"], ["Ada’s books", "Breeding book    K03", "April ledger       K72"]]
		"wrong_pup":
			return [["Treatment card", "K03    Old dog"], ["Different dog", "K72    Friday’s pup", "Try the breeding book"]]
		"arrivals":
			return [["Arrivals  /  March", "First week     Entries"], ["Second week", "", "", "Third week    Entries"]]
		"barney":
			return [["Treatment card", "K03    Old dog"], ["Breeding book", "K03    Barney", "Fourteen years ago", "A blanket with corners"]]
		"bills":
			return [["Kit’s scrap", "W42    /    Bed six", "Dressing changed today"], ["Rescue fund", "W24    Bed six, last month", "W42    Dressing, M8", "W41    Dressing, T3"]]
		"index":
			return [["Litter index", "W42    /    M8"], ["Ward book", "Bed six", "Collected yesterday"]]
		"receipt":
			return [["County carbon", "A17    Sergeant Pike", "Approved by S.H."], ["Records request", "W08    /    W11", "Received by S.H."]]
		"payment":
			return [["Rescue fund", "Two dressings", "Four sacks of meal", "A17    Sergeant Pike"], ["Attached papers", "Vet’s bill", "Delivery note", ""]]
		"wages":
			return [["Works register", "318    Pier repairs", "Wednesday night"], ["Worker’s copy", "318    Day rate"]]
		"cards":
			var leg := "W08    Cuts to foreleg"
			var arm := "W11    Shoulder, 3 cm"
			if Game.state.has_flag("wire_found"):
				leg += "    /    K16"
			if Game.state.has_flag("door_found"):
				arm += "    /    K61"
			return [["Treatment cards", leg, arm], ["Ada’s book   /   April", "3     Old wire, foreleg", "8     Back for weighing", "11   Van door, 3 cm"]]
		"friday":
			return [["Ada’s book   /   April", "3     K16    Foreleg cuts", "11   K61    Shoulder wound", "Both reports, same driver"], ["Friday   /   12 April", "K72    3,140 g", "Two meals, no fish", "Sold to Coyle. Paid."]]
		"monday":
			return [["Ada’s book   /   April", "3     K16    Foreleg cuts", "11   K61    Shoulder wound", "12   K72    Sold to Coyle"], ["Monday   /   15 April", "Saw his pens by the office", "Clean water. Dry beds."]]
		"pickup", "copy":
			return [["Yesterday   /   W42", "Marked collected", "No signature", "Fed this morning"], ["Driver’s copy   /   Today", "W42    To pen, complete", "W41    South quay, 2 pm", "W42    Marsh pen, 2 pm"]]
		"receipt_back":
			return [["Collection receipt", "W42", "East Quay"], ["Reverse", ""]]
		"transfer":
			return [["Pickup cancelled", "W42    East Quay", "Countersigned by driver"], ["Transfer for observation", "W42    Vet’s practice", "Bed confirmed", "Signed by Kit"]]
		"card", "collar_note":
			var note := ["In the margin"]
			if cue == "collar_note":
				note.append_array(["Please keep his collar", "for me.", "A. Morrow"])
			return [["Treatment card", "K03    Dog", "Ada Morrow"], note]
		"terms":
			return [["Will of Ada Morrow", "Rook"], ["Bequest", "The cottage", "Personal belongings"]]
		"page_turn":
			return [["Kit", "Kennels and grounds", "Enclosures, office", "and washhouse"], ["Equipment and supplies", "Use of the drive", "shared with Rook"]]
		"notebook", "council":
			return [["Practice, opening time", "K03    Ada Morrow", "Ask about the collar"], ["Council pickup", "Who called?", "Date of bill 906"]]
	return []
