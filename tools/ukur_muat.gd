extends SceneTree

# Mengukur pembuatan dunia per langkah. Jalankan:
# godot --headless --path . --script res://tools/ukur_muat.gd -- [kota]

class Terukur extends KLVillage3DView:
	var total := 0.0
	var longest: Array = []

	func _ready() -> void:
		_steps = plan()
		var names := {}
		while _step < _steps.size():
			var name := str(_steps[_step].get_method())
			var from := Time.get_ticks_usec()
			var again: Variant = _steps[_step].call()
			var took := (Time.get_ticks_usec() - from) / 1000.0
			total += took
			names[name] = names.get(name, 0.0) + took
			longest.append([took, name])
			if not (again is bool and again):
				_step += 1
		built = true
		for name in names:
			if names[name] > 3.0:
				print("UKUR %-26s %7.1f ms" % [name, names[name]])
		longest.sort_custom(func(a, b): return a[0] > b[0])
		print("UKUR TOTAL %.1f ms dalam %d langkah; terlama %s" % [total, longest.size(), str(longest.slice(0, 5))])

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		KLMap.use(args[0])
	root.add_child(Terukur.new())
	quit.call_deferred()
