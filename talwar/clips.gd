class_name Clips
## Animation clips for people and horses, loaded once and shared.

const LOOPS := ["idle", "jog", "walk", "back", "left", "right", "win", "ride", "trot", "run", "sprint",
	"idle-a", "idle-foldarms", "idle-talking", "idle-subtle", "idle-listening", "sit-ground-idle", "sitting-talking", "walk-relaxed", "walk-female", "walk-formal", "walk-carry", "walk-large", "hammering", "fixing-kneeling", "pray", "farm-harvest", "farm-watering", "farm-plantseed", "drumming", "singing", "dance-reach-hip", "dance-simple", "shovel-dig", "sleeping", "chop-wood", "run-female", "greeting"]
const FIGHT := {
	idle = "one-hand-weapon-idle", jog = "jog", walk = "walk", back = "walk-backwards", left = "strafe-left", right = "strafe-right", sprint = "sprint",
	hit0 = "hit-chest", hit1 = "hit-head", die0 = "death-b", die1 = "death-c", die2 = "death-d", win = "victory", ride = "mount-idle",
}
const HORSE := {idle = "a_idle", walk = "a_walk", trot = "a_trot", run = "a_run", rear = "a_rear", die = "a_death"}
static var fight: AnimationLibrary
static var horse: AnimationLibrary
static var town: AnimationLibrary


static func one(path: String, key: String, sk_path: String, hip: String, fingers := true) -> Animation:
	var scene: Node = load(path).instantiate()
	var ap: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var a: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(true)
	for i in range(a.get_track_count() - 1, -1, -1):
		var bone := String(a.track_get_path(i).get_concatenated_subnames())
		var place := a.track_get_type(i) == Animation.TYPE_POSITION_3D
		if bone == "head" and hip == "pelvis":
			bone = "Head"
		if not fingers and bone.get_slice("_", 0) in ["thumb", "index", "middle", "ring", "pinky"]:      # Grip closes the hands
			a.remove_track(i)
		elif (bone.contains("leaf") and hip == "pelvis") or a.track_get_type(i) == Animation.TYPE_SCALE_3D or (place and bone != hip):
			a.remove_track(i)
		else:
			a.track_set_path(i, NodePath(sk_path + ":" + bone))
	a.loop_mode = Animation.LOOP_LINEAR if key in LOOPS else Animation.LOOP_NONE
	scene.free()
	return a


static func fighting(sk_path: String) -> AnimationLibrary:
	if fight == null:
		fight = AnimationLibrary.new()
		for key: String in FIGHT:
			fight.add_animation(key, one("res://assets/anims/%s.glb" % FIGHT[key], key, sk_path, "pelvis", false))
	return fight


static func horses(sk_path: String) -> AnimationLibrary:
	if horse == null:
		horse = AnimationLibrary.new()
		for key: String in HORSE:
			horse.add_animation(key, one("res://assets/horse/%s.glb" % HORSE[key], key, sk_path, "hips"))
	return horse


## Everyday clips, added as somebody needs them.
static func daily(sk_path: String, key: String) -> AnimationLibrary:
	if town == null:
		town = AnimationLibrary.new()
	if not town.has_animation(key):
		if ResourceLoader.exists("res://assets/anims/%s.res" % key):       # poses made by tools/bake_crowd.gd
			var a: Animation = load("res://assets/anims/%s.res" % key).duplicate(true)
			for i in a.get_track_count():
				a.track_set_path(i, NodePath(sk_path + ":" + a.track_get_path(i).get_concatenated_subnames()))
			town.add_animation(key, a)
		else:
			town.add_animation(key, one("res://assets/anims/%s.glb" % key, key, sk_path, "pelvis"))
	return town
