extends Node
class_name KLLeaderboardService

# Firestore client rules deliberately deny direct leaderboard writes.
# Publish verified scores through a Cloudflare Worker using Firebase Admin SDK.
func leaderboard_endpoint_ready() -> bool:
	return not KLFirebaseConfig.WORKER_BASE.is_empty()

func submit_score_hint(state: KLGameState) -> Dictionary:
	return {
		"uid": state.uid,
		"playerName": state.player_name,
		"level": state.level,
		"netWorth": state.cash + state.bank,
		"reputation": state.reputation
	}
