# 🎮 Tera Bhai Seedhe Control (Xbox Bridge)

**Turn your iPhone into a fully functional Xbox Controller for Mac Cloud Gaming.**

This project allows you to use your iOS device as a virtual Xbox 360 controller to play Xbox Cloud Gaming (xCloud) on your Mac. It bridges the gap between your phone and the browser using a custom Node.js server and Chrome Extension.

## 🚀 How It Works

The system consists of three main components working in harmony:

1. **iOS App (Sender)**: Captures touch inputs (joysticks, buttons) and sends them as high-speed UDP packets to your Mac.
2. **Bridge Server (Node.js)**: Listens for UDP packets from the phone, parses the raw binary data, and converts it into a standardized JSON format. It then broadcasts this state via WebSocket.
3. **Chrome Extension (Injector)**: Connects to the Bridge Server via WebSocket. It injects a virtual Gamepad API into the browser page, tricking Xbox Cloud Gaming into thinking a real controller is connected.

```mermaid
sequenceDiagram
    participant iOS as iOS App
    participant Bridge as Bridge Server (Mac)
    participant Ext as Chrome Extension
    participant XCloud as Xbox Cloud Gaming

    iOS->>Bridge: UDP Packet (Input Data)
    Bridge->>Ext: WebSocket JSON (Controller State)
    Ext->>XCloud: Gamepad API Injection
```

## 🛠️ Prerequisites

- **Mac** with Node.js installed.
- **iPhone** running iOS 15.0 or later.
- **Google Chrome** or any Chromium-based browser (Edge, Brave).
- **Xcode** in order to build and install the iOS app.

## 📦 Installation

### 1. The Bridge Server

This is the heart of the operation running on your Mac.

1. Open Terminal.
2. Navigate to the `bridge` directory.

    ```bash
    cd bridge
    ```

3. Install dependencies.

    ```bash
    npm install
    ```

### 2. The Chrome Extension

This injects the controller into the browser.

1. Open Chrome and go to `chrome://extensions`.
2. Enable **Developer mode** (top right toggle).
3. Click **Load unpacked**.
4. Select the `extension` folder from this project.
5. Copy the **Extension ID** generated (e.g., `abcdefghijkl...`).
6. Open `bridge/server.js` (optional) or just ensure the ports match (default is WebSocket port 3000).

### 3. The iOS App

1. Open `iOS/XboxController.xcodeproj` in Xcode.
2. Connect your iPhone via USB.
3. Select your device as the build target.
4. Open `GamepadManager.swift` (or the settings config within the app if available) and **update the IP Address** to your Mac's local IP (e.g., `192.168.1.x`).
    - *Tip: Run `ipconfig getifaddr en0` in Terminal to find your Mac's IP.*
5. Build and install the app on your phone (`Cmd + R`).

## 🎮 How to Play

1. **Start the Bridge Server**:
    Run the following command in the `bridge` directory:

    ```bash
    npm start
    ```

    *You should see:*
    > 📡 WebSocket server running on port 3000
    > 🔌 UDP server listening on port 8080

2. **Open Xbox Cloud Gaming**:
    Go to [xbox.com/play](https://www.xbox.com/play) in Chrome.

3. **Launch the iOS App**:
    Open the app on your phone. It will immediately start sending data to the IP you configured.

4. **Connect**:
    - If everything is working, the Bridge Server logs might show connections.
    - The Chrome Extension automatically listens for the bridge.
    - Start a game on xCloud. The UI should change from "Touch Controls" to "Controller Connected".

## 🔧 Troubleshooting

- **"Controller disconnected"**: Ensure your phone and Mac are on the **same Wi-Fi network**.
- **Port Conflicts**: If `npm start` fails with `EADDRINUSE`, another process is using port 3000 or 8080. Kill it or change the ports in `bridge/server.js` and `extension/inject.js`.
- **Input Lag**: UDP is fast, but bad Wi-Fi can cause jitter. Use 5GHz Wi-Fi for best results.
- **Wrong IP**: If your Mac's IP changes (DHCP), you must update the IP in the iOS app code and reinstall/restart it.

## 📂 Project Structure

- `/bridge`: Node.js server (UDP -> WebSocket).
- `/extension`: Chrome Extension source code.
- `/iOS`: Native Swift iOS application.

---
*Created with ❤️ by Aditya Raj.*
