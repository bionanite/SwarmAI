
defmodule SwarmAIWeb.Router do
  use Phoenix.Router
  import Phoenix.LiveView.Router
  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, {SwarmAIWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end
  pipeline :api do plug :accepts, ["json"] end
  scope "/", SwarmAIWeb do
    pipe_through :browser
    live "/", ControlRoomLive, :index
    live "/genes", GeneTestingLive, :index
    live "/chat", ChatLive, :index
    post "/run", ControlController, :run
  end
  scope "/api", SwarmAIWeb do
    pipe_through :api
    post "/jobs", APIController, :create_job
    get "/jobs/:id", APIController, :show_job
    get "/oban_jobs/:id", APIController, :oban_job
    get "/metrics", MetricsController, :metrics
  end
end
