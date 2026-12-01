extends Node3D
class_name KLVillage3DView

const GRID_SCALE := 1.45
var camera: Camera3D
var avatar: Node3D
var avatar_body: MeshInstance3D
var world_root: Node3D
var villagers: Array[Dictionary] = []
var camera_follow_offset := Vector3(23,30,23)

func _ready() -> void:
	_build_world()
	_build_camera()
	_build_avatar()

func _mat(hex: String, roughness: float = 0.86, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.html(hex)
	m.roughness = roughness
	m.metallic = metallic
	return m

func _surface_mat(hex: String, roughness: float, seed: int, contrast: float = 0.10) -> StandardMaterial3D:
	var material := _mat(hex, roughness)
	var base := Color.html(hex)
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 0.075
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var n := noise.get_noise_2d(float(x), float(y))
			var variation := 1.0 + n * contrast
			var grain := 0.97 + float((x * 17 + y * 31 + seed) % 7) * 0.009
			var color := Color(
				clampf(base.r * variation * grain, 0.0, 1.0),
				clampf(base.g * variation * grain, 0.0, 1.0),
				clampf(base.b * variation * grain, 0.0, 1.0),
				1.0
			)
			image.set_pixel(x, y, color)
	var texture := ImageTexture.create_from_image(image)
	material.albedo_texture = texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material.uv1_scale = Vector3(5.0, 5.0, 1.0)
	return material

func _box(parent: Node3D, label: String, pos: Vector3, size: Vector3, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.rotation_degrees = rot
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(node)
	return node

func _sphere(parent: Node3D, label: String, pos: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	node.mesh = mesh
	node.position = pos
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(node)
	return node

func _cylinder(parent: Node3D, label: String, pos: Vector3, radius: float, height: float, material: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	node.mesh = mesh
	node.position = pos
	node.rotation_degrees = rot
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(node)
	return node


func _city_pos(city_x: float, city_z: float) -> Vector3:
	# Koordinat ruang dunia langsung dari layout FTTR CITY v21, diperkecil untuk kampung.
	return Vector3((city_x - 73.0) * 0.16, 0.0, (city_z + 5.3) * 0.16)

func _road_between(a: Vector3, b: Vector3, width: float, material: Material, label: String) -> void:
	var delta := b - a
	var length := Vector2(delta.x, delta.z).length()
	if length < 0.05:
		return
	var road := _box(world_root, label, (a + b) * 0.5 + Vector3(0, 0.015, 0), Vector3(width, 0.10, length + 0.16), material)
	road.rotation.y = atan2(delta.x, delta.z)

func _road_line(city_a: Vector2, city_b: Vector2, width: float, material: Material, label: String) -> void:
	_road_between(_city_pos(city_a.x, city_a.y), _city_pos(city_b.x, city_b.y), width, material, label)

func _build_fttr_village_roads(asphalt: Material, concrete: Material, pale: Material) -> void:
	# Jaringan jalan mengikuti koordinat jalan utama FTTR CITY v21, lalu disederhanakan untuk kampung.
	var vertical := [-104.0, -62.0, -23.0, 14.0, 48.0, 76.0, 108.0, 154.0, 208.0, 250.0]
	var horizontal := [-58.0, -21.0, -5.5, 2.0, 47.5]
	for i in range(vertical.size()):
		var x: float = vertical[i]
		var z0 := -58.0
		var z1 := 47.5
		if i == 4:
			_road_line(Vector2(x,z0), Vector2(x,z1), 1.45, asphalt, "FTTR main village road %d" % i)
		elif i == 7:
			_road_line(Vector2(x,z0), Vector2(x,z1), 1.35, asphalt, "FTTR market road %d" % i)
		else:
			_road_line(Vector2(x,z0), Vector2(x,z1), 0.88, concrete, "FTTR neighborhood lane %d" % i)
	for j in range(horizontal.size()):
		var z: float = horizontal[j]
		var x_end := 250.0
		if j == 2:
			x_end = 84.0
		elif j == 3:
			continue
		_road_line(Vector2(-104.0,z), Vector2(x_end,z), 1.35 if j == 2 or j == 4 else 0.92, asphalt if j == 2 or j == 4 else concrete, "FTTR cross village road %d" % j)
	_road_line(Vector2(108.0,2.0), Vector2(250.0,2.0), 0.92, concrete, "East settlement lane")
	# Jembatan kampung melintasi sungai pada beberapa pertemuan jalan.
	for crossing in [Vector2(-62,23),Vector2(-23,13),Vector2(14,10),Vector2(48,12),Vector2(76,6),Vector2(108,-9),Vector2(154,-14),Vector2(208,-8)]:
		var bridge := _city_pos(crossing.x, crossing.y)
		_box(world_root, "Stone bridge deck", bridge + Vector3(0,0.12,0), Vector3(1.8,0.22,2.4), pale)
		for side in [-1.0,1.0]:
			_box(world_root, "Bridge rail", bridge + Vector3(side*0.82,0.48,0), Vector3(0.10,0.55,2.4), _mat("#80694e"))

func _build_river_and_fields(grass: Material, water: Material, bank: Material) -> void:
	# Sungai berkelok mengikuti centerline FTTR CITY, diubah menjadi sungai kampung.
	var river_points := [Vector2(256,-10),Vector2(228,-6),Vector2(200,-12),Vector2(172,-8),Vector2(150,-14),Vector2(132,-17),Vector2(112,-9),Vector2(92,0),Vector2(72,8),Vector2(52,12),Vector2(32,9),Vector2(12,11),Vector2(-6,16),Vector2(-24,13),Vector2(-42,17),Vector2(-60,23),Vector2(-80,19),Vector2(-104,27)]
	for i in range(river_points.size()-1):
		var a := _city_pos(river_points[i].x, river_points[i].y)
		var b := _city_pos(river_points[i+1].x, river_points[i+1].y)
		_road_between(a,b,1.55,bank,"River bank %d" % i)
		_road_between(a + Vector3(0,0.035,0),b + Vector3(0,0.035,0),1.18,water,"Kali Sukamaju %d" % i)
	# Danau timur menjadi embung kampung.
	var lake_pos := _city_pos(132.0,-19.0)
	var shore := _sphere(world_root,"Embung grassy shore",lake_pos,1.0,grass)
	shore.scale = Vector3(2.8,0.07,1.85)
	var lake := _sphere(world_root,"Embung Sukamaju",lake_pos+Vector3(0,0.055,0),1.0,water)
	lake.scale = Vector3(2.45,0.10,1.55)
	# Petak sawah di sisi luar permukiman.
	for i in range(6):
		var p := _city_pos(-92.0 + i*7.0, 42.0)
		var plot := _box(world_root,"Rice field plot %d" % i,p+Vector3(0,0.025,0),Vector3(1.05,0.045,2.0),_mat("#789e55"))
		plot.rotation.y = -0.12
		for row in range(4):
			_box(world_root,"Rice paddy row",p+Vector3(0,0.055,-0.72+row*0.46),Vector3(0.94,0.018,0.035),_mat("#a8c66d"))


func _build_street_lamp(pos: Vector3, index: int) -> void:
	var g := Node3D.new()
	g.name = "Street lamp %02d" % index
	g.position = pos
	world_root.add_child(g)
	var pole := _mat("#4d554e",0.55,0.35)
	var lamp := _mat("#ffe2a2",0.28)
	_cylinder(g,"Lamp post",Vector3(0,2.1,0),0.075,4.2,pole)
	_box(g,"Lamp arm",Vector3(0.34,4.05,0),Vector3(0.72,0.08,0.08),pole)
	_box(g,"Lamp shade",Vector3(0.68,3.98,0),Vector3(0.38,0.12,0.32),pole)
	_sphere(g,"Lamp bulb",Vector3(0.68,3.89,0),0.11,lamp)

func _build_power_pole(pos: Vector3, index: int) -> void:
	var g := Node3D.new()
	g.name = "Electric pole %02d" % index
	g.position = pos
	world_root.add_child(g)
	var wood := _mat("#76563c")
	var cable := _mat("#242c2b",0.5,0.15)
	_cylinder(g,"Concrete utility pole",Vector3(0,3.1,0),0.13,6.2,_mat("#827f70"))
	_box(g,"Crossbar",Vector3(0,5.65,0),Vector3(1.45,0.12,0.14),wood)
	for x in [-0.52,0,0.52]:
		_cylinder(g,"Insulator",Vector3(x,5.82,0),0.07,0.22,_mat("#d8d1b8"))
	# Short visible cable spans between poles, kept low-poly for mobile.
	_box(g,"Overhead cable",Vector3(0,5.52,1.8),Vector3(0.035,0.035,3.6),cable)

func _build_bench(pos: Vector3, index: int) -> void:
	var g := Node3D.new()
	g.name = "Village bench %02d" % index
	g.position = pos
	world_root.add_child(g)
	var timber := _mat("#896343")
	var iron := _mat("#414b46",0.5,0.35)
	_box(g,"Bench seat",Vector3(0,0.52,0),Vector3(1.65,0.12,0.48),timber)
	_box(g,"Bench back",Vector3(0,0.92,-0.2),Vector3(1.65,0.62,0.12),timber)
	for x in [-0.62,0.62]:
		_box(g,"Bench leg",Vector3(x,0.26,0),Vector3(0.12,0.52,0.38),iron)

func _build_yard_details(pos: Vector3, index: int) -> void:
	var g := Node3D.new()
	g.name = "Home garden %02d" % index
	g.position = pos
	world_root.add_child(g)
	_box(g,"Garden soil",Vector3(0,0.04,0),Vector3(2.4,0.08,1.45),_mat("#806847"))
	for row in range(2):
		for col in range(4):
			var x := -0.82 + col*0.54
			var z := -0.34 + row*0.68
			_cylinder(g,"Vegetable stem",Vector3(x,0.28,z),0.045,0.48,_mat("#477448"))
			_sphere(g,"Vegetable leaves",Vector3(x,0.52,z),0.22,_mat("#67964d"))

func _build_small_animal(pos: Vector3, index: int) -> void:
	var g := Node3D.new()
	g.name = "Village chicken %02d" % index
	g.position = pos
	world_root.add_child(g)
	var feather := _mat("#d6c6a4")
	var red := _mat("#a94d3b")
	var beak := _mat("#d9a64c")
	_sphere(g,"Chicken body",Vector3(0,0.34,0),0.32,feather)
	_sphere(g,"Chicken head",Vector3(0.18,0.58,0),0.17,feather)
	_sphere(g,"Chicken comb",Vector3(0.18,0.75,0),0.08,red)
	_box(g,"Chicken beak",Vector3(0.34,0.56,0),Vector3(0.15,0.08,0.10),beak)
	for x in [-0.12,0.16]:
		_cylinder(g,"Chicken leg",Vector3(x,0.12,0),0.025,0.24,beak)

func _build_roadside_life() -> void:
	var lamp_positions := [_city_pos(-62,-38),_city_pos(48,-40),_city_pos(48,38),_city_pos(154,35),_city_pos(208,0),_city_pos(-23,-18),_city_pos(108,-32)]
	for i in range(lamp_positions.size()):
		_build_street_lamp(lamp_positions[i],i)
	var pole_positions := [_city_pos(-82,-28),_city_pos(-23,-28),_city_pos(14,-28),_city_pos(76,-28),_city_pos(154,-28),_city_pos(220,-28)]
	for i in range(pole_positions.size()):
		_build_power_pole(pole_positions[i],i)
	_build_bench(_city_pos(-42,-44),0)
	_build_bench(_city_pos(180,37),1)
	_build_yard_details(_city_pos(-55,20),0)
	_build_yard_details(_city_pos(36,34),1)
	_build_small_animal(_city_pos(-75,33),0)
	_build_small_animal(_city_pos(-68,34),1)

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "Sukamaju3D"
	add_child(world_root)

	var grass := _surface_mat("#789b5b", 1.0, 11, 0.18)
	var grass_light := _surface_mat("#88a967", 1.0, 17, 0.12)
	var asphalt := _surface_mat("#343d3c", 0.98, 23, 0.12)
	var concrete := _surface_mat("#c7b99e", 0.96, 29, 0.08)
	var pale_concrete := _surface_mat("#dfd3b9", 0.96, 31, 0.07)
	var brick := _surface_mat("#ad7049", 0.94, 37, 0.11)
	var wood := _surface_mat("#75503a", 0.9, 41, 0.09)
	var dark_wood := _mat("#493729")
	var terracotta := _mat("#a84f35")
	var roof_light := _mat("#c36a43")
	var leaf := _mat("#42784a")
	var leaf_light := _mat("#679b54")
	var metal := _mat("#344d48", 0.42, 0.5)
	var glass := _mat("#8ebdc0", 0.22, 0.12)
	var white := _mat("#eee7d5")

	_box(world_root, "Sukamaju village terrain", Vector3(0,-0.34,0), Vector3(62,0.55,24), grass)
	for i in range(70):
		var x := -29.0 + float((i*17)%58)
		var z := -10.0 + float((i*29)%20)
		_box(world_root,"Grass texture patch %02d" % i,Vector3(x,-0.045,z),Vector3(1.2,0.025,0.72),grass_light,Vector3(0,float(i*13%180),0))

	var river_water := _surface_mat("#5799a5",0.24,101,0.045)
	var river_bank := _surface_mat("#8b9871",0.96,103,0.08)
	_build_river_and_fields(grass,river_water,river_bank)
	_build_fttr_village_roads(asphalt,concrete,pale_concrete)

	# Titik fasilitas mengikuti blok permukiman pada map FTTR, dengan fungsi bangunan kampung.
	_build_warung(_city_pos(20,-5))
	_build_house(_city_pos(-55,12))
	_build_market(_city_pos(100,12))
	_build_workshop(_city_pos(180,-30))
	_build_school(_city_pos(140,30))
	_build_mosque(_city_pos(-75,-15))
	_build_mill(_city_pos(60,-40))
	_build_village_hall(_city_pos(20,25))
	_build_expedition_kiosk(_city_pos(220,20))
	_build_gate(_city_pos(-100,0))
	_build_roadside_life()

	# Lapangan warga menggantikan kompleks stadion kota: tetap ada ruang football kampung.
	var field_mat := _mat("#477d4d",1.0)
	var field_a := _city_pos(-48,-48)
	_box(world_root,"Lapangan football Sukamaju",field_a+Vector3(0,0.03,0),Vector3(5.8,0.06,3.5),field_mat)
	for x in [-2.55,2.55]:
		_box(world_root,"Football goal post",field_a+Vector3(x,0.48,0),Vector3(0.10,0.95,1.1),white)
	var field_b := _city_pos(181,23)
	_box(world_root,"Lapangan voli warga",field_b+Vector3(0,0.03,0),Vector3(4.0,0.06,2.6),_mat("#a88c61"))

	# Pepohonan dan pagar hidup mengikuti tepi blok dan bantaran sungai.
	for p in [Vector2(-100,-52),Vector2(-85,-50),Vector2(-70,-50),Vector2(-8,-52),Vector2(24,-52),Vector2(65,-52),Vector2(120,-52),Vector2(220,-50),Vector2(240,43),Vector2(190,43),Vector2(80,43),Vector2(20,43),Vector2(-40,43),Vector2(-95,43),Vector2(-72,25),Vector2(30,20),Vector2(120,-5),Vector2(220,8)]:
		_add_tree(_city_pos(p.x,p.y))
	for i in range(18):
		var p := _city_pos(-95.0 + float((i*19)%330),-42.0 + float((i*13)%82))
		_add_shrub(p,leaf,leaf_light)

	_build_car(_city_pos(14,-21))
	_add_npc(_city_pos(-12,-10),"#315a70","#514336")
	_add_npc(_city_pos(105,18),"#d2a14f","#46513d")
	_add_npc(_city_pos(165,-8),"#668c9c","#514336")

func _process(delta: float) -> void:
	if is_instance_valid(avatar) and is_instance_valid(camera):
		var focus := avatar.global_position
		var desired := focus + camera_follow_offset
		camera.global_position = camera.global_position.lerp(desired, clampf(delta * 2.8, 0.0, 1.0))
		camera.look_at(focus + Vector3(0,0.7,0), Vector3.UP)
	for villager in villagers:
		var actor: Node3D = villager.actor
		if not is_instance_valid(actor):
			continue
		var target: Vector3 = villager.target
		var direction := target - actor.position
		if direction.length() < 0.35:
			var route: Array = villager.route
			villager.target = route[randi() % route.size()]
			direction = villager.target - actor.position
		if direction.length() > 0.01:
			actor.position += direction.normalized() * float(villager.speed) * delta
			actor.rotation.y = atan2(direction.x, direction.z)
			actor.position.y = absf(sin(Time.get_ticks_msec() * 0.008 + float(villager.phase))) * 0.035

func _build_camera() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#8da77c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#d3dfc4")
	env.ambient_light_energy = 0.88
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = env
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-32,0)
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 38.0
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)

	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 39.0
	camera.position = Vector3(23,30,23)
	add_child(camera)
	camera.look_at(Vector3(0,0,0), Vector3.UP)
	camera.make_current()

func _grid(p: Vector2) -> Vector3:
	return Vector3(p.x*GRID_SCALE,0,p.y*GRID_SCALE)

func _build_warung(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Warung Makan"
	g.position = origin
	world_root.add_child(g)
	var wall := _surface_mat("#bd8052", 0.92, 51, 0.08)
	var wood := _surface_mat("#70462f", 0.9, 53, 0.08)
	var trim := _mat("#493329")
	var tile := _surface_mat("#a94f35", 0.88, 59, 0.10)
	var tile_hi := _surface_mat("#c16b43", 0.88, 61, 0.10)
	var cream := _mat("#ead7b4")
	var glass := _mat("#8cc2c7",0.2,0.12)
	var metal := _mat("#58615a",0.42,0.45)

	_box(g,"Warung tiled floor",Vector3(0,0.08,0),Vector3(9.0,0.16,6.6),cream)
	_box(g,"Back wall",Vector3(0,1.65,-2.65),Vector3(8.7,3.2,0.25),wall)
	_box(g,"Left wall",Vector3(-4.25,1.55,0),Vector3(0.25,3.0,5.5),wall)
	_box(g,"Right wall",Vector3(4.25,1.55,-0.4),Vector3(0.25,3.0,4.6),wall)
	# Wooden posts and open storefront.
	for x in [-4.1,-1.4,1.4,4.1]:
		_box(g,"Wood support",Vector3(x,1.7,0.5),Vector3(0.18,3.35,0.18),wood)
	_box(g,"Front beam",Vector3(0,3.1,0.5),Vector3(8.6,0.22,0.22),wood)
	# Two roof planes with repeated tile courses.
	_box(g,"Roof left slope",Vector3(0,3.55,-1.5),Vector3(9.6,0.22,3.55),tile,Vector3(24,0,0))
	_box(g,"Roof right slope",Vector3(0,3.55,1.0),Vector3(9.6,0.22,3.55),tile_hi,Vector3(-24,0,0))
	for row in range(5):
		var z: float = -2.8 + row*0.92
		var y: float = 4.15 - abs(z+0.8)*0.36
		for col in range(18):
			var x := -4.5 + col*0.53
			_box(g,"Roof tile %d %d" % [row,col],Vector3(x,y,z),Vector3(0.47,0.07,0.34),tile_hi if (row+col)%3==0 else tile)
	# Counter, display racks, jars and colorful packets.
	_box(g,"Service counter",Vector3(0,0.72,1.65),Vector3(5.9,1.2,0.72),wood)
	_box(g,"Counter top",Vector3(0,1.37,1.65),Vector3(6.05,0.12,0.82),cream)
	for shelf_y in [1.5,2.25]:
		_box(g,"Back shelf",Vector3(0,shelf_y,-2.43),Vector3(7.2,0.12,0.42),wood)
	for row in range(2):
		for col in range(12):
			var x := -3.1 + col*0.56
			var y: float = 1.83 + row*0.72
			var package_color: String = ["#d9a23c","#a94f37","#5c8c62","#d4c18b","#5e88a0"][(col+row*2)%5]
			_box(g,"Snack pack",Vector3(x,y,-2.16),Vector3(0.28,0.42,0.24),_mat(package_color))
	# Beverage fridge and glass door.
	_box(g,"Cold drink fridge",Vector3(-3.25,1.35,0.05),Vector3(1.25,2.55,0.95),_mat("#b82e27"))
	_box(g,"Fridge glass",Vector3(-3.25,1.38,0.55),Vector3(0.95,2.25,0.04),glass)
	for row in range(4):
		for col in range(2):
			_box(g,"Drink bottle",Vector3(-3.52+col*0.48,0.56+row*0.46,0.60),Vector3(0.22,0.32,0.09),_mat(["#e1b448","#4f9db5","#b84b38","#75a75e"][(row+col)%4]))
	# Hanging bulbs give the frontage a lived-in feel.
	for x in [-2.7,0,2.7]:
		_cylinder(g,"Pendant cord",Vector3(x,2.78,0.62),0.025,0.45,metal)
		_sphere(g,"Warm lamp",Vector3(x,2.51,0.62),0.12,_mat("#ffd98a",0.3))
	# Sign on the road-facing front.
	var sign := Label3D.new()
	sign.text = "WARUNG"
	sign.font_size = 54
	sign.pixel_size = 0.006
	sign.position = Vector3(-2.7,2.65,0.68)
	sign.rotation_degrees = Vector3(0,180,0)
	sign.modulate = Color("#fff2d8")
	g.add_child(sign)

func _build_house(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Rumah warga"
	g.position = origin
	world_root.add_child(g)
	_box(g,"House floor",Vector3.ZERO,Vector3(6.2,0.16,5.4),_mat("#d8c5a5"))
	_box(g,"House wall",Vector3(0,1.35,-1.55),Vector3(5.8,2.7,0.22),_surface_mat("#e6d5b5", 0.95, 67, 0.06))
	_box(g,"House side",Vector3(-2.85,1.25,0),Vector3(0.2,2.5,3.2),_surface_mat("#d8b98f", 0.95, 71, 0.06))
	_box(g,"Door",Vector3(0.9,0.9,-1.40),Vector3(1.0,1.8,0.12),_mat("#754b32"))
	_box(g,"Window",Vector3(-1.45,1.45,-1.40),Vector3(1.0,0.8,0.08),_mat("#8ab8bc",0.2))
	_box(g,"Roof",Vector3(0,3.0,-0.2),Vector3(7.0,0.28,6.4),_surface_mat("#a84e39", 0.88, 73, 0.09),Vector3(0,0,0))
	for i in range(7):
		_box(g,"Roof ridge detail",Vector3(-2.8+i*0.9,3.17,-0.2),Vector3(0.12,0.12,6.1),_mat("#c26b46"))
	_box(g,"Veranda",Vector3(0,0.18,2.7),Vector3(6.2,0.25,1.1),_mat("#c5b392"))

func _build_market(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Pasar Desa"
	g.position = origin
	world_root.add_child(g)
	_box(g,"Market floor",Vector3(0,0.08,0),Vector3(9,0.16,6),_mat("#cdbb9b"))
	_box(g,"Market rear",Vector3(0,1.45,-2.2),Vector3(8.7,2.8,0.2),_surface_mat("#dbc89d", 0.95, 79, 0.06))
	_box(g,"Market awning",Vector3(0,2.9,0.0),Vector3(9.4,0.25,5.4),_mat("#728e62"),Vector3(8,0,0))
	for x in [-3.8,-1.3,1.3,3.8]:
		_cylinder(g,"Market post",Vector3(x,1.45,1.8),0.09,2.8,_mat("#62452e"))
	for stall in range(3):
		var x := -2.8 + stall*2.8
		_box(g,"Produce table",Vector3(x,0.75,0.7),Vector3(2.1,0.12,1.0),_mat("#765139"))
		for n in range(5):
			_sphere(g,"Produce",Vector3(x-0.75+n*0.36,1.05,0.68),0.16,_mat(["#d3aa43","#b74e36","#63944e"][(n+stall)%3]))


func _build_village_hall(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Balai Desa Sukamaju"
	g.position = origin
	world_root.add_child(g)
	_box(g,"Hall foundation",Vector3(0,0.12,0),Vector3(7.8,0.24,5.8),_mat("#c9b995"))
	_box(g,"Hall rear wall",Vector3(0,1.65,-2.55),Vector3(7.2,3.1,0.22),_surface_mat("#e5d9bd",0.95,113,0.05))
	_box(g,"Hall left wall",Vector3(-3.5,1.55,0),Vector3(0.2,2.9,5.1),_mat("#d6c6a5"))
	_box(g,"Hall right wall",Vector3(3.5,1.55,0),Vector3(0.2,2.9,5.1),_mat("#d6c6a5"))
	_box(g,"Hall roof",Vector3(0,3.25,-0.2),Vector3(8.0,0.28,6.2),_surface_mat("#765b43",0.9,127,0.08))
	_box(g,"Hall front steps",Vector3(0,0.22,3.0),Vector3(4.0,0.28,1.0),_mat("#b6a98e"))
	_add_sign(g,Vector3(0,2.55,2.72),"BALAI DESA SUKAMAJU")

func _build_expedition_kiosk(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Agen Ekspedisi"
	g.position = origin
	world_root.add_child(g)
	_box(g,"Courier kiosk floor",Vector3.ZERO,Vector3(4.8,0.14,4.0),_mat("#c7b99e"))
	_box(g,"Courier kiosk wall",Vector3(0,1.25,-1.8),Vector3(4.5,2.5,0.18),_surface_mat("#e1d1ad",0.95,131,0.05))
	_box(g,"Courier kiosk side",Vector3(-2.2,1.15,0),Vector3(0.18,2.3,3.6),_mat("#c6ad85"))
	_box(g,"Courier kiosk roof",Vector3(0,2.55,0),Vector3(5.0,0.2,4.3),_mat("#47745f"))
	_box(g,"Parcel counter",Vector3(0,0.7,1.05),Vector3(2.7,1.0,0.55),_mat("#75503a"))
	_add_sign(g,Vector3(0,2.0,2.08),"AGEN KIRIM")

func _build_workshop(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Bengkel"
	g.position = origin
	world_root.add_child(g)
	_box(g,"Workshop floor",Vector3.ZERO,Vector3(7,0.14,5.6),_mat("#b6b8ae"))
	_box(g,"Workshop back",Vector3(0,1.7,-2.6),Vector3(6.8,3.2,0.18),_mat("#8c9da0"))
	_box(g,"Workshop roof",Vector3(0,3.35,0),Vector3(7.5,0.22,6.2),_mat("#596f78"))
	_box(g,"Tool cabinet",Vector3(-2.2,0.9,-1.8),Vector3(1.0,1.7,0.5),_mat("#c05b3d"))
	_box(g,"Work bench",Vector3(1.6,0.8,-1.5),Vector3(2.3,1.2,0.75),_mat("#70513b"))

func _build_school(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "SD Negeri Sukamaju"
	g.position = origin
	world_root.add_child(g)
	_box(g,"School courtyard",Vector3(0,0.05,0),Vector3(9,0.1,7),_mat("#d5c8ad"))
	_box(g,"School wall",Vector3(0,1.9,-2.7),Vector3(9,3.8,0.25),_mat("#eee3c9"))
	_box(g,"School front",Vector3(0,2.8,-2.5),Vector3(9.2,0.65,0.4),_mat("#d8a64f"))
	for x in [-3.0,0.0,3.0]:
		_box(g,"School window",Vector3(x,2.0,-2.52),Vector3(1.4,1.3,0.08),_mat("#80b5bc",0.22))
	_box(g,"School door",Vector3(0.0,1.1,-2.46),Vector3(1.3,2.1,0.1),_mat("#78533a"))
	_add_sign(g,Vector3(0,3.3,-2.24),"SD NEGERI SUKAMAJU")

func _build_mosque(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Masjid Al-Ikhlas"
	g.position = origin
	world_root.add_child(g)
	_box(g,"Mosque base",Vector3(0,0.12,0),Vector3(7.0,0.25,6.5),_mat("#e5d9bf"))
	_box(g,"Mosque body",Vector3(0,1.8,-0.4),Vector3(6.2,3.4,5.5),_mat("#e8e1ce"))
	_box(g,"Mosque entrance",Vector3(0,1.1,2.45),Vector3(1.7,2.2,0.16),_mat("#47745f"))
	_box(g,"Mosque roof",Vector3(0,3.65,-0.4),Vector3(7.2,0.3,6.5),_mat("#35775b"))
	_cylinder(g,"Dome base",Vector3(0,4.2,-0.4),1.35,0.85,_mat("#c5a34c"))
	_sphere(g,"Dome",Vector3(0,4.8,-0.4),1.15,_mat("#d7b866"))
	_cylinder(g,"Minaret",Vector3(2.5,3.1,-2.6),0.27,5.5,_mat("#e8dfca"))
	_box(g,"Minaret cap",Vector3(2.5,5.95,-2.6),Vector3(0.75,0.28,0.75),_mat("#35775b"))
	_add_sign(g,Vector3(0,3.1,2.65),"MASJID AL-IKHLAS")

func _build_mill(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Penggilingan"
	g.position = origin
	world_root.add_child(g)
	_box(g,"Mill floor",Vector3.ZERO,Vector3(7,0.14,6),_mat("#bcae91"))
	_box(g,"Mill building",Vector3(0,1.65,-1.8),Vector3(6.5,3.2,2.4),_mat("#b89c73"))
	_box(g,"Mill roof",Vector3(0,3.35,-1.8),Vector3(7.0,0.22,3.0),_mat("#795d44"))
	_box(g,"Mill door",Vector3(0,1.1,-0.52),Vector3(1.3,2.0,0.1),_mat("#674831"))

func _build_gate(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Village gate"
	g.position = origin
	world_root.add_child(g)
	for x in [-2.8,2.8]:
		_box(g,"Gate pillar",Vector3(x,1.7,0),Vector3(0.85,3.4,0.85),_mat("#e5dcc9"))
		_box(g,"Pillar cap",Vector3(x,3.48,0),Vector3(1.15,0.18,1.15),_mat("#b7a58a"))
	for x in range(-2,3):
		_box(g,"Gate bar",Vector3(x*0.75,1.2,0.08),Vector3(0.12,2.4,0.12),_mat("#315e50",0.4,0.5))
	_box(g,"Gate top rail",Vector3(0,2.35,0.08),Vector3(4.0,0.14,0.14),_mat("#315e50",0.4,0.5))

func _add_sign(parent: Node3D, pos: Vector3, text_value: String) -> void:
	var label := Label3D.new()
	label.text = text_value
	label.font_size = 32
	label.pixel_size = 0.006
	label.position = pos
	label.modulate = Color("#fff1d2")
	parent.add_child(label)

func _add_tree(pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	world_root.add_child(g)
	_cylinder(g,"Tree trunk",Vector3(0,1.15,0),0.19,2.3,_mat("#725239"))
	_sphere(g,"Tree canopy",Vector3(0,2.7,0),1.05,_mat("#427849"))
	_sphere(g,"Tree canopy light",Vector3(-0.55,2.85,0.12),0.62,_mat("#5e9350"))
	_sphere(g,"Tree canopy shade",Vector3(0.55,2.55,-0.15),0.7,_mat("#356b41"))

func _add_shrub(pos: Vector3, leaf: Material, leaf_light: Material) -> void:
	var g := Node3D.new()
	g.position = pos
	world_root.add_child(g)
	_box(g,"Planter",Vector3(0,0.22,0),Vector3(1.55,0.45,1.0),_mat("#716f5d"))
	_sphere(g,"Shrub center",Vector3(0,0.85,0),0.48,leaf)
	_sphere(g,"Shrub left",Vector3(-0.36,0.72,0.12),0.38,leaf_light)
	_sphere(g,"Shrub right",Vector3(0.34,0.75,-0.12),0.39,leaf)

func _build_car(origin: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Village minivan"
	g.position = origin
	g.rotation_degrees.y = -12
	world_root.add_child(g)
	var body := _mat("#c9c0aa",0.45)
	var glass := _mat("#344e54",0.18,0.18)
	var rubber := _mat("#202322",0.98)
	_box(g,"Car chassis",Vector3(0,0.72,0),Vector3(4.8,0.72,2.15),body)
	_box(g,"Car cabin",Vector3(-0.25,1.42,-0.05),Vector3(2.9,0.95,1.92),body,Vector3(0,0,-3))
	_box(g,"Front windscreen",Vector3(1.22,1.5,-0.05),Vector3(0.04,0.7,1.72),glass,Vector3(0,0,-15))
	_box(g,"Rear window",Vector3(-1.65,1.5,-0.05),Vector3(0.04,0.62,1.65),glass,Vector3(0,0,15))
	for x in [-1.55,1.55]:
		for z in [-1.05,1.05]:
			_cylinder(g,"Car wheel",Vector3(x,0.42,z),0.48,0.24,rubber,Vector3(90,0,0))
			_cylinder(g,"Wheel hub",Vector3(x,0.42,z*1.03),0.22,0.25,_mat("#9da5a0",0.34,0.65),Vector3(90,0,0))
	for z in [-0.72,0.72]:
		_box(g,"Head lamp",Vector3(2.42,0.8,z),Vector3(0.06,0.22,0.42),_mat("#f5e6bd",0.25))
		_box(g,"Tail lamp",Vector3(-2.42,0.85,z),Vector3(0.06,0.3,0.36),_mat("#a84435"))

func _add_npc(pos: Vector3, shirt_color: String, pants_color: String) -> Node3D:
	var g := _make_character(shirt_color,pants_color)
	g.position = pos
	world_root.add_child(g)
	var route := [
		pos,
		pos + Vector3(2.4,0,0.8),
		pos + Vector3(1.2,0,2.6),
		pos + Vector3(-1.8,0,1.5)
	]
	villagers.append({
		"actor": g,
		"route": route,
		"target": route[1],
		"speed": 0.65,
		"phase": randf_range(0.0,TAU)
	})
	return g

func _make_character(shirt_color: String, pants_color: String) -> Node3D:
	var g := Node3D.new()
	var skin := _mat("#c88f6b")
	var shirt := _mat(shirt_color)
	var pants := _mat(pants_color)
	var hair := _mat("#302a25")
	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.29
	torso_mesh.height = 1.0
	torso.mesh = torso_mesh
	torso.position = Vector3(0,1.15,0)
	torso.material_override = shirt
	g.add_child(torso)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.23
	head_mesh.height = 0.46
	head.mesh = head_mesh
	head.position = Vector3(0,1.92,0)
	head.material_override = skin
	g.add_child(head)
	_sphere(g,"Hair",Vector3(0,2.09,-0.035),0.23,hair)
	for x in [-0.16,0.16]:
		_cylinder(g,"Leg",Vector3(x,0.48,0),0.105,0.68,pants)
		_cylinder(g,"Shoe",Vector3(x,0.12,0.08),0.11,0.22,_mat("#302f2b"))
		_cylinder(g,"Arm",Vector3(x*2.3,1.18,0),0.075,0.72,skin,Vector3(0,0,12.0 if x < 0 else -12.0))
	return g

func _build_avatar() -> void:
	avatar = _make_character("#9d4434","#4a463d")
	avatar.name = "Player avatar"
	world_root.add_child(avatar)

func set_player_screen_position(screen_pos: Vector2) -> void:
	# Convert the existing 2D isometric simulation coordinates back to the village grid.
	var gx := screen_pos.x / 72.0 + screen_pos.y / 36.0
	var gy := -screen_pos.x / 72.0 + screen_pos.y / 36.0
	var target := Vector3(gx*GRID_SCALE,0,gy*GRID_SCALE)
	if is_instance_valid(avatar):
		avatar.position = avatar.position.lerp(target,0.24)
