extends RefCounted
## Contract for interrogation providers. Returns a reply and an optional stable clue ID.
## The question, case and transcript are local data in 0.1.0.
## A future asynchronous provider can expose the same result through a signal.

func answer(_question: String, _case_data: Dictionary, _transcript: Array) -> Dictionary:
	return {"reply": "", "clue": ""}
