extends Node

const icicles_scene = preload("res://Scenes/pipes.tscn")

const SPACING = 450.0
const SPAWN_AHEAD = 1500.0
const GAP_Y_MIN = 205.0
const GAP_Y_MAX = 435.0

var next_icicle_x = 900.0
var icicle_list = []

var score = 0 #NEW
var game_over = false #NEW
var can_restart = false #NEW
var highscore = 0
var newHighscore = false

const HighscoreFile = "user://highscore.save"

@onready var player = $Santa/Player
@onready var borders = $Borders
@onready var score_label = $UI/ScoreLabel #NEW
@onready var message_label = $UI/MessageLabel #NEW
@onready var flappy_title: Label = $UI/FlappyTitle
@onready var color_rect: ColorRect = $UI/ColorRect
@onready var texture_rect: TextureRect = $UI/TextureRect
@onready var end_score_label: Label = $UI/EndScoreLabel

func _ready() -> void: #NEW
	player.died.connect(_on_player_died)
	getHighscore()
	score_label.text = str(0) + "   Highscore: " + str(highscore)
	#whenever the player emits "died", run the function at the bottom of this script

func _process(delta: float) -> void:
	borders.position.x = player.position.x
	
	#hide the "press space" message as soon as santa takes off (NEW)
	if player.started and not game_over:
		message_label.hide()
		flappy_title.hide()
		fade_out(color_rect)
		texture_rect.hide()
	while next_icicle_x < player.position.x + SPAWN_AHEAD:
		spawn_icicles(next_icicle_x)
		next_icicle_x += SPACING

	if icicle_list.size() > 0 and icicle_list[0].position.x < player.position.x - 1000.0:
		icicle_list.pop_front().queue_free()

	#press space to try again once we've crashed (NEW)
	if can_restart and Input.is_action_just_pressed("jump"):
		get_tree().reload_current_scene()

func spawn_icicles(x: float) -> void:
	var icicles = icicles_scene.instantiate()
	icicles.position = Vector2(x, randf_range(GAP_Y_MIN, GAP_Y_MAX))
	icicles.scored.connect(_on_scored) #NEW
	# connect each pair's "scored" signal to our function below, just like we did with the coins!
	add_child(icicles)
	icicle_list.append(icicles)

func saveHighscore() -> void:
	var file = FileAccess.open(HighscoreFile, FileAccess.WRITE)
	file.store_32(score)
	file.close()

func getHighscore() -> void:
	if FileAccess.file_exists(HighscoreFile):
		var file = FileAccess.open(HighscoreFile, FileAccess.READ)
		highscore = file.get_32()
		file.close

func _on_scored() -> void: #NEW
	score += 1
	if score > highscore:
		highscore = score 
		newHighscore = true
	score_label.text = str(score) + "   Highscore: " + str(highscore)

func _on_player_died() -> void: #NEW
	game_over = true
	
	if score > highscore:
		highscore = score
		newHighscore = true
		saveHighscore()
	
	message_label.text = "Oh no, the reindeer are not impressed :(\npress space to try again"
	score_label.hide()
	
	if newHighscore:
		end_score_label.text = "You got a new Highscore: " + str(highscore)
	else:
		end_score_label.text = "Score: " + str(score) + "\nHighscore: " + str(highscore)
	
	
	
	color_rect.color = Color.CRIMSON
	fade_in(color_rect)
	await get_tree().create_timer(0.5).timeout
	fade_in(end_score_label)
	#"await" pauses this function for half a second so you can't instantly restart
	#by accident while you're still spamming the jump button
	can_restart = true
	
func fade_out(node: Control, duration: float = 0.5):
	var tween = create_tween()
	tween.tween_property(node, "modulate:a", 0.0, duration)
func fade_in(node: Control, duration: float = 0.5):
	node.show()
	node.modulate.a = 0.0

	var tween = create_tween()
	tween.tween_property(node, "modulate:a", 1.0, duration)
