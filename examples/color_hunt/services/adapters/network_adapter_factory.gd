class_name ColorHuntNetworkAdapterFactory
extends RefCounted


static func create(settings: ColorHuntConfig, game_server_url: String = "") -> ColorHuntGameServerAdapter:
	if game_server_url.is_empty():
		return ColorHuntLocalGameAuthority.new(settings)
	return ColorHuntRemoteAuthorityAdapter.new(game_server_url)
