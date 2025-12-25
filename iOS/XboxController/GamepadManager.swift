import Foundation
import Network
import SwiftUI
import Combine
import CoreMotion

// The Data Structure (Internal only now)
struct GamepadPacket {
    var leftStickX: Float = 0
    var leftStickY: Float = 0
    var rightStickX: Float = 0
    var rightStickY: Float = 0
    var leftTrigger: Float = 0
    var rightTrigger: Float = 0
    
    // Buttons
    var buttonA: Bool = false
    var buttonB: Bool = false
    var buttonX: Bool = false
    var buttonY: Bool = false
    var leftBumper: Bool = false
    var rightBumper: Bool = false
    var buttonBack: Bool = false
    var buttonStart: Bool = false
    var buttonGuide: Bool = false
    var leftStickClick: Bool = false
    var rightStickClick: Bool = false
    
    // D-Pad
    var dpadUp: Bool = false
    var dpadDown: Bool = false
    var dpadLeft: Bool = false
    var dpadRight: Bool = false
}

class GamepadManager: ObservableObject {
    @Published var ipAddress: String = "192.168.1.3" // <--- CHECK YOUR MAC IP
    @Published var isConnected: Bool = false
    @Published var useGyro: Bool = false
    
    private var connection: NWConnection?
    var packet = GamepadPacket()
    private let motionManager = CMMotionManager()
    private var timer: Timer?
    
    func connect() {
        let host = NWEndpoint.Host(ipAddress)
        let port = NWEndpoint.Port(integerLiteral: 8080)
        connection = NWConnection(host: host, port: port, using: .udp)
        connection?.start(queue: .global())
        
        DispatchQueue.main.async { self.isConnected = true }
        
        startGyro()
        
        // --- LOW LATENCY MODE (120Hz) ---
        // 0.008 seconds = ~125 times per second
        timer = Timer.scheduledTimer(withTimeInterval: 0.008, repeats: true) { _ in
            self.sendBinaryPacket()
        }
    }
    
    private func startGyro() {
        if motionManager.isDeviceMotionAvailable {
            motionManager.deviceMotionUpdateInterval = 0.016
            motionManager.startDeviceMotionUpdates(to: .main) { [weak self] (data, error) in
                guard let self = self, let data = data, self.useGyro else { return }
                
                // Gyro Steering Logic
                let steerSens: Float = 1.5
                let tiltX = Float(data.attitude.roll) * steerSens
                self.packet.leftStickX = self.clamp(tiltX + self.packet.leftStickX)
            }
        }
    }
    
    private func clamp(_ value: Float) -> Float {
        return max(-1.0, min(1.0, value))
    }
    
    func sendInput(modifier: (inout GamepadPacket) -> Void) {
        modifier(&packet)
    }
    
    // --- THE MAGIC: BINARY PACKING ---
    private func sendBinaryPacket() {
        var data = Data()
        
        // 1. Write Sticks & Triggers (4 bytes each)
        withUnsafeBytes(of: packet.leftStickX) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: packet.leftStickY) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: packet.rightStickX) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: packet.rightStickY) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: packet.leftTrigger) { data.append(contentsOf: $0) }
        withUnsafeBytes(of: packet.rightTrigger) { data.append(contentsOf: $0) }
        
        // 2. Write Buttons as a "Bitmask" (2 bytes total)
        // We pack 16 boolean buttons into a single integer
        var buttonMask: UInt16 = 0
        if packet.buttonA { buttonMask |= 1 << 0 }
        if packet.buttonB { buttonMask |= 1 << 1 }
        if packet.buttonX { buttonMask |= 1 << 2 }
        if packet.buttonY { buttonMask |= 1 << 3 }
        if packet.leftBumper { buttonMask |= 1 << 4 }
        if packet.rightBumper { buttonMask |= 1 << 5 }
        if packet.buttonBack { buttonMask |= 1 << 6 }
        if packet.buttonStart { buttonMask |= 1 << 7 }
        if packet.buttonGuide { buttonMask |= 1 << 8 }
        if packet.leftStickClick { buttonMask |= 1 << 9 }
        if packet.rightStickClick { buttonMask |= 1 << 10 }
        if packet.dpadUp { buttonMask |= 1 << 11 }
        if packet.dpadDown { buttonMask |= 1 << 12 }
        if packet.dpadLeft { buttonMask |= 1 << 13 }
        if packet.dpadRight { buttonMask |= 1 << 14 }
        
        withUnsafeBytes(of: buttonMask) { data.append(contentsOf: $0) }
        
        // Send the raw energy
        connection?.send(content: data, completion: .contentProcessed { _ in })
    }
}
