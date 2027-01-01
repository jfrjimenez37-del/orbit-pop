class_name Web
## Bridge to the web page that hosts the browser version (tintaislena.pages.dev/orbit-pop).
## The page defines `window.OrbitWeb` (see orbit-pop/index.html in the tintaislena-web repo):
##   tienda()               "prueba" (test purchases) | "app" (bought in the Android app)
##   anuncio(kind, cb)      full-screen ad, kind "recompensa" | "pausa"; cb(true) = watched to the end
##   banda(share)           small banner covering `share` (0..1) of the screen height, 0 = hidden
##   origen() address of this site, escribe(title, text, max, cb) asks for a line of text,
##   pase() code in the address (?t=) to go on with the game of another device
##   pais() the country of the player ("DO"), "" if the browser does not say it
##   cuenta(id, key) the Shared player, for the page's own use
##   comparte(text, png64, cb), pega(cb), abre(url), reto() (duel code in the address), musica(group)
## Off the web everything here answers "no".

static var _page: JavaScriptObject
static var _keep: Array = []   # callbacks must stay referenced while JS holds them


static func on() -> bool:
	return OS.has_feature("web") and page() != null


static func page() -> JavaScriptObject:
	if _page == null and OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("OrbitWeb")
	return _page


## A JS callback that calls `f` once with its first argument.
static func once(f: Callable) -> JavaScriptObject:
	var box: Array = []
	var cb := JavaScriptBridge.create_callback(func(args: Array):
		_keep.erase(box[0])
		f.call(args[0] if args.size() > 0 else null))
	box.append(cb)
	_keep.append(cb)
	return cb


## Fills the page with whole pixels: the page makes the canvas an exact multiple (k) of the pixel
## size, so the viewport is canvas / k and no black border is left (phones on the web come in any size).
static func fit(win: Window) -> void:
	if not on():
		return
	var f := func():
		var s := win.size
		var k := maxi(1, mini(s.x / 180, s.y / 320))
		var want := Vector2i(ceili(s.x / float(k)), ceili(s.y / float(k)))
		if win.content_scale_size != want:
			win.content_scale_size = want
	f.call()
	if not win.has_meta("web_fit"):
		win.set_meta("web_fit", true)
		win.size_changed.connect(f)
