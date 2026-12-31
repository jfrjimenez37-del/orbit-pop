extends Node
## Ads of the browser version. The page draws them over the game (see Web), so the ad network
## can change there without exporting the game again. The sound is muted meanwhile.

signal rewarded_done(granted: bool)
signal interstitial_done

var _open := false


func start() -> void:
	pass


func rewarded_ready() -> bool:
	return Web.on() and not _open


func interstitial_ready() -> bool:
	return rewarded_ready()


func show_rewarded() -> void:
	_show("recompensa", func(ok): rewarded_done.emit(ok))


func show_interstitial() -> void:
	_show("pausa", func(_ok): interstitial_done.emit())


func _show(kind: String, done: Callable) -> void:
	_open = true
	AudioServer.set_bus_mute(0, true)
	Web.page().anuncio(kind, Web.once(func(ok):
		_open = false
		AudioServer.set_bus_mute(0, false)
		done.call_deferred(bool(ok))))


func show_banner() -> void:
	var h := get_viewport().get_visible_rect().size.y
	Web.page().banda(MonetizationConfig.BANNER_HEIGHT / h)


func hide_banner() -> void:
	Web.page().banda(0)


func show_privacy() -> void:
	Web.page().abre("/privacidad/")
