extends CanvasLayer

#Create a signal to allow going back to the previous page
signal back_requested

func _on_back_button_pressed() -> void:
	back_requested.emit()
