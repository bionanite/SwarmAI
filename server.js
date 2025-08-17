const http = require('http');
const fs = require('fs');
const path = require('path');
const url = require('url');

const port = 8080;

// MIME types
const mimeTypes = {
    '.html': 'text/html',
    '.css': 'text/css',
    '.js': 'application/javascript',
    '.json': 'application/json',
    '.png': 'image/png',
    '.jpg': 'image/jpg',
    '.gif': 'image/gif',
    '.svg': 'image/svg+xml',
    '.ico': 'image/x-icon'
};

const server = http.createServer((req, res) => {
    console.log(`${new Date().toISOString()} - ${req.method} ${req.url}`);
    
    let parsedUrl = url.parse(req.url);
    let pathname = parsedUrl.pathname;
    
    // Default to dashboard if accessing root
    if (pathname === '/') {
        pathname = '/swarm_ai_dashboard.html';
    }
    
    // Security: prevent directory traversal
    const safePath = path.normalize(pathname).replace(/^(\.\.[\/\\])+/, '');
    const filePath = path.join(__dirname, safePath);
    
    // Check if file exists
    fs.access(filePath, fs.constants.F_OK, (err) => {
        if (err) {
            // File not found
            res.writeHead(404, {'Content-Type': 'text/html'});
            res.end(`
                <html>
                    <body>
                        <h1>404 - File Not Found</h1>
                        <p>The requested file <code>${pathname}</code> was not found.</p>
                        <p><a href="/swarm_ai_dashboard.html">Go to SwarmAI Dashboard</a></p>
                    </body>
                </html>
            `);
            return;
        }
        
        // Get file extension and corresponding MIME type
        const ext = path.extname(filePath).toLowerCase();
        const contentType = mimeTypes[ext] || 'application/octet-stream';
        
        // Read and serve the file
        fs.readFile(filePath, (err, data) => {
            if (err) {
                res.writeHead(500, {'Content-Type': 'text/html'});
                res.end(`
                    <html>
                        <body>
                            <h1>500 - Internal Server Error</h1>
                            <p>Error reading file: ${err.message}</p>
                        </body>
                    </html>
                `);
                return;
            }
            
            // Set headers
            res.writeHead(200, {
                'Content-Type': contentType,
                'Cache-Control': 'no-cache, no-store, must-revalidate',
                'Pragma': 'no-cache',
                'Expires': '0'
            });
            
            res.end(data);
        });
    });
});

server.listen(port, '0.0.0.0', () => {
    console.log(`
🧬 SwarmAI Dashboard Server Running
===================================

🌐 Server URL: http://localhost:${port}
📱 Dashboard: http://localhost:${port}/swarm_ai_dashboard.html
📁 Directory: ${__dirname}
⏰ Started: ${new Date().toISOString()}

✅ Server is ready to accept connections!
🎯 Navigate to the dashboard URL to start exploring
    `);
});

// Handle server errors
server.on('error', (err) => {
    if (err.code === 'EADDRINUSE') {
        console.error(`❌ Port ${port} is already in use`);
        console.log('Trying to find available port...');
        
        // Try next port
        server.listen(port + 1, '0.0.0.0', () => {
            console.log(`✅ Server started on port ${port + 1} instead`);
        });
    } else {
        console.error('❌ Server error:', err);
    }
});

// Graceful shutdown
process.on('SIGINT', () => {
    console.log('\n🛑 Shutting down server gracefully...');
    server.close(() => {
        console.log('✅ Server closed successfully');
        process.exit(0);
    });
});

process.on('SIGTERM', () => {
    console.log('\n🛑 Server terminated');
    server.close(() => {
        process.exit(0);
    });
});