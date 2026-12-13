extends RefCounted
# Room data for Rock 'n Brock.
# Every row is exactly 20 characters, every room 11 rows.
#
# Legend
#   #  wall             .  floor
#   P  player spawn     B  boulder spawn
#   E  guard (4 HP)     X  elite (12 HP)
#   K  key              D  locked door
#   C  chest (+1 HP)    W  cracked wall (3+ damage or a kick)
#   T  exit             (sealed until every enemy is dead)

const ROOMS := [
	{
		"name": "THE CELL",
		"hint": "Hold Q to grab. Walk into the rock with a dial to push it.",
		"map": [
			"####################",
			"#..................#",
			"#....##......##....#",
			"#....##..E...##....#",
			"#..P.##......##..T.#",
			"#....##......##....#",
			"#....##......##....#",
			"#..................#",
			"#.......B.......C..#",
			"#..................#",
			"####################",
		],
	},
	{
		"name": "THE CRACK",
		"hint": "A strong push (dial 3 or more) cracks the wall. A weak one will not.",
		"map": [
			"####################",
			"#..................#",
			"#..P...B...........#",
			"#....#########.....#",
			"#....#.......#.....#",
			"#....#...E...#..T..#",
			"#....#.......#.....#",
			"#....####W####.....#",
			"#..................#",
			"#..................#",
			"####################",
		],
	},
	{
		"name": "THE YARD",
		"hint": "The key unlocks the east door. The elite takes 12 damage.",
		"map": [
			"####################",
			"#.............#....#",
			"#.............#.T..#",
			"#....K........#....#",
			"#....##..##..##....#",
			"#....##.X.##..##...#",
			"#....##..##..##....#",
			"#.............#....#",
			"#..P...B......#....#",
			"#.............D....#",
			"####################",
		],
	},
	{
		"name": "THE GATE",
		"hint": "The dial goes to 11. It costs everything you have.",
		"map": [
			"####################",
			"#..................#",
			"#...####....####...#",
			"#...#E.......E#....#",
			"#...#....X....#..T.#",
			"#...#.........#....#",
			"#...####..####.....#",
			"#..................#",
			"#..P......B........#",
			"#........C.........#",
			"####################",
		],
	},
]
