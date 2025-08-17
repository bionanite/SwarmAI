
defmodule SwarmAIWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :swarm_ai
  
  @session_options [
    store: :cookie,
    key: "_swarmai_key",
    signing_salt: "sess-salt",
    same_site: "Lax"
  ]
  
  socket "/live", Phoenix.LiveView.Socket,
    websocket: [connect_info: [session: @session_options]]
  
  plug Plug.Static, at: "/", from: :swarm_ai
  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:swarm_ai, :endpoint]
  plug Plug.Parsers, parsers: [:urlencoded, :multipart, :json], json_decoder: Jason
  plug Plug.Session, @session_options
  plug SwarmAIWeb.Router
end
