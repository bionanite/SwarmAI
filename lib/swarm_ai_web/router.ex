defmodule SwarmAIWeb.Router do
  use Phoenix.Router
  import Phoenix.LiveView.Router
  
  alias SwarmAI.Security.{Authentication, RateLimiter, CORS}
  
  # Security pipelines
  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, {SwarmAIWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :put_security_headers
  end
  
  pipeline :api do
    plug :accepts, ["json"]
    plug CORS, :cors_plug
    plug RateLimiter, :rate_limit_plug
  end
  
  pipeline :authenticated_api do
    plug :api
    plug Authentication, :authenticate, strategy: :both
  end
  
  pipeline :public_api do
    plug :api
    plug RateLimiter, :rate_limit_plug, max_tokens: 30, period: 60
  end
  
  # Health check routes (no authentication needed)
  scope "/health", SwarmAIWeb do
    pipe_through :public_api
    
    get "/", HealthController, :health
    get "/detailed", HealthController, :detailed_health
    get "/ready", HealthController, :ready
    get "/live", HealthController, :live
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
  scope "/api/v1", SwarmAIWeb do
    pipe_through :public_api
    
    # Public endpoints (heavily rate-limited)
    get "/status", APIController, :status
    post "/webhook", APIController, :webhook
  end
  
  # Authenticated API routes
  scope "/api/v1", SwarmAIWeb do
    pipe_through :authenticated_api
    
    # Job management
    post "/jobs", APIController, :create_job
    get "/jobs/:id", APIController, :show_job
    put "/jobs/:id", APIController, :update_job
    delete "/jobs/:id", APIController, :cancel_job
    
    # Oban job details
    get "/oban_jobs/:id", APIController, :oban_job
    
    # Metrics (requires authentication)
    get "/metrics", MetricsController, :metrics
    
    # Playbook management
    resources "/playbooks", PlaybookController, except: [:new, :edit]
    
    # Agent management
    resources "/agents", AgentController, except: [:new, :edit]
  end
  
  # Admin routes (stricter authentication)
  scope "/admin", SwarmAIWeb do
    pipe_through [:browser, :require_admin]
    
    live "/dashboard", AdminDashboardLive, :index
    live "/users", AdminUsersLive, :index
    live "/system", AdminSystemLive, :index
  end
  
  # Fallback for unmatched routes
  scope "/", SwarmAIWeb do
    pipe_through :browser
    
    get "/*path", ErrorController, :not_found
  end
  
  # Private functions
  
  defp put_security_headers(conn, _opts) do
    conn
    |> Plug.Conn.put_resp_header("x-frame-options", "SAMEORIGIN")
    |> Plug.Conn.put_resp_header("x-content-type-options", "nosniff")
    |> Plug.Conn.put_resp_header("x-xss-protection", "1; mode=block")
    |> Plug.Conn.put_resp_header("referrer-policy", "strict-origin-when-cross-origin")
    |> put_content_security_policy()
  end
  
  defp put_content_security_policy(conn) do
    csp = """
    default-src 'self';
    script-src 'self' 'unsafe-inline' 'unsafe-eval' https://cdn.jsdelivr.net;
    style-src 'self' 'unsafe-inline' https://fonts.googleapis.com;
    font-src 'self' https://fonts.gstatic.com;
    img-src 'self' data: https:;
    connect-src 'self' wss://#{conn.host};
    frame-ancestors 'none';
    base-uri 'self';
    form-action 'self';
    """
    |> String.replace("\n", " ")
    |> String.trim()
    
    Plug.Conn.put_resp_header(conn, "content-security-policy", csp)
  end
  
  defp require_admin(conn, _opts) do
    # Implement admin check
    if conn.assigns[:current_user] && conn.assigns[:current_user].role == "admin" do
      conn
    else
      conn
      |> Phoenix.Controller.put_flash(:error, "Admin access required")
      |> Phoenix.Controller.redirect(to: "/")
      |> Plug.Conn.halt()
    end
  end
end