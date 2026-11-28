-- Live tasks: the episode's final task, played on the studio stage in front
-- of the Taskman, Pip and the audience. One is picked at random each episode.
-- (Not part of TaskList: these never appear as field tasks.)
return {
	{
		id = "live_count_sixty",
		title = "Live: Silent Minute",
		kind = "Timing",
		place = "studio",
		duration = 90,
		front = "LIVE TASK.\n\nPress the button on your screen when you think exactly 60 seconds have passed since the whistle.\n\nNo clocks, no counting out loud. Closest to 60 seconds wins.",
		params = { target = 60, trigger = "button", buttonLabel = "NOW!" },
	},
	{
		id = "live_count_random",
		title = "Live: Hold Your Nerve",
		kind = "Timing",
		place = "studio",
		duration = 70,
		front = "LIVE TASK.\n\nPress the button when exactly {T} seconds have passed since the whistle.\n\nThe audience may try to put you off. Closest wins.",
		params = { range = { 25, 45 }, trigger = "button", buttonLabel = "NOW!" },
	},
	{
		id = "live_jar_sweets",
		title = "Live: The Sweet Jar",
		kind = "Guess",
		place = "studio",
		duration = 45,
		front = "LIVE TASK.\n\nHow many sweets are in the jar beside the card table?\n\nType your guess. Closest guess wins.",
		params = { spawn = { prop = "jellybean", min = 25, max = 70, container = "jar" }, prompt = "How many sweets?" },
	},
	{
		id = "live_episode_quiz",
		title = "Live: Were You Paying Attention?",
		kind = "Quiz",
		place = "studio",
		duration = 60,
		front = "LIVE TASK.\n\nFive questions about the house and studio. You can't leave the stage.\n\nMost correct answers wins. Ties go to whoever submits first.",
		params = {
			questions = {
				{ q = "What color is the studio barn?", options = { "Red", "Blue", "White", "Green" }, answer = 1 },
				{ q = "What does Pip carry around?", options = { "A clipboard", "A trumpet", "A goose", "An umbrella" }, answer = 1 },
				{ q = "What does the Taskman sit on?", options = { "A beanbag", "A throne", "A stool", "A hay bale" }, answer = 2 },
				{ q = "What is the weathervane animal above the garage?", options = { "Horse", "Rooster", "Whale", "Fox" }, answer = 2 },
				{ q = "What color is the front door of the house?", options = { "Red", "Brown wood", "Black", "Yellow" }, answer = 2 },
			},
		},
	},
	{
		id = "live_one_word",
		title = "Live: The Taskman in One Word",
		kind = "Write",
		place = "studio",
		duration = 45,
		front = "LIVE TASK.\n\nDescribe the Taskman in one word.\n\nMost flattering, cleverest or funniest word wins. The Taskman decides.",
		params = { maxLength = 30, placeholder = "One word..." },
	},
	{
		id = "live_slogan",
		title = "Live: A New Slogan",
		kind = "Write",
		place = "studio",
		duration = 60,
		front = "LIVE TASK.\n\nWrite a new slogan for Taskgames.\n\nBest slogan wins.",
		params = { maxLength = 80, placeholder = "Taskgames: ..." },
	},
}
