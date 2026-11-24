-- Multiple-choice quizzes. Most correct answers wins; ties go to whoever submitted first.
return {
	{
		id = "quiz_house_tour",
		title = "House Tour",
		kind = "Quiz",
		place = "front_hall",
		duration = 120,
		front = "Answer five questions about this house. You may walk around and look.\n\nMost correct answers wins. Ties go to whoever submits first. You can only submit once.",
		params = {
			questions = {
				{ q = "What color is the front door?", options = { "Red", "Brown wood", "Blue", "Yellow" }, answer = 2 },
				{ q = "What animal is on the weathervane above the garage?", options = { "Horse", "Eagle", "Rooster", "Fish" }, answer = 3 },
				{ q = "How many dormers are on the front of the main roof?", fact = "dormers" },
				{ q = "What color is the vintage truck in the garage?", options = { "Teal", "Red", "Black", "White" }, answer = 1 },
				{ q = "How many chairs are around the dining table?", fact = "dining_chairs" },
			},
		},
	},
	{
		id = "quiz_garden_tour",
		title = "Garden Tour",
		kind = "Quiz",
		place = "back_patio",
		duration = 120,
		front = "Answer five questions about the garden. You may walk around and look.\n\nMost correct answers wins. One submission only.",
		params = {
			questions = {
				{ q = "What color is the birdhouse?", options = { "Red", "Blue", "White", "Green" }, answer = 2 },
				{ q = "What is the scarecrow wearing on its head?", options = { "A bucket", "A straw hat", "A baseball cap", "Nothing" }, answer = 2 },
				{ q = "How many raised beds are in the vegetable garden?", fact = "raised_beds" },
				{ q = "What is hanging from the big oak behind the house?", options = { "A hammock", "A bird feeder", "A tire swing", "A lantern" }, answer = 3 },
				{ q = "What color is the shed door?", options = { "Red", "Green", "Grey", "Blue" }, answer = 1 },
			},
		},
	},
	{
		id = "quiz_americana",
		title = "All-American Quiz",
		kind = "Quiz",
		place = "study",
		duration = 90,
		front = "Answer five questions about the United States.\n\nMost correct answers wins. One submission only.",
		params = {
			questions = {
				{ q = "How many stars are on the U.S. flag?", options = { "48", "50", "52", "13" }, answer = 2 },
				{ q = "Which is the largest U.S. state by area?", options = { "Texas", "California", "Alaska", "Montana" }, answer = 3 },
				{ q = "Which ocean is on the East Coast?", options = { "Pacific", "Arctic", "Indian", "Atlantic" }, answer = 4 },
				{ q = "What is the capital of the United States?", options = { "New York City", "Washington, D.C.", "Philadelphia", "Boston" }, answer = 2 },
				{ q = "How many original colonies were there?", options = { "10", "12", "13", "15" }, answer = 3 },
			},
		},
	},
	{
		id = "quiz_pip_facts",
		title = "Getting to Know Pip",
		kind = "Quiz",
		place = "attic",
		duration = 90,
		front = "Answer five questions about Pip.\n\nMost correct answers wins. One submission only.",
		back = "PIP FACT SHEET\nAge: 3. Batteries: 2 (AA). Favorite color: teal.\nFear: vacuum cleaners. Bakery name: Bytes.",
		params = {
			questions = {
				{ q = "How old is Pip?", options = { "1", "3", "7", "300" }, answer = 2 },
				{ q = "How many batteries does Pip run on?", options = { "1", "2", "4", "None, Pip runs on hope" }, answer = 2 },
				{ q = "What is Pip's favorite color?", options = { "Red", "Teal", "Gold", "Beige" }, answer = 2 },
				{ q = "What is Pip afraid of?", options = { "Ducks", "The dark", "Vacuum cleaners", "The Taskman" }, answer = 3 },
				{ q = "What would Pip call a bakery?", options = { "Bytes", "Crumbs", "Pip's Pies", "Robo-Rolls" }, answer = 1 },
			},
		},
	},
	{
		id = "quiz_taskman_facts",
		title = "Who Is the Taskman?",
		kind = "Quiz",
		place = "living_room",
		duration = 100,
		front = "Answer four questions about the Taskman.\n\nMost correct answers wins. One submission only.",
		hidden = { spot = "under_study_desk", text = "THE TASKMAN, CONFIDENTIAL\nTruck: Doris. Tie: a red bow tie. Hair: silver. Favorite word: 'charming'.", effect = { type = "info" } },
		params = {
			questions = {
				{ q = "What is the name of the Taskman's truck?", options = { "Betty", "Doris", "Big Red", "Lightning" }, answer = 2 },
				{ q = "What does the Taskman wear round his neck?", options = { "A red bow tie", "A gold chain", "A scarf", "A whistle" }, answer = 1 },
				{ q = "What color is the Taskman's hair?", options = { "Black", "Silver", "Ginger", "He's bald" }, answer = 2 },
				{ q = "What is the Taskman's favorite word?", options = { "Splendid", "Charming", "Adequate", "Yeehaw" }, answer = 2 },
			},
		},
	},
	{
		id = "quiz_count_it",
		title = "Count Everything",
		kind = "Quiz",
		place = "front_lawn",
		duration = 150,
		front = "Answer four counting questions about the front of the property. Go and count.\n\nMost correct answers wins. One submission only.",
		params = {
			questions = {
				{ q = "How many lamp posts are along the front fence and drive?", fact = "lamp_posts" },
				{ q = "How many columns hold up the front porch roof?", fact = "porch_columns" },
				{ q = "How many brick steps lead up to the front porch?", fact = "porch_steps" },
				{ q = "How many black shutters are on the front of the main house?", fact = "shutters" },
			},
		},
	},
	{
		id = "quiz_kitchen",
		title = "Kitchen Confidential",
		kind = "Quiz",
		place = "kitchen",
		duration = 90,
		front = "Answer four questions about this kitchen.\n\nMost correct answers wins. One submission only.",
		params = {
			questions = {
				{ q = "What pattern is the kitchen floor?", options = { "Stripes", "Checkerboard", "Plain wood", "Hexagons" }, answer = 2 },
				{ q = "How many pendant lights hang over the island?", options = { "1", "2", "3", "4" }, answer = 3 },
				{ q = "What is on the island?", options = { "A cake", "A fruit bowl", "A toaster", "A cat" }, answer = 2 },
				{ q = "How many chairs are round the little breakfast table?", options = { "2", "3", "4", "6" }, answer = 3 },
			},
		},
	},
	{
		id = "quiz_garage",
		title = "Garage Sale",
		kind = "Quiz",
		place = "garage",
		duration = 90,
		front = "Answer four questions about the garage.\n\nMost correct answers wins. One submission only.",
		hidden = { spot = "garage_toolbox", text = "Finding this note earns 1 bonus point. Also: the toolbox is red.", effect = { type = "bonus", amount = 1 } },
		params = {
			questions = {
				{ q = "What color is the rolling toolbox?", options = { "Black", "Red", "Blue", "Silver" }, answer = 2 },
				{ q = "What is on top of the garage roof?", options = { "A satellite dish", "A cupola with a weathervane", "Solar panels", "A flagpole" }, answer = 2 },
				{ q = "What kind of mower is in the garage?", options = { "A ride-on mower", "A push mower", "A robot mower", "A goat" }, answer = 2 },
				{ q = "How many big doors does the garage have at the front?", options = { "1", "2", "3", "4" }, answer = 2 },
			},
		},
	},
}
