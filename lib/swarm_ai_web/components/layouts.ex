
defmodule SwarmAIWeb.Layouts do
  use Phoenix.Component
  def root(assigns) do
    ~H"""
    <!doctype html>
    <html>
      <head>
        <meta charset="utf-8"/>
        <meta name="viewport" content="width=device-width, initial-scale=1"/>
        <meta name="csrf-token" content={Plug.CSRFProtection.get_csrf_token()}>
        <title>SwarmAI</title>
        <script src="https://cdn.tailwindcss.com"></script>
        <script defer phx-track-static type="text/javascript" src="https://unpkg.com/phoenix@1.7.21/priv/static/phoenix.js"></script>
        <script defer phx-track-static type="text/javascript" src="https://unpkg.com/phoenix_live_view@0.20.17/priv/static/phoenix_live_view.js"></script>
      </head>
      <body class="bg-gray-50">
        <!-- Navigation -->
        <nav class="bg-white shadow-sm border-b">
          <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
            <div class="flex justify-between h-16">
              <div class="flex items-center">
                <div class="flex-shrink-0">
                  <h1 class="text-xl font-bold text-gray-900">🧬 SwarmAI</h1>
                </div>
              </div>
              <div class="flex items-center space-x-4">
                <a href="/" class="text-gray-700 hover:text-gray-900 px-3 py-2 rounded-md text-sm font-medium">
                  Control Room
                </a>
                <a href="/genes" class="text-gray-700 hover:text-gray-900 px-3 py-2 rounded-md text-sm font-medium">
                  Gene Testing Hub
                </a>
                <a href="/chat" class="text-gray-700 hover:text-gray-900 px-3 py-2 rounded-md text-sm font-medium">
                  Chat Builder
                </a>
              </div>
            </div>
          </div>
        </nav>
        
        <%= @inner_content %>
        
        <script>
          window.addEventListener("DOMContentLoaded", function() {
            let csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
            let liveSocket = new LiveView.LiveSocket("/live", Phoenix.Socket, {
              params: {_csrf_token: csrfToken},
              dom: {
                onBeforeElUpdated(from, to) {
                  if (from._x_dataStack) { window.Alpine.clone(from, to) }
                }
              }
            })
            
            // Add connection event listeners for debugging
            liveSocket.onOpen(() => console.log("LiveView connected"))
            liveSocket.onError(() => console.log("LiveView connection error"))
            liveSocket.onClose(() => console.log("LiveView disconnected"))
            
            liveSocket.connect()
            window.liveSocket = liveSocket
          })
        </script>
      </body>
    </html>
    """
  end
end
