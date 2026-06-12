extends Node2D
class_name HolePunch

var vps_ip = "arkanyota.com"
var vps_port = 9999
var udp_peer = PacketPeerUDP.new()

var connected = false
var last_connection = 0
@onready var chat_log: Label = $Chat/ChatLog
@onready var text_log: TextEdit = $Chat/Text
@onready var code: Label = $Join/Host/Code
@onready var join: LineEdit = $Join/Join/Join
@onready var joinbtn: Button = $Join/Join/Joinbtn

func _ready() -> void:
	var random_port = randi_range(8999, 9998) 
	# On écoute sur un port local aléatoire (ou fixe, ex: 8999)
	udp_peer.bind(8999)
	# On s'enregistre auprès du VPS
	var data = {"type": "register", "id": multiplayer.get_unique_id()}
	udp_peer.set_dest_address(vps_ip, vps_port)
	udp_peer.put_packet(JSON.stringify(data).to_utf8_buffer())
	
	set_process(true)
	
func _process(_delta):
	if udp_peer.get_available_packet_count() > 0:
		var packet = udp_peer.get_packet()
		var packet_string = packet.get_string_from_utf8()
		if packet_string == "PUNCH":
			return
		var json_res = JSON.parse_string(packet_string)
		
		if json_res and json_res["type"] == "create_server":
			var enet_peer = ENetMultiplayerPeer.new()
			var err = enet_peer.create_server(8999, 8)
			multiplayer.multiplayer_peer = enet_peer
			print("Serveur de jeu initialisé sur le port ouvert.")
			if err:
				print("Error server: ", err)
				add_message("Failed connecting err: %s" % [err])
			else:
				print("Id: ", multiplayer.get_unique_id())
				add_message("Created server at port %s" % [8999])

		if json_res and json_res["type"] == "connect":
			var is_host = json_res["is_host"]
			_start_hole_punching(json_res["target_ip"], json_res["target_port"], is_host)
			
	if connected:
		if last_connection > 5:
			add_message.rpc("Hello")
			last_connection = 0
		else:
			last_connection += _delta
			
func _start_hole_punching(target_ip: String, target_port: int, is_host: bool):
	print("Tentative de connexion vers : ", target_ip, ":", target_port)
	
	# 1. On "punch" en envoyant des paquets bruts à l'autre joueur
	udp_peer.set_dest_address(target_ip, target_port)
	for i in range(5): # On envoie 5 paquets pour être sûr
		udp_peer.put_packet("PUNCH".to_utf8_buffer())
		await get_tree().create_timer(0.1).timeout
	
	# 2. On ferme le PacketPeerUDP pour libérer le port 8999
	udp_peer.close()
	
	# 3. On passe la main au système multijoueur de Godot sur ce MÊME port
	# var enet_peer = ENetMultiplayerPeer.new()
	
	# Décider qui est le serveur et qui est le client (par exemple via les ID)
	# Pour l'exemple, disons que le joueur qui a l'ID le plus petit crée le serveur ENet
	if not is_host:
		var enet_peer = ENetMultiplayerPeer.new()

		# On attend une micro-seconde que le serveur de l'autre côté soit prêt
		# await get_tree().create_timer(0.5).timeout 
		var err = enet_peer.create_client(target_ip, target_port, 0, 0, 0, 8999) # bind au port local 8999
		multiplayer.multiplayer_peer = enet_peer
		print("Client de jeu connecté à l'autre joueur.")
		
		if err:
			print("Error server: ", err)
			add_message("Failed connecting err: %s" % [err])
		else:
			print("Id: ", multiplayer.get_unique_id())
			add_message("Created client at target, ip port %s, %s" % [target_ip, target_port])

		
	connected = true
	
@rpc("any_peer", "call_local")
func add_message(message: String):
	var remote_id = multiplayer.get_remote_sender_id()
	chat_log.text += "%s : %s\n" % [remote_id, message]


func _on_text_text_changed() -> void:
	if text_log.text[-1] == "\n":
		add_message.rpc(text_log.text.rstrip("\n"))
		text_log.text = ""
	



func _on_joinbtn_pressed() -> void:
	# get code
	var code = join.text
	if len(code) != 6:
		add_message("[Error] Code too short")
		
	
	pass
	


func _on_host_pressed() -> void:
	pass # Replace with function body.
