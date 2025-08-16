
defmodule SwarmAI.App do
  use Application
  @impl true
  def start(_type, _args) do
    # Load environment variables from .env file
    SwarmAI.EnvLoader.load_dotenv()
    
    children = [
      {Phoenix.PubSub, name: SwarmAI.PubSub},
      SwarmAI.Repo,
      {Oban, Application.fetch_env!(:swarm_ai, Oban)},
      SwarmAI.Runtime.Supervisor,
      SwarmAIWeb.Endpoint
    ]
    Supervisor.start_link(children, strategy: :rest_for_one, name: __MODULE__)
  end
end
