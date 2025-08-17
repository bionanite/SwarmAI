#!/bin/bash

# SwarmAI Dashboard Startup Script
echo "🧬 Starting SwarmAI Dashboard..."

# Change to webapp directory
cd /home/user/webapp

# Kill any existing processes on ports 8080-8082
pkill -f "http.server"
pkill -f "server.js"

# Wait a moment for processes to terminate
sleep 2

# Start the Node.js server
echo "🚀 Starting dashboard server..."
node server.js &

# Wait for server to start
sleep 3

# Check if server is running
if pgrep -f "server.js" > /dev/null; then
    echo "✅ Dashboard server started successfully!"
    echo ""
    echo "🌐 Access your dashboard at:"
    echo "   https://8081-iau6ctxksrd4p9hixoshk-6532622b.e2b.dev/swarm_ai_dashboard.html"
    echo ""
    echo "🎯 Features available:"
    echo "   • Chat-based agent and playbook creation"
    echo "   • Visual workflow designer"
    echo "   • Real-time business intelligence"
    echo "   • Interactive agent management"
    echo ""
    echo "📱 Try these in the chat:"
    echo "   'Create an ecommerce system for my store'"
    echo "   'I need restaurant automation'"
    echo "   'Build customer support automation'"
    echo ""
else
    echo "❌ Failed to start dashboard server"
    echo "Checking for issues..."
    
    # Try alternative port
    echo "🔄 Attempting to start on alternative port..."
    PORT=8082 node server.js &
    sleep 2
    
    if pgrep -f "server.js" > /dev/null; then
        echo "✅ Dashboard started on port 8082!"
        echo "🌐 Access at: https://8082-iau6ctxksrd4p9hixoshk-6532622b.e2b.dev/swarm_ai_dashboard.html"
    else
        echo "❌ Unable to start dashboard. Please check logs."
    fi
fi