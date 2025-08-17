defmodule SwarmAIWeb.Router do
  use Phoenix.Router
  import Phoenix.LiveView.Router
  import SwarmAI.Security
  
  # Browser pipeline with CORS and security headers
  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, {SwarmAIWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug SwarmAI.Security.CORS, :add_security_headers
  end
  
  # Public API pipeline (no auth required, but rate limited)
  pipeline :api do 
    plug :accepts, ["json"]
    plug SwarmAI.Security.CORS, :cors_plug
    plug SwarmAI.Security.RateLimiter, :rate_limit_plug, [by: :ip]
  end
  
  # Protected API pipeline (requires authentication)
  pipeline :api_auth do
    plug :accepts, ["json"]
    plug SwarmAI.Security.CORS, :cors_plug
    plug SwarmAI.Security.Authentication, :require_auth
    plug SwarmAI.Security.RateLimiter, :rate_limit_plug, [by: :token]
  end
  
  # Health check endpoints (no auth, minimal overhead)
  scope "/health", SwarmAIWeb do
    get "/", HealthController, :health
    get "/live", HealthController, :liveness
    get "/ready", HealthController, :readiness
    get "/detailed", HealthController, :detailed
  end
  
  # Metrics endpoint for monitoring
  scope "/metrics", SwarmAIWeb do
    get "/", HealthController, :metrics
  end
  
  # Browser routes
  scope "/", SwarmAIWeb do
    pipe_through :browser
    
    live "/", ControlRoomLive, :index
    live "/genes", GeneTestingLive, :index
    live "/chat", ChatLive, :index
    post "/run", ControlController, :run
  end
  
  # Public API routes
  scope "/api", SwarmAIWeb do
    pipe_through :api
    
    # Public endpoints (rate limited by IP)
    get "/status", APIController, :status
    post "/auth/login", APIController, :login
    post "/auth/refresh", APIController, :refresh_token
  end
  
  # Protected API routes (requires authentication)
  scope "/api", SwarmAIWeb do
    pipe_through :api_auth
    
    # Job management
    post "/jobs", APIController, :create_job
    get "/jobs/:id", APIController, :show_job
    delete "/jobs/:id", APIController, :cancel_job
    get "/jobs", APIController, :list_jobs
    
    # Oban job monitoring
    get "/oban_jobs/:id", APIController, :oban_job
    
    # Gene execution
    post "/genes/execute", APIController, :execute_gene
    get "/genes", APIController, :list_genes
    get "/genes/:id", APIController, :show_gene
    
    # Agent management
    post "/agents/execute", APIController, :execute_agent
    get "/agents", APIController, :list_agents
    
    # Metrics (authenticated)
    get "/metrics/detailed", MetricsController, :metrics
  end
  
  # Admin routes (requires admin role)
  scope "/admin", SwarmAIWeb do
    pipe_through [:api_auth]
    
    # System management
    post "/system/restart", AdminController, :restart
    post "/system/clear_cache", AdminController, :clear_cache
    get "/system/logs", AdminController, :logs
    
    # User management
    get "/users", AdminController, :list_users
    post "/users", AdminController, :create_user
    delete "/users/:id", AdminController, :delete_user
    
    # Configuration
    get "/config", AdminController, :get_config
    put "/config", AdminController, :update_config
  end
  
  # Development only routes
  if Application.compile_env(:swarm_ai, :env) == :dev do
    import Phoenix.LiveDashboard.Router
    
    scope "/dev" do
      pipe_through :browser
      
      live_dashboard "/dashboard",
        metrics: SwarmAIWeb.Telemetry,
        ecto_repos: [SwarmAI.Repo]
      
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end
end