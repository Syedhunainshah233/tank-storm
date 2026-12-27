extends CanvasLayer
## ADS (autoload). Google AdMob, "AdMob" plugin (Poing Studios) ke zariye.
##
##   PEHLI DAFA game khuli .. koi ad nahi, pehli mission khatam hone tak
##   App khulna ............. app open          (Ads.app_open)
##   Match shuru ............ KOI AD NAHI (Google Play: level ke shuru mein full screen ad mana hai)
##   Mission complete / fail  interstitial, phir nateeje par "DOUBLE REWARD" (Ads.double)
##   Revive, +1 rocket, +1 diamond, +100 coins ... rewarded (Ads.rewarded)
##   Home ................... banner            Shop ... native
##   JANG KE ANDAR KOI AD NAHI (in_battle = true)
##
## Ad tayyar na ho to "LOADING AD..." dikha kar chand second intezar hota hai. Phir bhi Google ke paas
## koi ad na ho to game chalti rehti hai (warna khiladi hamesha ke liye atak jaye).
##
## Asli ads sirf Android app mein chalte hain. PC par un ki jagah chhota sa "TEST AD" aata hai.

const IDS := {
	"open": "ca-app-pub-7604050653942088/1127785656",
	"banner": "ca-app-pub-7604050653942088/9476039807",
	"bonus": "ca-app-pub-7604050653942088/2249295636",
	"rewarded": "ca-app-pub-7604050653942088/3347268230",
	"native": "ca-app-pub-7604050653942088/6849876464",
	"interstitial": "ca-app-pub-7604050653942088/6658304772",
}
## Google ke apne namoona ads: sirf emulator wali test APK mein
const SAMPLE_IDS := {
	"open": "ca-app-pub-3940256099942544/9257395921",
	"banner": "ca-app-pub-3940256099942544/6300978111",
	"bonus": "ca-app-pub-3940256099942544/5354046379",
	"rewarded": "ca-app-pub-3940256099942544/5224354917",
	"native": "ca-app-pub-3940256099942544/2247696110",
	"interstitial": "ca-app-pub-3940256099942544/1033173712",
}
const MAX_AGE := 3000.0              # itne second purana ad dobara load
const TEST_SECONDS := 3.0

signal _closed
signal ready_changed

var in_battle := false
var showing := false
var live := false                    # plugin maujood hai (Android)
var _started := false
var _up := false                     # AdMob tayyar hai. Is se pehle ek bhi ad mangi to Google ka hissa poori game band kar deta hai
var _ads := {}                       # kind -> ad
var _born := {}                      # kind -> kab load hua
var _loading := {}
var _again := {}                     # kind -> is se pehle dobara mat mango
var _ids: Dictionary = IDS
var _cover: ColorRect
var _wait := {}                      # kind -> fail hone par kitni der baad dobara
var _earned := false
var _banner: AdView
var _banner_on := false
var _native: NativeOverlayAd
var _native_on := false
var _native_ready := false
var _away := 0.0
var _last_full := -999.0
var _count := 0                      # kitne ads dikhaye


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("emulator_test"):
		_ids = SAMPLE_IDS
	live = Engine.has_singleton("PoingGodotAdMob") or OS.has_environment("MOCK_ADS")
	_hook.call_deferred()


## Net on ho to ads zaroor: net milte hi (game khulte waqt ya beech mein) ads shuru aur tayyar
func _hook() -> void:
	Net.back_online.connect(func() -> void:
		if _started: reload()
		else: start())
	if Net.online:
		start()


func now() -> float:
	return Time.get_ticks_msec() / 1000.0


# ------------------------------------------------------------- SHURU: ijazat (GDPR), phir AdMob
func start() -> void:
	if _started:
		return
	_started = true
	if not live:
		return
	var info := UserMessagingPlatform.consent_information
	info.update(ConsentRequestParameters.new(), func() -> void:
		if info.get_is_consent_form_available() and info.get_consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
			while in_battle:                  # pehli jang ke beech ijazat ka form na khule
				await get_tree().process_frame
			UserMessagingPlatform.load_consent_form(func(form: ConsentForm) -> void:
				form.show(func(_e: FormError) -> void: _init_ads()), func(_e: FormError) -> void: _init_ads())
		else:
			_init_ads(), func(_e: FormError) -> void: _init_ads())


func _init_ads() -> void:
	var conf := RequestConfiguration.new()
	conf.max_ad_content_rating = RequestConfiguration.MAX_AD_CONTENT_RATING_PG
	MobileAds.set_request_configuration(conf)
	var done := OnInitializationCompleteListener.new()
	done.on_initialization_complete = func(_s: InitializationStatus) -> void:
		_up = true
		for kind: String in ["open", "interstitial", "rewarded", "bonus"]:
			_load(kind)
		if _banner_on:
			banner(true)
		if _native_on:
			native(true)
	MobileAds.initialize(done)


## Settings > Ad choices: yeh button dikhana hai?
func has_choices() -> bool:
	return live and UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() == ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


func show_choices() -> void:
	if live:
		UserMessagingPlatform.show_privacy_options_form()


# ------------------------------------------------------------- LOAD
func _load(kind: String) -> void:
	if not live or not _up or _loading.get(kind, false) or _ads.has(kind) or now() < _again.get(kind, 0.0):
		return
	_loading[kind] = true
	var good := func(ad: Variant) -> void:
		_loading[kind] = false
		_wait[kind] = 0.0
		_ads[kind] = ad
		_born[kind] = now()
		ready_changed.emit()
	var bad := func(_e: LoadAdError) -> void:
		_loading[kind] = false
		_again[kind] = now() + 2.0
		_wait[kind] = clampf(_wait.get(kind, 0.0) * 2.0, 15.0, 240.0)       # 15, 30, 60 ... second baad dobara
		get_tree().create_timer(_wait[kind]).timeout.connect(_load.bind(kind))
	var ask := AdRequest.new()
	match kind:
		"open":
			var c := AppOpenAdLoadCallback.new()
			c.on_ad_loaded = good
			c.on_ad_failed_to_load = bad
			AppOpenAdLoader.new().load(_ids.open, ask, c)
		"interstitial":
			var c := InterstitialAdLoadCallback.new()
			c.on_ad_loaded = good
			c.on_ad_failed_to_load = bad
			InterstitialAdLoader.new().load(_ids.interstitial, ask, c)
		"rewarded":
			var c := RewardedAdLoadCallback.new()
			c.on_ad_loaded = good
			c.on_ad_failed_to_load = bad
			RewardedAdLoader.new().load(_ids.rewarded, ask, c)
		"bonus":
			var c := RewardedInterstitialAdLoadCallback.new()
			c.on_ad_loaded = good
			c.on_ad_failed_to_load = bad
			RewardedInterstitialAdLoader.new().load(_ids.bonus, ask, c)


## Net wapas aaya: jo ads nahi hain woh foran mango, banner bhi
func reload() -> void:
	if not live or not _up:
		return
	for kind: String in ["open", "interstitial", "rewarded", "bonus"]:
		_again[kind] = 0.0
		_load(kind)
	if _banner_on and not showing:
		if _banner:
			_banner.load_ad(AdRequest.new())
		else:
			banner(true)


## Ad tayyar hone ka intezar (parda dikha kar). true = tayyar
func _ready_soon(kind: String, patience: float) -> bool:
	if showing or in_battle:
		return false
	if is_ready(kind):
		return true
	if not Net.online:                    # net band: intezar ka faida nahi
		return false
	_again[kind] = 0.0
	_curtain(true)
	var until := now() + patience
	while now() < until and not is_ready(kind):
		await get_tree().process_frame
	_curtain(false)
	return is_ready(kind)


func _curtain(on: bool) -> void:
	if not on:
		if is_instance_valid(_cover):
			_cover.queue_free()
		_cover = null
		return
	_cover = ColorRect.new()
	_cover.color = Color(0.02, 0.03, 0.03, 0.8)
	add_child(_cover)
	UI.full(_cover)
	var t := UI.center(UI.label("LOADING AD...", 40, UI.YELLOW))
	UI.place(_cover, t, Vector2(-300, -40), Vector2(600, 60), 0.5, 0.5)
	var tw := t.create_tween().set_loops()
	tw.tween_property(t, "modulate:a", 0.35, 0.5)
	tw.tween_property(t, "modulate:a", 1.0, 0.5)


func is_ready(kind: String) -> bool:
	if not live:
		return Net.online
	if not _ads.has(kind):
		_load(kind)
		return false
	if now() - _born[kind] > MAX_AGE:
		_ads[kind].destroy()
		_ads.erase(kind)
		_load(kind)
		return false
	return true


# ------------------------------------------------------------- DIKHANA
## Poori screen ka ad. true = inaam mila (rewarded) ya ad chala (interstitial)
func _show(kind: String) -> bool:
	if showing or in_battle or not is_ready(kind):
		return false
	showing = true
	_count += 1
	_earned = false
	banner_hide(true)
	var was_paused := get_tree().paused
	get_tree().paused = true
	AudioServer.set_bus_mute(0, true)
	var reward := kind == "rewarded" or kind == "bonus"
	if live:
		var ad: Variant = _ads[kind]
		_ads.erase(kind)
		var c: FullScreenContentCallback = ad.full_screen_content_callback
		c.on_ad_dismissed_full_screen_content = func() -> void: _closed.emit()
		c.on_ad_failed_to_show_full_screen_content = func(_e: AdError) -> void: _closed.emit()
		if reward:
			var l := OnUserEarnedRewardListener.new()
			l.on_user_earned_reward = func(_r: RewardedItem) -> void: _earned = true
			ad.show(l)
		else:
			_earned = true
			ad.show()
		await _closed
		if reward and not _earned:                # kabhi inaam ki khabar ad band hone ke zara baad aati hai
			await get_tree().create_timer(0.4, true, false, true).timeout
		ad.destroy()
		_load(kind)
	else:
		_earned = await _test_ad(reward)
	AudioServer.set_bus_mute(0, false)
	get_tree().paused = was_paused
	showing = false
	_last_full = now()
	banner_hide(false)
	return _earned


func interstitial() -> bool:
	return await _ready_soon("interstitial", 8.0) and await _show("interstitial")


## Ad kyun nahi chala: khiladi ko dikhane wali baat
func why_not() -> String:
	return "No ad available right now, try again soon" if Net.online else "Turn on the internet to watch ads"


## Khiladi ne khud button dabaya. Rewarded na mile to rewarded interstitial
func rewarded() -> bool:
	return await _reward("rewarded", "bonus")


## Nateeje par "DOUBLE REWARD"
func double() -> bool:
	return await _reward("bonus", "rewarded")


func _reward(first: String, second: String) -> bool:
	if showing or in_battle:
		return false
	var kind := first
	if not is_ready(first) and is_ready(second):
		kind = second
	if not await _ready_soon(kind, 10.0):
		kind = second if kind == first else first
		if not is_ready(kind):
			return false
	return await _show(kind)


## App khulte waqt: ad tayyar hone ka thora intezar, warna aage barho
func app_open(patience := 6.0) -> void:
	if not live:
		return
	var until := now() + patience
	while now() < until and not _ads.has("open"):
		await get_tree().process_frame
	if _ads.has("open"):
		await _show("open")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_away = now()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		# 30 second se zyada bahar rah kar wapas aaye (jang mein nahi, aur abhi abhi koi ad nahi dekha)
		if live and _started and not showing and not in_battle and _away > 0.0 and now() - _away > 30.0 and now() - _last_full > 20.0:
			_show.call_deferred("open")
		_away = 0.0
		if live and showing:              # ad ka parda hat gaya magar khabar na aaye: game kabhi na atke
			var which := _count
			await get_tree().create_timer(3.0, true, false, true).timeout
			if showing and which == _count:
				_closed.emit()


# ------------------------------------------------------------- BANNER (menu) aur NATIVE (shop)
func banner(on: bool) -> void:
	_banner_on = on
	if not live or not _up:
		return
	if on and _banner == null:
		_banner = AdView.new(_ids.banner, AdSize.BANNER, AdPosition.TOP)
		_banner.load_ad(AdRequest.new())
	if _banner:
		if on and not showing: _banner.show()
		else: _banner.hide()


func banner_hide(yes: bool) -> void:
	if _banner:
		if yes or not _banner_on: _banner.hide()
		else: _banner.show()
	if _native and _native_ready:
		if yes or not _native_on: _native.hide()
		else: _native.show()


## Shop mein: screen ke neeche beech mein (wahan jagah khaali chhori hui hai)
func native(on: bool) -> void:
	_native_on = on
	if not live or not _up:
		return
	if on:
		if _native == null:
			NativeOverlayAd.load(_ids.native, AdRequest.new(), NativeAdOptions.new(), func(ad: NativeOverlayAd, _e: LoadAdError) -> void:
				if ad == null:
					return
				_native = ad
				_native_ready = true
				_place_native())
		else:
			_native.show()
	elif _native:
		_native.hide()


func _place_native() -> void:
	var style := NativeTemplateStyle.new()
	style.template_id = NativeTemplateStyle.SMALL
	style.main_background_color = Color("2b363c")
	_native.render_template(style, AdPosition.BOTTOM)
	if not _native_on or showing:
		_native.hide()


# ------------------------------------------------------------- PC: TEST AD
func _test_ad(reward: bool) -> bool:
	var back := ColorRect.new()
	back.color = Color("10140f")
	add_child(back)
	UI.full(back)
	var t := UI.center(UI.label("TEST AD", 64, UI.YELLOW))
	UI.place(back, t, Vector2(-400, -130), Vector2(800, 80), 0.5, 0.5)
	var s := UI.center(UI.label("On the phone a real AdMob ad plays here", 26, UI.SOFT, false))
	UI.place(back, s, Vector2(-400, -36), Vector2(800, 40), 0.5, 0.5)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.add_theme_stylebox_override("background", UI.box(Color("2b3026"), 8))
	bar.add_theme_stylebox_override("fill", UI.box(UI.YELLOW, 8))
	UI.place(back, bar, Vector2(-220, 34), Vector2(440, 16), 0.5, 0.5)
	var state := {"ok": false}
	var close := UI.button("CLAIM REWARD" if reward else "CLOSE", 28, "green", func() -> void:
		state.ok = true
		_closed.emit(), Vector2.ZERO)
	UI.place(back, close, Vector2(-160, 80), Vector2(320, 78), 0.5, 0.5)
	close.visible = false
	if reward:
		var x := UI.button("X", 28, "steel", func() -> void: _closed.emit(), Vector2.ZERO)
		UI.place(back, x, Vector2(-96, 24), Vector2(76, 76), 1, 0)
	var tw := create_tween()
	tw.tween_property(bar, "value", 1.0, TEST_SECONDS)
	tw.tween_callback(close.show)
	await _closed
	tw.kill()
	back.queue_free()
	return state.ok
