defmodule SwarmAIWeb.MetricsController do
  use Phoenix.Controller

  def metrics(conn, _params) do
    text(conn, "# metrics temporarily disabled\nup 1")
  end
end


