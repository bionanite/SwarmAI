
defmodule SwarmAIWeb.ControlRoomLive do
  use Phoenix.LiveView
  def mount(_p,_s,socket), do: {:ok, assign(socket, last: nil)}
  def handle_event("refresh",_,socket), do: {:noreply, socket}
  def render(assigns) do
    ~H"""
    <div class="min-h-screen bg-gray-50 py-8">
      <div class="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        <!-- Header -->
        <div class="text-center mb-8">
          <h1 class="text-4xl font-bold text-gray-900 mb-2">🧬 SwarmAI Control Room</h1>
          <p class="text-xl text-gray-600">Manage and execute AI automation workflows</p>
        </div>

        <!-- Main Content -->
        <div class="bg-white rounded-lg shadow-md p-8">
          <div class="mb-8">
            <h2 class="text-2xl font-semibold text-gray-900 mb-4">Run Playbook</h2>
            <form action="/run" method="post" class="space-y-4">
              <input type="hidden" name="_csrf_token" value={Plug.CSRFProtection.get_csrf_token()} />
              <div>
                <label for="playbook" class="block text-sm font-medium text-gray-700 mb-2">
                  Playbook Path
                </label>
                <input 
                  type="text" 
                  name="playbook" 
                  id="playbook"
                  value="priv/playbooks/security.yml" 
                  class="w-full px-3 py-2 border border-gray-300 rounded-md shadow-sm focus:outline-none focus:ring-2 focus:ring-blue-500 focus:border-blue-500"
                />
              </div>
              <button 
                type="submit" 
                class="w-full bg-blue-600 hover:bg-blue-700 text-white font-medium py-3 px-4 rounded-md transition-colors duration-200"
              >
                🚀 Run Playbook
              </button>
            </form>
          </div>

          <!-- Quick Actions -->
          <div class="border-t pt-8">
            <h3 class="text-lg font-medium text-gray-900 mb-4">Quick Actions</h3>
            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
              <a 
                href="/genes" 
                class="flex items-center p-4 bg-gray-50 hover:bg-gray-100 rounded-lg border border-gray-200 transition-colors duration-200"
              >
                <div class="flex-shrink-0 mr-4">
                  <div class="w-10 h-10 bg-blue-100 rounded-lg flex items-center justify-center">
                    <span class="text-blue-600 text-xl">🧬</span>
                  </div>
                </div>
                <div>
                  <h4 class="font-medium text-gray-900">Gene Testing Hub</h4>
                  <p class="text-sm text-gray-600">Test individual genes and explore functionality</p>
                </div>
              </a>
              
              <div class="flex items-center p-4 bg-gray-50 rounded-lg border border-gray-200">
                <div class="flex-shrink-0 mr-4">
                  <div class="w-10 h-10 bg-green-100 rounded-lg flex items-center justify-center">
                    <span class="text-green-600 text-xl">📊</span>
                  </div>
                </div>
                <div>
                  <h4 class="font-medium text-gray-900">Analytics Dashboard</h4>
                  <p class="text-sm text-gray-600">View system metrics and performance</p>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </div>
    """
  end
end
