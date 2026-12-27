--!strict
-- Words shown to players by this stream. Key without the stream name -> English text.
return {
	full = "This side is full. Try the other side or another spot.",
	searching = "You are in Quick Match. Cancel it first.",
	closed = "This mode is closed right now. Try another one.",
	duelparty = "1v1 is one against one. Leave your party, or fight each other on a 1v1 pad.",
	toobig = "Your party is too big. This mode takes up to {max} together.",
	busy = "{name} is busy. Try again when they are free.",
	paused = "You left three battles early. Quick Match opens again in {minutes} min.",
	partypaused = "{name} left three battles early. Quick Match opens for them in {minutes} min.",
	spotWait = "{got} in! {name} can start", spotStarts = "{got} in! Starts in {n}",
	youStart = "You were here first. Start now, or wait for more.", waitStart = "Waiting for {name} to start",
	start = "START NOW", startAlone = "PLAY WITH TRAINEES",
	why_player = "Search cancelled.",
	why_party = "Your party changed. Press Play to search again.",
	why_travel = "The battle could not start. Please try again.",
	friendHere = "Your friend is in a battle. Meet them here when it ends.", 
	friendAway = "Battles start here. If your friend is in a battle, join them again when it ends.",
	trainee = "Trainee",
	quick = "Quick Match",
} :: { [string]: string }
