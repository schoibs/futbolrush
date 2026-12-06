# FutbolRush

FutbolRush is a small portrait-oriented 2D football shooting game. You control a footballer near the bottom of the pitch, dodge defenders coming from above and score by shooting into the top-center goal.

<a href="docs/start-screen.png"><img src="docs/start-screen.png" width="156" alt="FutbolRush title screen"></a>
<a href="docs/settings-screen.png"><img src="docs/settings-screen.png" width="156" alt="FutbolRush settings screen"></a>
<a href="docs/shot-in-flight.png"><img src="docs/shot-in-flight.png" width="156" alt="A shot in flight with defenders on the pitch"></a>
<a href="docs/goal-streak.png"><img src="docs/goal-streak.png" width="156" alt="Goal celebration showing streak, time, and range bonuses"></a>
<a href="docs/game-over.png"><img src="docs/game-over.png" width="156" alt="Game over screen showing the final score and best score"></a>

## Run

1. Open this folder in Godot.

## Controls

- `W`, `A`, `S`, `D`: move
- Space: shoot
- Click `Play` or `Restart` from the game menus

## Gameplay

- Avoid the defenders. Colliding with a defender ends the game. 
- The defenders get faster and appear more often as you survive. Different type of defenders join the game as the game progresses.
- The goal moves from side to side and speeds up at 20 and 60 seconds. Your aim sweeps back and forth.
- The ball can bounce off goalposts and defenders, and bank off either sideline once per shot. A second sideline exit ends the shot. You can shoot again once the ball scores, goes out, or reaches the 2-second flight limit. A timeout counts as a miss.
- Score consecutive goals to build a streak: your first goal is worth 1 streak point, and each consecutive goal adds another. A miss resets the streak.
- Goals also earn bonus points for surviving longer and shooting from farther away. The time bonus increases by 1 point for every 15 seconds survived when you shoot; longer shots can earn up to 3 range points.
- A goal earns 2 extra points if the shot bounced off a sideline or defender.
- The first miss is free. Starting with the second consecutive miss, each miss costs 1 point, or 2 points if you took the shot at 60 seconds or later.
- Your best score is saved locally.
