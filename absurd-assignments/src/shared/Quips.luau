--!strict
-- Everything The Assessor says. All original lines.

local Quips = {}

Quips.Greetings = {
	"Welcome, hopefuls. I have prepared some assignments. Most of them are beneath me. All of them are beneath you.",
	"Ah. Fresh contestants. Pip, fetch the scrolls. And something to wipe the floor with afterwards.",
	"Today you will be assessed. Some of you will be assessed harshly. I have already decided which.",
	"Gather round. Not too close. Your enthusiasm is contagious and I do not wish to catch it.",
}

Quips.WinnerLines = {
	"%s, that was competent. Do not let it go to your head. There is not much room in there.",
	"%s wins. I am as surprised as you are. Possibly more.",
	"Top marks to %s. Pip, make a note. Then lose the note.",
	"%s has done the thing. Well done. Briefly.",
	"%s. Excellent. I would shake your hand but I have seen where it has been.",
}

Quips.LoserLines = {
	"And %s, in last place, gave it everything. Everything was not enough.",
	"%s. I have seen houseplants with more initiative.",
	"%s came last. History will not remember this. I will, though.",
	"Bless %s. Truly. Somebody has to.",
}

Quips.SoloLines = {
	"Only %s showed up. First place AND last place. A rare double.",
	"%s competed against nobody and still looked nervous. Fascinating.",
}

Quips.NobodyLines = {
	"Nobody managed it. Not one of you. I am going to have a little lie down.",
	"Zero results. Pip, cancel my dinner reservation. I have lost my appetite for humanity.",
}

-- Arbitrary bonus reasons for the Assessor's "whim".
Quips.WhimReasons = {
	"for the most confident walk",
	"for blinking at an acceptable rate",
	"because their avatar looks like it pays its taxes",
	"for not touching anything they shouldn't have. Probably",
	"for an attitude I found briefly tolerable",
	"because Pip likes them and I am feeling generous",
	"for the bravest choice of outfit",
	"for reasons I will take to my grave",
	"for running like nobody was watching. I was watching",
}

Quips.ChampionLines = {
	"%s is today's Champion of Absurdity. Wear the crown. Try not to be insufferable about it.",
	"The episode belongs to %s. I am contractually obliged to say congratulations. Congratulations.",
	"%s wins the whole thing. Pip, polish the crown. %s, do not polish your ego.",
}

function Quips.pick(list: { string }): string
	return list[math.random(1, #list)]
end

function Quips.format(list: { string }, name: string): string
	local line = Quips.pick(list)
	-- Some lines use the name twice; gsub handles any number of %s.
	return (string.gsub(line, "%%s", function()
		return name
	end))
end

return Quips
