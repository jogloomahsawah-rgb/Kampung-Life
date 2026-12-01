# KAMPUNG LIFE
**Build Your Life. Create Your Story.**

Godot 4 / GDScript project. Android-first isometric life and business simulation.

## Firebase integration
Uses the existing Firebase project discovered in the supplied FTTR City `config.js`:
- Project ID: `city-fucktherules`
- Firebase Authentication: Email/Password
- Firestore collections reserved for this game: `kampungLifeUsers`, `kampungLifeSaves`, `kampungLifeLeaderboard`

Before testing login:
1. Open Firebase Console for `city-fucktherules`.
2. Enable Authentication > Sign-in method > Email/Password.
3. Confirm Cloud Firestore is enabled.
4. Merge `docs/firestore-rules-merge.txt` into the existing rules. Do not replace the FTTR City rules file wholesale.
5. Open the project in Godot 4 and run `scenes/main.tscn`.

## Controls
- WASD / arrow keys to move in the desktop editor.
- Use the on-screen action buttons to work, apply for jobs, buy stock, build a warung, rest and save.
- Mobile touch joystick is a known remaining task in this build.

## Upload through existing Termux Git configuration
From the extracted project folder:
```bash
cd ~/kampung-life
git status
git add .
git commit -m "Build KAMPUNG LIFE playable systems"
git push
```
If you are uploading to a new GitHub repository and it has already been created/connected:
```bash
git remote -v
git push -u origin main
```
Do not overwrite or push into the FTTR City repository. Use a separate repository named `kampung-life`.

## Important
This build is a development foundation and not a finished full-scale game. See `docs/DEVELOPMENT_STATUS.md`.
