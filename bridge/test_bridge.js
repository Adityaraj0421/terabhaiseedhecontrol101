const dgram = require('dgram');
const WebSocket = require('ws');

// Configuration
const BRIDGE_WS_URL = 'ws://localhost:3000';
const BRIDGE_UDP_PORT = 8080;

// 1. Start WebSocket Client (mimicking Chrome Extension)
const ws = new WebSocket(BRIDGE_WS_URL);

ws.on('open', () => {
    console.log('✅ WebSocket Client Connected');

    // 2. Send UDP Packet (mimicking iOS App)
    sendMockUdpPacket();
});

ws.on('message', (data) => {
    console.log('✅ Received WebSocket Message from Bridge:');
    const parsed = JSON.parse(data);
    console.log(parsed);

    // Simple validation
    if (parsed.buttonA === 1 && parsed.leftStickX > 0.5) {
        console.log('🎉 TEST PASSED: Bridge correctly forwarded and parsed data.');
        process.exit(0);
    } else {
        console.error('❌ TEST FAILED: Data mismatch.');
        process.exit(1);
    }
});

function sendMockUdpPacket() {
    const client = dgram.createSocket('udp4');

    // Create a 26-byte buffer
    const buffer = Buffer.alloc(26);

    // Write Sticks (Floats)
    buffer.writeFloatLE(0.75, 0); // LeftX
    buffer.writeFloatLE(-0.5, 4); // LeftY
    buffer.writeFloatLE(0.1, 8);  // RightX
    buffer.writeFloatLE(0.2, 12); // RightY
    buffer.writeFloatLE(0.0, 16); // LeftTrigger
    buffer.writeFloatLE(1.0, 20); // RightTrigger

    // Write Buttons (UInt16)
    // 1 (Button A) | 16 (Left Shoulder) = 17
    buffer.writeUInt16LE(17, 24);

    console.log('📤 Sending Mock UDP Packet...');
    client.send(buffer, BRIDGE_UDP_PORT, 'localhost', (err) => {
        if (err) console.error(err);
        client.close();
    });
}
