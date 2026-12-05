extends Node

signal dialogue_started(lines: Array)

func show_dialogue(lines: Array):
	dialogue_started.emit(lines)
