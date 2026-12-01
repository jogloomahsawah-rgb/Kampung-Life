extends RefCounted
class_name KLFirebaseConfig

# Firebase Web API key from the supplied FTTR City config.js.
# This is a public client key, not a service-account credential.
const API_KEY := "AIzaSyDphf7cMy_Qlbjfr3kzmWtvhq13vvzwKUw"
const PROJECT_ID := "city-fucktherules"
const AUTH_DOMAIN := "city-fucktherules.firebaseapp.com"
const FIRESTORE_BASE := "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents" % PROJECT_ID
const AUTH_BASE := "https://identitytoolkit.googleapis.com/v1"
const TOKEN_BASE := "https://securetoken.googleapis.com/v1"
const WORKER_BASE := "" # Optional: set your trusted Cloudflare Worker URL for leaderboard writes.
