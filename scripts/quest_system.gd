extends Node
class_name KLQuestSystem

signal quest_updated

var state: KLGameState

var quests := [
	{"id":"work_once","title":"Mulai Bekerja","description":"Selesaikan satu shift pekerjaan.","target":1,"progress":0,"reward":25000,"done":false},
	{"id":"visit_market","title":"Belanja di Pasar","description":"Beli barang dari pasar desa.","target":1,"progress":0,"reward":10000,"done":false},
	{"id":"save_money","title":"Mulai Menabung","description":"Miliki saldo bank minimal Rp50.000.","target":50000,"progress":0,"reward":15000,"done":false}
]

func setup(player_state: KLGameState) -> void:
	state = player_state
	var saved: Array = state.world_flags.get("quests", [])
	if not saved.is_empty():
		quests = saved

func progress(id: String, amount: int = 1) -> void:
	for q in quests:
		if q.id == id and not q.done:
			q.progress = mini(int(q.target), int(q.progress) + amount)
			if q.progress >= q.target:
				q.done = true
				state.cash += int(q.reward)
				state.add_xp(25)
				state.toast.emit("Misi selesai: %s. Hadiah Rp%d." % [q.title, q.reward])
			state.world_flags["quests"] = quests
			state.save_local()
			quest_updated.emit()
			return

func refresh_daily() -> void:
	for q in quests:
		q.progress = 0
		q.done = false
	state.world_flags["quests"] = quests
	state.save_local()
	quest_updated.emit()
