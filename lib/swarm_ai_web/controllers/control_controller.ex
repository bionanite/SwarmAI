
defmodule SwarmAIWeb.ControlController do
  use Phoenix.Controller
  alias SwarmAI.Orchestrator
  def run(conn, %{"playbook" => path} = params) do
    required_token = System.get_env("SWARMAI_DASH_TOKEN")
    conn_token = get_req_header(conn, "authorization") |> List.first()
    cond do
      is_binary(required_token) and (conn_token != "Bearer " <> required_token) ->
        conn |> put_status(401) |> text("Unauthorized")
      true ->
        tenant = Map.get(params, "tenant")
        {:ok, %Oban.Job{id: _jid}} =
          Oban.insert(SwarmAI.Oban.AgentRunnerJob.new(%{"playbook_path" => path, "tenant" => tenant}))
        redirect(conn, to: "/")
    end
  end
end
