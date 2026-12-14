extends RefCounted
## The empty preference follows the OS each time the game starts.
const NAMES={
	"en":"English", "de":"Deutsch", "fr":"Français", "es":"Español",
	"it":"Italiano", "pt":"Português (Brasil)", "ru":"Русский",
	"zh":"简体中文", "ja":"日本語", "ko":"한국어"
}
var preference=""
var active="en"

static func resolve(locale:String) -> String:
	var language=locale.replace("-","_").get_slice("_",0).to_lower()
	return language if NAMES.has(language) else "en"

func setup(saved):
	# A fresh editor import generates these resources from the CSV.
	for code in NAMES:
		var catalog=load("res://i18n/game.%s.translation"%code)
		TranslationServer.add_translation(catalog)
	select(saved)

func select(code):
	preference=code if code is String and NAMES.has(code) else ""
	active=resolve(OS.get_locale()) if preference.is_empty() else preference
	TranslationServer.set_locale(active)
