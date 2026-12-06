extends Control

var age := 0
var reaction := "neutral"
var racing := false
var runner := 0.0


func _draw() -> void:
	var scale_px := size / Vector2(160, 62)
	draw_set_transform(Vector2.ZERO, 0.0, scale_px)
	if racing:
		block(0, 0, 160, 62, "241d3b")
		for i in range(8):
			block(i * 21, 19, 12, 1, "684c79")
			block(i * 21 + 8, 45, 12, 1, "684c79")
		var x := 10 + int(runner * 120)
		block(143, 23, 8, 16, "d47c9d")
		block(145, 25, 4, 12, "ffb99c")
		block(x - 6, 32, 8, 2, "d0c3f1")
		block(x - 9, 34, 4, 2, "ad92dc")
		block(x, 28, 11, 9, "fff1cf")
		block(x + 8, 30, 2, 2, "2b2441")
		return
	block(0, 0, 160, 47, "303253")
	block(0, 45, 160, 17, "564568")
	block(0, 45, 160, 2, "705a7b")
	block(13, 8, 37, 27, "161a32")
	block(15, 10, 33, 23, "596ca1")
	block(16, 24, 31, 9, "a184a7")
	block(24, 14, 5, 5, "ffe0a5")
	block(31, 10, 2, 23, "27314f")
	block(15, 21, 33, 2, "27314f")
	block(16, 49, 128, 9, "775d8d")
	block(21, 51, 118, 5, "9b72a4")
	block(112, 31, 34, 4, "c18b83")
	block(114, 35, 3, 14, "b77c78")
	block(141, 35, 3, 14, "b77c78")
	block(126, 26, 10, 5, "e8bc83")
	block(120, 28, 6, 3, "a5c49d")
	var y := 22 if age >= 5 else 27
	block(72, y, 16, 13, "221b30")
	block(70, y + 4, 20, 8, "221b30")
	block(72, y + 7, 16, 10, "f1ac88")
	block(74, y + 10, 2, 2, "221b30")
	block(84, y + 10, 2, 2, "221b30")
	block(78, y + 14, 4, 1, "a95664")
	var shirt := "98c5ad" if reaction == "study" else "e5a280"
	if reaction == "rebel":
		shirt = "bfa3e4"
	block(72, y + 17, 16, 8, shirt)
	block(74, y + 25, 4, 3, "29213d")
	block(82, y + 25, 4, 3, "29213d")


func block(x: int, y: int, width: int, height: int, color: String) -> void:
	draw_rect(Rect2(x, y, width, height), Color(color))
