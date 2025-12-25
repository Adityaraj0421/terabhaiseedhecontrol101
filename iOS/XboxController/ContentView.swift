import SwiftUI
import AudioToolbox
import CoreHaptics

// --- HELPERS ---
func playClickSound() {
    AudioServicesPlaySystemSound(1104)
}

class RumbleEngine {
    private var engine: CHHapticEngine?
    private var player: CHHapticAdvancedPatternPlayer?
    init() { try? engine = CHHapticEngine(); try? engine?.start() }
    func setRumble(intensity: Float) {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        if intensity <= 0.01 { try? player?.stop(atTime: CHHapticTimeImmediate); player = nil; return }
        if let player = player {
            let param = CHHapticDynamicParameter(parameterID: .hapticIntensityControl, value: intensity, relativeTime: 0)
            try? player.sendParameters([param], atTime: 0); return
        }
        let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.4)
        ], relativeTime: 0, duration: 100)
        do { player = try engine?.makeAdvancedPlayer(with: try CHHapticPattern(events: [event], parameters: [])); try player?.start(atTime: CHHapticTimeImmediate) } catch {}
    }
}

// --- MAIN VIEW ---
struct ContentView: View {
    @StateObject var manager = GamepadManager()
    
    var body: some View {
        if manager.isConnected {
            TabView {
                StandardControllerView().environmentObject(manager)
                    .tabItem { Label("Standard", systemImage: "gamecontroller") }
                
                F1ControllerView().environmentObject(manager)
                    .tabItem { Label("F1 Pro", systemImage: "steeringwheel") }
            }
            .accentColor(.red)
            .statusBar(hidden: true)
        } else {
            // Connection Screen
            ZStack {
                Color.black.edgesIgnoringSafeArea(.all)
                VStack(spacing: 20) {
                    Image(systemName: "network").font(.system(size: 60)).foregroundColor(.blue)
                    Text("XBOX BRIDGE").font(.largeTitle).bold().foregroundColor(.white)
                    TextField("Mac IP", text: $manager.ipAddress)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .keyboardType(.numbersAndPunctuation)
                        .frame(width: 200)
                        .multilineTextAlignment(.center)
                    Button("CONNECT") { manager.connect() }
                        .padding().background(Color.blue).foregroundColor(.white).cornerRadius(10)
                }
            }
        }
    }
}

// ==========================================
// LAYOUT 1: STANDARD (WIDE TRIGGERS)
// ==========================================
struct StandardControllerView: View {
    @EnvironmentObject var mgr: GamepadManager
    
    // SENSITIVITY STATE
    @State private var sensitivity: Float = 1.0
    var sensColor: Color {
        if sensitivity < 0.8 { return .green }
        if sensitivity > 1.2 { return .red }
        return .blue
    }
    
    var body: some View {
        HStack(spacing: 0) {
            // ================= LEFT HALF =================
            ZStack {
                // Background: Move Stick
                FloatingJoystick { x, y in
                    mgr.sendInput { p in p.leftStickX = x; p.leftStickY = y }
                }
                
                // Foreground: Buttons
                VStack {
                    VStack(spacing: 8) {
                        BumperBtn(title: "LB") { v in mgr.sendInput { $0.leftBumper = v } }
                        // NEW WIDE TRIGGER (Left)
                        WideTrigger(title: "LT", color: .blue) { v in mgr.sendInput { $0.leftTrigger = v } }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    Spacer()
                    
                    DPadView(mgr: mgr)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.bottom, 20)
                }
                .padding(.leading, 30).padding(.top, 20)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            // ================= CENTER =================
            VStack(spacing: 20) {
                Spacer()
                HStack {
                    SystemBtn(icon: "rectangle.on.rectangle") { v in mgr.sendInput { $0.buttonBack = v } }
                    SystemBtn(icon: "line.3.horizontal") { v in mgr.sendInput { $0.buttonStart = v } }
                }
                
                // Sensitivity Button
                Button(action: {
                    if sensitivity == 1.0 { sensitivity = 0.5 }
                    else if sensitivity == 0.5 { sensitivity = 1.5 }
                    else { sensitivity = 1.0 }
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                }) {
                    VStack(spacing: 2) {
                        Text("SENS").font(.system(size: 10, weight: .bold))
                        Text("\(String(format: "%.1f", sensitivity))x").font(.system(size: 14, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(width: 60, height: 40)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(sensColor.opacity(0.8))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.5)))
                    )
                }
                
                Circle().fill(Color(white: 0.2)).frame(width: 50).overlay(Image(systemName: "xbox.logo").foregroundColor(.white))
                    .onTapGesture { mgr.sendInput { $0.buttonGuide = true }; DispatchQueue.main.asyncAfter(deadline: .now()+0.1) { mgr.sendInput { $0.buttonGuide = false } } }
                Spacer()
            }
            .frame(width: 80)

            // ================= RIGHT HALF =================
            ZStack {
                // Background: Aim Stick
                FloatingJoystick { x, y in
                    let finalX = max(-1.0, min(1.0, x * sensitivity))
                    let finalY = max(-1.0, min(1.0, y * sensitivity))
                    mgr.sendInput { p in p.rightStickX = finalX; p.rightStickY = finalY }
                }
                
                // Foreground: Buttons
                VStack {
                    VStack(spacing: 8) {
                        BumperBtn(title: "RB") { v in mgr.sendInput { $0.rightBumper = v } }
                        // NEW WIDE TRIGGER (Right)
                        WideTrigger(title: "RT", color: .blue) { v in mgr.sendInput { $0.rightTrigger = v } }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    
                    Spacer()
                    
                    ZStack {
                        ActionBtn(label: "Y", color: .yellow) { v in mgr.sendInput { $0.buttonY = v } }.offset(y: -50)
                        ActionBtn(label: "X", color: .blue)   { v in mgr.sendInput { $0.buttonX = v } }.offset(x: -50)
                        ActionBtn(label: "B", color: .red)    { v in mgr.sendInput { $0.buttonB = v } }.offset(x: 50)
                        ActionBtn(label: "A", color: .green)  { v in mgr.sendInput { $0.buttonA = v } }.offset(y: 50)
                    }
                    .frame(width: 150, height: 150)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.bottom, 20)
                }
                .padding(.trailing, 30).padding(.top, 20)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(white: 0.05).edgesIgnoringSafeArea(.all))
        .onAppear { mgr.useGyro = false }
    }
}

// ==========================================
// LAYOUT 2: F1 PRO WHEEL
// ==========================================
struct F1ControllerView: View {
    @EnvironmentObject var mgr: GamepadManager
    @State private var steeringVal: Float = 0.0
    let rumble = RumbleEngine()
    
    var body: some View {
        ZStack {
            HStack(spacing: 0) {
                Color.white.opacity(0.001).onTapGesture {
                    mgr.sendInput { $0.buttonX = true }; playClickSound()
                    DispatchQueue.main.asyncAfter(deadline: .now()+0.1) { mgr.sendInput { $0.buttonX = false } }
                }
                Spacer()
                Color.white.opacity(0.001).onTapGesture {
                    mgr.sendInput { $0.buttonA = true }; playClickSound()
                    DispatchQueue.main.asyncAfter(deadline: .now()+0.1) { mgr.sendInput { $0.buttonA = false } }
                }
            }
            VStack {
                ZStack {
                    RoundedRectangle(cornerRadius: 2).fill(Color.gray.opacity(0.3)).frame(height: 10).frame(maxWidth: .infinity)
                    Rectangle().fill(Color.red).frame(width: 20, height: 15).offset(x: CGFloat(steeringVal) * 150)
                }.padding(.horizontal, 50).padding(.top, 20)
                Spacer()
                HStack(spacing: 40) {
                    VStack(spacing: 30) {
                        F1Trigger(title: "BRAKE", color: .red) { v in mgr.sendInput { $0.leftTrigger = v } }
                        VirtualJoystick(size: 160, isRacingMode: true) { x, y in
                            mgr.sendInput { p in p.leftStickX = x; p.leftStickY = y }
                            steeringVal = x
                        }
                    }.frame(width: 200)
                    Spacer()
                    VStack(spacing: 20) {
                        HStack(spacing: 40) {
                            WheelButton(title: "DRS", color: .green) { v in mgr.sendInput { $0.buttonY = v } }
                            WheelButton(title: "ERS", color: .red) { v in mgr.sendInput { $0.leftBumper = v } }
                        }
                        Button(action: { mgr.useGyro.toggle() }) {
                            Text(mgr.useGyro ? "GYRO: ON" : "GYRO: OFF").font(.caption).bold().padding(8)
                                .background(mgr.useGyro ? Color.blue : Color.gray).foregroundColor(.white).cornerRadius(5)
                        }
                        HStack(spacing: 30) {
                            SystemBtn(icon: "rectangle.on.rectangle") { v in mgr.sendInput { $0.buttonBack = v } }
                            SystemBtn(icon: "line.3.horizontal") { v in mgr.sendInput { $0.buttonStart = v } }
                        }
                    }
                    Spacer()
                    VStack(spacing: 30) {
                        F1Trigger(title: "GAS", color: .green) { v in
                            mgr.sendInput { $0.rightTrigger = v }
                            rumble.setRumble(intensity: v * 0.8)
                        }
                        VirtualJoystick(size: 100, isRacingMode: false) { x, y in mgr.sendInput { p in p.rightStickX = x; p.rightStickY = y } }
                    }.frame(width: 200)
                }.padding(20)
            }
        }
        .background(Color(white: 0.1).edgesIgnoringSafeArea(.all))
        .onAppear { mgr.useGyro = true }
    }
}

// ==========================================
// COMPONENTS
// ==========================================

// --- NEW WIDE TRIGGER (HORIZONTAL FILL) ---
struct WideTrigger: View {
    let title: String
    let color: Color
    let onChange: (Float) -> Void
    @State private var progress: CGFloat = 0.0
    
    var body: some View {
        ZStack(alignment: .leading) {
            // Background
            RoundedRectangle(cornerRadius: 8).fill(Color(white: 0.2))
            
            // Progress Fill (Horizontal)
            RoundedRectangle(cornerRadius: 8)
                .fill(color)
                .frame(width: progress * 90) // Match width below
            
            // Label
            HStack {
                Text(title).bold().foregroundColor(.white).padding(.leading, 10)
                Spacer()
            }
        }
        .frame(width: 90, height: 45) // Wide and Short
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.3), lineWidth: 1))
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { val in
                    let width = 90.0
                    // Calculate horizontal progress
                    let p = min(max(0, val.location.x / width), 1.0)
                    progress = p
                    onChange(Float(p))
                }
                .onEnded { _ in
                    withAnimation(.easeOut(duration: 0.1)) { progress = 0.0 }
                    onChange(0)
                }
        )
    }
}

struct FloatingJoystick: View {
    var onChange: (Float, Float) -> Void
    @State private var startPos: CGPoint = .zero
    @State private var currentPos: CGPoint = .zero
    @State private var isActive = false
    let maxRadius: CGFloat = 100
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.white.opacity(0.001)
                    .gesture(DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            if !isActive {
                                startPos = value.startLocation; currentPos = value.startLocation; isActive = true
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            }
                            let vector = CGVector(dx: value.translation.width, dy: value.translation.height)
                            let distance = sqrt(vector.dx * vector.dx + vector.dy * vector.dy)
                            var x = vector.dx; var y = vector.dy
                            if distance > maxRadius {
                                let angle = atan2(vector.dy, vector.dx)
                                x = cos(angle) * maxRadius; y = sin(angle) * maxRadius
                            }
                            currentPos = CGPoint(x: startPos.x + x, y: startPos.y + y)
                            var normX = Float(x / maxRadius); var normY = Float(y / maxRadius)
                            if abs(normX) < 0.1 { normX = 0 }; if abs(normY) < 0.1 { normY = 0 }
                            onChange(normX, normY)
                        }
                        .onEnded { _ in isActive = false; onChange(0, 0) })
                
                if isActive {
                    ZStack {
                        Circle().stroke(Color.white.opacity(0.3), lineWidth: 2).frame(width: maxRadius * 2, height: maxRadius * 2).position(startPos)
                        Circle().fill(Color.white.opacity(0.8)).frame(width: 60, height: 60).position(currentPos)
                    }
                }
            }
        }
    }
}

struct VirtualJoystick: View {
    var size: CGFloat = 150
    var isRacingMode: Bool = false
    var onChange: (Float, Float) -> Void
    @State private var position: CGSize = .zero
    let warningHaptic = UIImpactFeedbackGenerator(style: .rigid)
    
    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.1), lineWidth: 4).frame(width: size, height: size)
            Circle().fill(Color.white.opacity(0.8)).frame(width: size * 0.4, height: size * 0.4).offset(position)
                .gesture(DragGesture().onChanged { value in
                        let radius = size / 2
                        let vector = CGVector(dx: value.translation.width, dy: value.translation.height)
                        let distance = sqrt(vector.dx * vector.dx + vector.dy * vector.dy)
                        var x = vector.dx; var y = vector.dy
                        if distance > radius {
                            let angle = atan2(vector.dy, vector.dx)
                            x = cos(angle) * radius; y = sin(angle) * radius
                        }
                        self.position = CGSize(width: x, height: y)
                        var normX = Float(x / radius); var normY = Float(y / radius)
                        if isRacingMode {
                            normX = normX * abs(normX); normY = normY * abs(normY)
                            if abs(normX) > 0.9 { warningHaptic.impactOccurred(intensity: 0.8) }
                        }
                        onChange(normX, normY)
                    }.onEnded { _ in withAnimation(.spring()) { self.position = .zero }; onChange(0, 0) })
        }.frame(width: size, height: size)
    }
}

struct ActionBtn: View {
    let label: String; let color: Color; let action: (Bool) -> Void
    @State private var isPressed = false
    let pressHaptic = UIImpactFeedbackGenerator(style: .heavy)
    let releaseHaptic = UIImpactFeedbackGenerator(style: .rigid)
    
    var body: some View {
        Circle().fill(LinearGradient(colors: [Color(white: 0.2), Color(white: 0.1)], startPoint: .top, endPoint: .bottom))
            .frame(width: 60, height: 60)
            .overlay(Circle().stroke(isPressed ? color : color.opacity(0.3), lineWidth: 3))
            .overlay(Text(label).font(.title2).bold().foregroundColor(isPressed ? color : .white))
            .scaleEffect(isPressed ? 0.92 : 1.0)
            .simultaneousGesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in if !isPressed { playClickSound(); pressHaptic.impactOccurred(intensity: 1.0); isPressed = true; action(true) } }
                .onEnded { _ in releaseHaptic.impactOccurred(intensity: 0.7); isPressed = false; action(false) })
    }
}

struct BumperBtn: View {
    let title: String; let action: (Bool) -> Void
    var body: some View {
        RoundedRectangle(cornerRadius: 8).fill(Color(white: 0.2))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.3), lineWidth: 1))
            .overlay(Text(title).bold().foregroundColor(.white))
            .frame(width: 90, height: 35) // Match Width of WideTrigger
            .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in action(true) }.onEnded { _ in action(false) })
    }
}

struct F1Trigger: View {
    let title: String; let color: Color; let onChange: (Float) -> Void; @State private var progress: CGFloat = 0.0
    let notchHaptic = UIImpactFeedbackGenerator(style: .rigid); @State private var lastNotch: Int = 0
    var body: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.5))
            RoundedRectangle(cornerRadius: 8).fill(LinearGradient(colors: [color.opacity(0.6), color], startPoint: .bottom, endPoint: .top)).frame(height: progress * 140)
            VStack(spacing: 35) { Divider(); Divider(); Divider() }.padding(.vertical, 20)
            Text(title).font(.caption).bold().foregroundColor(.white).padding(5)
        }
        .frame(width: 80, height: 140)
        .gesture(DragGesture(minimumDistance: 0).onChanged { val in
            let p = min(max(0, 1.0 - (val.location.y / 140)), 1.0); progress = p; onChange(Float(p))
            let currentNotch = Int(p * 4); if currentNotch != lastNotch { notchHaptic.impactOccurred(intensity: 0.7); lastNotch = currentNotch }
        }.onEnded { _ in withAnimation { progress = 0.0 }; onChange(0); lastNotch = 0 })
    }
}

struct WheelButton: View {
    let title: String; let color: Color; let action: (Bool) -> Void
    var body: some View { Circle().strokeBorder(color, lineWidth: 3).background(Circle().fill(color.opacity(0.2))).frame(width: 80, height: 80).overlay(Text(title).font(.title3).bold().foregroundColor(.white)).simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in action(true) }.onEnded { _ in action(false) }) }
}

struct SystemBtn: View {
    let icon: String; let action: (Bool) -> Void
    var body: some View { Image(systemName: icon).font(.system(size: 20)).foregroundColor(.gray).frame(width: 40, height: 40).background(Circle().fill(Color.white.opacity(0.1))).simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in action(true) }.onEnded { _ in action(false) }) }
}

struct DPadView: View {
    var mgr: GamepadManager
    var body: some View { ZStack { Circle().fill(Color(white: 0.1)).frame(width: 120); Image(systemName: "plus.circle.fill").resizable().foregroundColor(.gray).frame(width: 120, height: 120) }.gesture(DragGesture(minimumDistance: 0).onChanged { val in let x = val.location.x - 60; let y = val.location.y - 60; mgr.sendInput { p in p.dpadRight = x > 20; p.dpadLeft = x < -20; p.dpadDown = y > 20;  p.dpadUp = y < -20 } }.onEnded { _ in mgr.sendInput { p in p.dpadRight=false; p.dpadLeft=false; p.dpadDown=false; p.dpadUp=false } }) }
}
