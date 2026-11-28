--!strict
-- Everything the AI Taskman says. All original lines.

local Quips = {}

Quips.Greetings = {
	"Welcome to my house. Wipe your feet. Not on the dog. I don't have a dog. Wipe them anyway.",
	"Contestants. You've come a long way to disappoint me. Let's not waste the trip.",
	"Pip has prepared the tasks. I have prepared my face for disappointment. Let's begin.",
	"Good evening, America. And good evening to whatever these people are.",
	"Five tasks. One crown. Zero chance most of you deserve it.",
}

Quips.WinnerLines = {
	"%s wins that one. I'm as stunned as you are.",
	"Five points to %s. Don't let it go to your head. There isn't much room up there.",
	"%s, that was competent. I'm almost proud. Almost.",
	"Top marks, %s. Pip, frame that. Then hide the frame.",
	"%s did the thing, and did it well. Write that down, it won't happen again.",
}

Quips.LoserLines = {
	"And %s, bless your heart. You tried. I watched you try.",
	"%s, I've seen lawn ornaments with more hustle.",
	"%s came last. Somebody had to. Thank you for your service.",
	"%s, that was a choice. A bad one. But a choice.",
}

Quips.SoloLines = {
	"Only %s competed, so %s wins. Nobody clap.",
	"%s beat absolutely nobody. Still counts. Barely.",
}

Quips.NobodyLines = {
	"Nobody managed it. Not one of you. I'm going to go sit in my truck for a while.",
	"Zero. Zilch. Nada. Pip, cancel the parade.",
}

Quips.JudgedLines = {
	"I've looked at all of them. I've looked away from some of them.",
	"Art is subjective. My opinion is not.",
	"Some of these made me laugh. Some made me worry. Here are the points.",
}

Quips.TapeLines = {
	"Roll the tape for %s. Pip, the popcorn.",
	"Let's watch %s. I've already seen it. I've seen things.",
	"%s. The footage doesn't lie. Unlike some of you.",
	"Here comes %s. Brace yourselves.",
}

Quips.ChampionLines = {
	"%s is tonight's Taskgames champion. Wear the crown. Try not to be insufferable.",
	"The episode goes to %s. I'm contractually obliged to say well done. Well done.",
	"%s wins the whole thing. Pip, polish the crown. %s, polish nothing. You're done.",
}

function Quips.pick(list: { string }): string
	return list[math.random(1, #list)]
end

function Quips.format(list: { string }, name: string): string
	local line = Quips.pick(list)
	return (string.gsub(line, "%%s", function()
		return name
	end))
end

return Quips
