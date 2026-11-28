# FutbolRush

FutbolRush is a small portrait-oriented 2D football shooting game. You control a footballer near the bottom of the pitch, dodge defenders coming from above and score by shooting into the top-center goal.

## Run

1. Open this folder in Godot.

## Controls

- `W`, `A`, `S`, `D`: move
- Space: shoot
- Click `Play` or `Restart` from the game menus

## Notes

- Each goal adds points for the streak, time survived, and shot distance.
- The streak starts at 1 point and increases by 1 for each consecutive goal. A miss resets it to 1.
- The time bonus adds 1 point for every 15 seconds survived when you shoot.
- The range bonus adds 1, 2, or 3 points at straight-line distances of 700, 850, and 1,000 game units from kick to goal entry.
- Best score is saved locally with Godot's `user://` storage.
