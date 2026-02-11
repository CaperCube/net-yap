## Eventaully I'll separate this script out into sub-systems, but this was very prototypical
extends Node
class_name ConnectionManager

const AVATAR_0 = preload("uid://b34iokwn3y76f")
const AVATAR_1 = preload("uid://byeghtyq6j8mk")
const AVATAR_2 = preload("uid://mxykejklu5jv")
const AVATAR_3 = preload("uid://dohebyga4rh21")
const AVATAR_4 = preload("uid://babvx7dlfeqmx")
const AVATAR_5 = preload("uid://bd0grtlqm37c4")
const AVATAR_6 = preload("uid://uy5uqs7i5xym")
const AVATAR_7 = preload("uid://ch1tl23dvtmob")
const AVATAR_8 = preload("uid://dvhqqjsch3jt8")
const AVATAR_9 = preload("uid://kri5fi2wesc4")
const AVATAR_10 = preload("uid://44u8sf7ixcab")

const CHAT_LABEL_WHITE_LEFT = preload("uid://bdhcdvjbrfyg6")
const CHAT_LABEL_WHITE_RIGHT = preload("uid://g452mls4ebuc")
const CHAT_LABEL_YELLOW = preload("uid://lujo2rj80uy4")

const successfull_connection_message: String = "You have connected successfully!"

var config = ConfigFile.new()

@export var default_server: String = "localhost:3001"
var ws: WebSocketPeer
var last_attempted_server: String = ""
var current_server: String = ""

var app_has_focus: bool = true

var my_username: String = "User"
var my_avatar: int = 0

var latest_message_time_stamp: String = ""

func _notification(what: int):
	if what == NOTIFICATION_APPLICATION_FOCUS_IN:
		app_has_focus = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		app_has_focus = false

func _ready():
	# Hydrate config
	load_config()
	
	# Autoconnect
	connect_to_server()

func _process(_delta):
	check_for_messages()

#region Network
func connect_to_server():
	# Get URL
	var url = %URLInput.text
	if !url:
		url = default_server
	
	# Disconnect from current server before joining another
	disconnect_from_server()
	if !ws:
		ws = WebSocketPeer.new()
	
	# Attempt connection
	var err = ws.connect_to_url(url)
	last_attempted_server = url
	if err != OK:
		printerr("Error connecting to server: " + error_string(err))

func disconnect_from_server():
	current_server = ""
	if ws:
		clear_local_chat()
		
		# Close connection
		ws.close()
		add_message_to_window("You have left the server.")

func check_for_messages():
	# Poll server for new data
	ws.poll()
	
	# Check for new messages
	while ws.get_available_packet_count() > 0:
		var message = ws.get_packet().get_string_from_utf8()
		print(message)
		
		var json_message = JSON.parse_string(message)
		
		# Add time stamp if last message's time is different
		var time_stamp = format_message_time(json_message)
		if time_stamp != "" and time_stamp != latest_message_time_stamp:
			var time_marker = Label.new()
			time_marker.text = time_stamp
			time_marker.add_theme_color_override("font_color", Color("#76747d"))
			%MessageContainer.add_child(time_marker)
		
			# Log last message's time
			latest_message_time_stamp = time_stamp
		
		# Format messages differently based on who it's coming from
		if String(json_message["username"]) == "System":
			# Log current server once the successfully joined
			if String(json_message["message"]) == successfull_connection_message:
				clear_local_chat()
				current_server = last_attempted_server
			
			add_message_to_window(String(json_message["message"]))
		elif String(json_message["username"]) == %UsernameInput.text:
			add_message_to_window(String(json_message["message"]), 2, String(json_message["username"]), int(json_message["avatar"]))
		else:
			add_message_to_window(String(json_message["message"]), 1, String(json_message["username"]), int(json_message["avatar"]))

func send_message(text: String = "", uname: String = "User", avatar: int = -1):
	if text:
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			#ws.put_packet(text.to_utf8_buffer())
			ws.send_text(JSON.stringify({
				"username": uname,
				"avatar": avatar, # -1 = no avatar
				"message": text,
			}))
#endregion

#region Settings
func set_username(new_name: String):
	my_username = new_name
	config.set_value("user", "username", my_username)
	save_config()

func set_avatar(new_avatar: int):
	my_avatar = new_avatar
	config.set_value("user", "avatar", my_avatar)
	save_config()

func set_url(url: String):
	config.set_value("network", "url", url)
	save_config()

func load_config():
	var err = config.load("user://settings.cfg")
	if err != OK:
		printerr("Error loading config file: " + error_string(err))
		return
	
	# Hydrate data
	%URLInput.text = String(config.get_value("network", "url", default_server))
	
	my_username = String(config.get_value("user", "username", "User"))
	%UsernameInput.text = my_username
	
	my_avatar = int(config.get_value("user", "avatar", 0))
	%AvatartButtons.get_child(my_avatar).button_pressed = true

func save_config():
	var err = config.save("user://settings.cfg")
	if err != OK:
		printerr("Error saving config file: " + error_string(err))
		return
#endregion

#region Local App
func clear_local_chat():
	for n in %MessageContainer.get_children():
		n.queue_free()

func submit_message(text: String = ""):
	if !text:
		text = %MessageEdit.text
	if text:
		send_message(text, my_username, my_avatar)
		%MessageEdit.text = ""

# Sorry for whoever has to see this gross mess of a function
func add_message_to_window(message: String = "", type: int = 0, username: String = "System", avatar: int = -1): # 0 = notification, 1 = other user, 2 = my user
	# Message container
	var chat_layout = HBoxContainer.new()
	%MessageContainer.add_child(chat_layout)
	
	# Message bubble
	var chat_message = RichTextLabel.new()
	chat_message.bbcode_enabled = true
	chat_message.fit_content = true
	chat_message.scroll_active = false
	chat_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_message.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	chat_message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if username == my_username:
		chat_message.text = "[color=#4884d4]" + username + ":[/color] " + message
	else:
		chat_message.text = "[color=#b9b5c3]" + username + ":[/color] " + message
	
	match type:
		0:
			chat_message.add_theme_stylebox_override("normal", CHAT_LABEL_YELLOW)
		1:
			chat_message.add_theme_stylebox_override("normal", CHAT_LABEL_WHITE_LEFT)
		2:
			chat_message.add_theme_stylebox_override("normal", CHAT_LABEL_WHITE_RIGHT)
		_:
			chat_message.add_theme_stylebox_override("normal", CHAT_LABEL_YELLOW)
	
	# Avatar
	if avatar > -1:
		# New container for avatar
		var avatar_container = Control.new()
		avatar_container.custom_minimum_size.x = 12.0
		avatar_container.size_flags_vertical = Control.SIZE_SHRINK_END
		
		var chat_avatar = TextureRect.new()
		chat_avatar.stretch_mode = TextureRect.STRETCH_KEEP
		chat_avatar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT, true)
		chat_avatar.position.y -= 12
		
		match avatar:
			0:
				chat_avatar.texture = AVATAR_0
			1:
				chat_avatar.texture = AVATAR_1
			2:
				chat_avatar.texture = AVATAR_2
			3:
				chat_avatar.texture = AVATAR_3
			4:
				chat_avatar.texture = AVATAR_4
			5:
				chat_avatar.texture = AVATAR_5
			6:
				chat_avatar.texture = AVATAR_6
			7:
				chat_avatar.texture = AVATAR_7
			8:
				chat_avatar.texture = AVATAR_8
			9:
				chat_avatar.texture = AVATAR_9
			10:
				chat_avatar.texture = AVATAR_10
			_:
				chat_avatar.texture = AVATAR_0
		
		avatar_container.add_child(chat_avatar)
		
		# Change order if your message
		if username == my_username:
			chat_layout.add_child(chat_message)
			chat_layout.add_child(avatar_container)
		else:
			chat_layout.add_child(avatar_container)
			chat_layout.add_child(chat_message)
	else:
		chat_layout.add_child(chat_message)
	
	# Play sound
	if app_has_focus:
		if username != my_username:
			%ReceiveSound.play()
		else:
			%SendSound.play()
	else:
		%NotifSound.play()

func format_message_time(message: Dictionary = {}, use_army_time: bool = false, use_daylight_savings: bool = true):
	if !message: return ""
	if !message.has("time"): return ""
	
	# Unix time is the number of seconds passed since 1 January 1970 in UTC (GMT+0000)
	# If we get the time-zone offset minutes and * 60, we can use that to convert server time to local
	# Calc offset
	var offset_seconds_unix: int = Time.get_time_zone_from_system()["bias"] * 60
	var offset_date_unix: int = int(message["time"]) + offset_seconds_unix
	# Get converted time dictionary
	var converted_time: Dictionary = Time.get_datetime_dict_from_unix_time(offset_date_unix)
	
	# Daylight Savings
	if use_daylight_savings:
		var dls_started = converted_time.month > 3 or converted_time.month == 3 and converted_time.day >= 8
		var dls_before_end = converted_time.month < 10
		if dls_started && dls_before_end:
			# Offset by an hour and refresh the dictionary
			offset_date_unix += 3600
			converted_time = Time.get_datetime_dict_from_unix_time(offset_date_unix)
	
	# Format as string
	var date = str(converted_time.month) + "/" + str(converted_time.day) + "/" + str(converted_time.year)
	var time = ""
	
	# Minutes
	var minutes = str(converted_time.minute)
	if converted_time.minute < 10:
		minutes = "0" + str(converted_time.minute)
	
	# Hours
	if use_army_time:
		time = str(converted_time.hour) + ":" + minutes
	else:
		if converted_time.hour < 12:
			time = str(converted_time.hour) + ":" + minutes + " AM"
		else:
			if converted_time.hour == 12:
				time = str(converted_time.hour) + ":" + minutes + " PM"
			else:
				time = str(converted_time.hour - 12) + ":" + minutes + " PM"
		
	return date + " - " + time

func close_app():
	get_tree().quit()
#endregion
