const dgram = require('dgram');
const WebSocket = require('ws');

// Configuration
const UDP_PORT = 8080;
const WS_PORT = 3000;

// Create servers
const udpServer = dgram.createSocket('udp4');
const wss = new WebSocket.Server({ port: WS_PORT });

console.log(`🎮 Xbox Bridge for macOS`);
console.log(`📡 WebSocket server running on port ${WS_PORT}`);
console.log(`🔌 UDP server listening on port ${UDP_PORT}`);

// Broadcast to all connected WebSocket clients
function broadcast(data) {
    const json = JSON.stringify(data);
    wss.clients.forEach(client => {
        if (client.readyState === WebSocket.OPEN) {
            client.send(json);
        }
    });
}

// Handle UDP messages from iOS App
udpServer.on('message', (msg, rinfo) => {
    // We expect exactly 26 bytes:
    // 6 Floats (4 bytes each) = 24 bytes
    // 1 UInt16 (2 bytes) = 2 bytes
    if (msg.length < 26) return;

    try {
        // 1. Read Analog Sticks & Triggers (Little Endian)
        const leftX = msg.readFloatLE(0);
        const leftY = msg.readFloatLE(4);
        const rightX = msg.readFloatLE(8);
        const rightY = msg.readFloatLE(12);
        const leftTrigger = msg.readFloatLE(16);
        const rightTrigger = msg.readFloatLE(20);

        // 2. Read Button Bitmask
        const buttons = msg.readUInt16LE(24);

        // 3. Construct JSON object for Chrome Extension
        // Matching the structure expected by inject.js
        const state = {
            leftStickX: leftX,
            leftStickY: leftY, // Inversion handled by client or extension if needed
            rightStickX: rightX,
            rightStickY: rightY,
            leftTrigger: leftTrigger,
            rightTrigger: rightTrigger,

            // Decode Buttons from Bits
            buttonA: (buttons & (1 << 0)) ? 1 : 0,
            buttonB: (buttons & (1 << 1)) ? 1 : 0,
            buttonX: (buttons & (1 << 2)) ? 1 : 0,
            buttonY: (buttons & (1 << 3)) ? 1 : 0,

            leftBumper: (buttons & (1 << 4)) ? 1 : 0,
            rightBumper: (buttons & (1 << 5)) ? 1 : 0,

            buttonBack: (buttons & (1 << 6)) ? 1 : 0,
            buttonStart: (buttons & (1 << 7)) ? 1 : 0,
            buttonGuide: (buttons & (1 << 8)) ? 1 : 0,

            leftStickClick: (buttons & (1 << 9)) ? 1 : 0,
            rightStickClick: (buttons & (1 << 10)) ? 1 : 0,

            dpadUp: (buttons & (1 << 11)) ? 1 : 0,
            dpadDown: (buttons & (1 << 12)) ? 1 : 0,
            dpadLeft: (buttons & (1 << 13)) ? 1 : 0,
            dpadRight: (buttons & (1 << 14)) ? 1 : 0,
        };

        // Send to Chrome Extension
        broadcast(state);

    } catch (e) {
        console.error("Packet Error:", e);
    }
});

udpServer.bind(UDP_PORT);