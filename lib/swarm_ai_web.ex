defmodule SwarmAIWeb do
  @moduledoc """
  The entrypoint for defining your web interface, such
  as controllers, components, channels, and so on.

  This can be used in your application as:

      use SwarmAIWeb, :controller
      use SwarmAIWeb, :html
      use SwarmAIWeb, :live_view
  """

  def live_view do
    quote do
      use Phoenix.LiveView
    end
  end

  def controller do
    quote do
      use Phoenix.Controller
    end
  end

  def router do
    quote do
      use Phoenix.Router
      import Plug.Conn
      import Phoenix.Controller
      import Phoenix.LiveView.Router
    end
  end

  def channel do
    quote do
      use Phoenix.Channel
    end
  end

  @doc """
  When used, dispatch to the appropriate controller/view/etc.
  """
  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end
