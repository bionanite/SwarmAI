#!/usr/bin/env python3
"""
SwarmAI Dashboard Server
A simple HTTP server to serve the SwarmAI Dashboard for live demonstration
"""

import http.server
import socketserver
import os
import webbrowser
from pathlib import Path

class SwarmAIDashboardHandler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory="/home/user/webapp", **kwargs)
    
    def end_headers(self):
        self.send_header('Cache-Control', 'no-cache, no-store, must-revalidate')
        self.send_header('Pragma', 'no-cache')
        self.send_header('Expires', '0')
        super().end_headers()

def start_dashboard_server(port=8080):
    """Start the SwarmAI Dashboard server"""
    
    # Change to the webapp directory
    os.chdir("/home/user/webapp")
    
    print(f"""
🧬 SwarmAI Dashboard Server Starting...
======================================

🌐 Dashboard URL: http://localhost:{port}/swarm_ai_dashboard.html
📁 Server Directory: {os.getcwd()}
🚀 Starting server on port {port}...

Features Available:
✅ Chat-based agent and playbook creation
✅ Visual drag-and-drop interface designs  
✅ Real-time business intelligence monitoring
✅ One-click deployment simulation
✅ Interactive agent management

📖 Usage Instructions:
1. Open http://localhost:{port}/swarm_ai_dashboard.html in your browser
2. Try the chat interface - ask for "ecommerce automation"
3. Click "Create Agent" or "Build Playbook" buttons
4. Explore the real-time monitoring dashboard
5. Use Ctrl+C to stop the server

Ready to experience the future of business automation!
    """)
    
    try:
        with socketserver.TCPServer(("", port), SwarmAIDashboardHandler) as httpd:
            print(f"✅ Server running at http://localhost:{port}/")
            print(f"🎯 Dashboard: http://localhost:{port}/swarm_ai_dashboard.html")
            print("\nPress Ctrl+C to stop the server")
            print("-" * 50)
            
            httpd.serve_forever()
            
    except KeyboardInterrupt:
        print("\n\n🛑 Server stopped by user")
        print("Thanks for exploring SwarmAI! 🚀")
    except Exception as e:
        print(f"\n❌ Server error: {e}")
        print("Please check if port 8080 is available or try a different port")

if __name__ == "__main__":
    # Check if dashboard file exists
    dashboard_file = Path("/home/user/webapp/swarm_ai_dashboard.html")
    
    if not dashboard_file.exists():
        print("❌ Dashboard file not found!")
        print(f"Expected: {dashboard_file}")
        exit(1)
    
    print("📋 Available Files:")
    for file in Path("/home/user/webapp").glob("*.html"):
        print(f"   ✅ {file.name}")
    
    start_dashboard_server()