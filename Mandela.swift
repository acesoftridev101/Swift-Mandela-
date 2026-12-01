import SwiftUI
import Combine
import AVFoundation

enum BroadcastPhase {
    case chaos       // 0:00 -> 0:30 (30s)
    case tvStatic    // 0:30 -> 0:40 (10s)
    case deleting    // 0:40 -> 10:40 (10m = 600s)
    case shaking     // 10:40 -> 15:40 (5m = 300s)
    case giantFaces  // 15:40 -> 16:10 (30s total: 3 full-screen faces x 10s each)
    case finished    // 16:10+
}

struct AlternateSpawn: Identifiable {
    let id = UUID()
    let offset: CGSize
    let type: Int
    let scale: CGFloat
}

struct ContentView: View {
    @State private var elapsedSeconds: Double = 0
    @State private var phase: BroadcastPhase = .chaos
    @State private var isInverted = false
    @State private var glitchOffset: CGSize = .zero
    @State private var meltOffsets: [CGFloat] = Array(repeating: 0, count: 25)
    @State private var errorPopups: [(offset: CGSize, msg: String)] = []
    @State private var faces: [AlternateSpawn] = []
    @State private var staticSeed = 0
    @State private var deletedFiles: [String] = []
    @State private var deletionProgress: Double = 0
    @State private var currentGiantFaceType = 0
    @State private var desktopIcons = ["My Computer", "Intruder.png", "M.A.D.exe", "Evidence_04.mp4", "System32", "Users"]
    @StateObject private var bytebeat = BytebeatEngine()
    
    let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
    let mandelaAlerts = ["NOTHING IS WORTH THE RISK", "OPEN YOUR EYES", "IT FOLLOWED ME HOME", "AN ALTERNATE IS NEARBY", "DO NOT LOOK AT IT"]
    let systemFiles = ["C:\\WINDOWS\\System32\\hal.dll", "C:\\WINDOWS\\System32\\ntoskrnl.exe", "C:\\Users\\Admin\\Desktop\\Intruder.png", "C:\\WINDOWS\\explorer.exe", "C:\\WINDOWS\\winlogon.exe", "C:\\Boot\\BCD", "C:\\WINDOWS\\System32\\gdi32.dll", "C:\\Users\\Admin\\Documents\\Evidence.mp4"]
    
    var body: some View {
        ZStack(alignment: .center) {
            if phase == .tvStatic {
                StaticNoiseView(seed: staticSeed).ignoresSafeArea()
            } else {
                desktopContent
                    .saturation(phase == .chaos || phase == .giantFaces ? 0.0 : 0.6)
                    .contrast(phase == .chaos || phase == .giantFaces ? 2.6 : 1.2)
                    .offset(glitchOffset)
                    .modifier(ConditionalInvert(isInverted: isInverted))
            }
            CRTOverlay(isActive: phase != .finished).ignoresSafeArea().allowsHitTesting(false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .onAppear { startBroadcast() }  
        .onReceive(timer) { _ in
            guard phase != .finished else { return }
            elapsedSeconds += 0.05
            updateTimeline()
        }
        .onDisappear { bytebeat.stop() }
    }
    func updateTimeline() {
        if elapsedSeconds >= 970 {
            phase = .finished
            glitchOffset = .zero
            isInverted = false
            bytebeat.stop()
        } else if elapsedSeconds >= 940 {
            if phase != .giantFaces {
                phase = .giantFaces
                glitchOffset = .zero
                isInverted = false
                bytebeat.mode = .mandela
            }
            let faceTime = elapsedSeconds - 940
            currentGiantFaceType = min(2, Int(faceTime / 10.0))
            glitchOffset = CGSize(width: CGFloat.random(in: -4...4), height: CGFloat.random(in: -3...3))
        } else if elapsedSeconds >= 640 {
            if phase != .shaking {
                phase = .shaking
                bytebeat.mode = .staticNoise
            }
            glitchOffset = CGSize(width: CGFloat.random(in: -28...28), height: CGFloat.random(in: -22...22))
            if Int(elapsedSeconds * 20) % 4 == 0 { isInverted.toggle() }
        } else if elapsedSeconds >= 40 {
            if phase != .deleting {
                phase = .deleting
                isInverted = false
                glitchOffset = .zero
                faces.removeAll()
                errorPopups.removeAll()
                bytebeat.mode = .drone
            }
            deletionProgress = min(1.0, (elapsedSeconds - 40) / 600.0)
            if Int(elapsedSeconds * 20) % 6 == 0 {
                if !desktopIcons.isEmpty { desktopIcons.removeLast() }
                deletedFiles.append("Deleting: \(systemFiles.randomElement()!)")
                if deletedFiles.count > 12 { deletedFiles.removeFirst() }
            }
        } else if elapsedSeconds >= 30 {
            if phase != .tvStatic {
                phase = .tvStatic
                bytebeat.mode = .staticNoise
            }
            staticSeed += 1
        } else {
            for i in 0..<meltOffsets.count {
                meltOffsets[i] += CGFloat.random(in: 3...15)
                if meltOffsets[i] > 900 { meltOffsets[i] = 0 }
            }
            glitchOffset = CGSize(width: CGFloat.random(in: -10...10), height: CGFloat.random(in: -6...6))
            if Bool.random() { isInverted.toggle() }
            if errorPopups.count < 20 {
                errorPopups.append((offset: CGSize(width: CGFloat.random(in: -260...260), height: CGFloat.random(in: -220...220)), msg: mandelaAlerts.randomElement()!))
            }
            if faces.count < 10 && Bool.random() {
                faces.append(AlternateSpawn(offset: CGSize(width: CGFloat.random(in: -240...240), height: CGFloat.random(in: -200...200)), type: Int.random(in: 0...2), scale: CGFloat.random(in: 1.2...2.1)))
            }
        }
    }
    
    var desktopContent: some View {
        ZStack(alignment: .center) {
            Color(red: 0.04, green: 0.08, blue: 0.12).ignoresSafeArea()
            
            VStack(alignment: .leading, spacing: 18) {
                ForEach(desktopIcons, id: \.self) { name in
                    DesktopIcon(name: name, systemImage: "doc.fill")
                }
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).padding(24)
            
            if phase == .chaos {
                MandelaFaceView(type: 0).frame(width: 520, height: 600).opacity(0.65).scaleEffect(isInverted ? 1.15 : 0.95)
                ForEach(faces) { face in
                    MandelaFaceView(type: face.type).frame(width: 240, height: 300).scaleEffect(face.scale).offset(face.offset)
                }
                ForEach(0..<errorPopups.count, id: \.self) { i in
                    FakeErrorBox(message: errorPopups[i].msg).offset(errorPopups[i].offset)
                }
                HStack(spacing: 0) {
                    ForEach(0..<meltOffsets.count, id: \.self) { i in
                        Rectangle().fill(Color.black.opacity(0.8)).offset(y: meltOffsets[i])
                    }
                }.ignoresSafeArea().allowsHitTesting(false)
            } else if phase == .deleting {
                DeletionDialogView(progress: deletionProgress, logs: deletedFiles, remainingSeconds: max(0, 640 - Int(elapsedSeconds)))
            } else if phase == .shaking {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 70)).foregroundColor(.white)
                    Text("FATAL SYSTEM ERROR // 0x000000MND").font(.title2.monospaced().bold()).foregroundColor(.white)
                }
                .padding(30).background(Color.black.opacity(0.85)).border(Color.white, width: 3)
            } else if phase == .giantFaces {
                Color.black.ignoresSafeArea()
                MandelaFaceView(type: currentGiantFaceType)
                    .frame(width: 240, height: 300)
                    .scaleEffect(3.1)
            } else if phase == .finished {
                Color.black.ignoresSafeArea()
                Text("NO SIGNAL // BROADCAST ENDED").font(.title.monospaced().bold()).foregroundColor(.white)
            }
            
            VStack {
                Spacer()
                HStack {
                    Button(action: startBroadcast) {
                        Text("Restart (16:10)").font(.caption.bold()).padding(.horizontal, 10).padding(.vertical, 6).background(Color(white: 0.75)).foregroundColor(.black).border(Color.white, width: 2)
                    }
                    Spacer()
                    Text(formatTime(elapsedSeconds)).font(.caption.monospaced().bold()).foregroundColor(.black).padding(.horizontal, 8)
                }.padding(6).background(Color(white: 0.65))
            }
        }
    }
    
    func startBroadcast() {
        elapsedSeconds = 0; phase = .chaos; isInverted = false; glitchOffset = .zero
        meltOffsets = Array(repeating: 0, count: 25); errorPopups.removeAll(); faces.removeAll()
        deletedFiles.removeAll(); deletionProgress = 0; currentGiantFaceType = 0
        desktopIcons = ["My Computer", "Intruder.png", "M.A.D.exe", "Evidence_04.mp4", "System32", "Users"]
        bytebeat.mode = .mandela; bytebeat.start()
    }
    
    func formatTime(_ sec: Double) -> String {
        let m = Int(sec) / 60; let s = Int(sec) % 60
        return String(format: "%02d:%02d / 16:10", m, s)
    }
}

struct StaticNoiseView: View {
    let seed: Int
    var body: some View {
        Canvas { context, size in
            let blockSize: CGFloat = 8
            let cols = Int(size.width / blockSize) + 1
            let rows = Int(size.height / blockSize) + 1
            for r in 0..<rows {
                for c in 0..<cols {
                    let hash = (r &* 73856093) ^ (c &* 19349663) ^ (seed &* 83492791)
                    let shade = Double(abs(hash % 256)) / 255.0
                    let rect = CGRect(x: CGFloat(c) * blockSize, y: CGFloat(r) * blockSize, width: blockSize, height: blockSize)
                    context.fill(Path(rect), with: .color(Color(white: shade)))
                }
            }
        }
    }
}

struct DeletionDialogView: View {
    let progress: Double; let logs: [String]; let remainingSeconds: Int
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Deleting All Files...").font(.caption.monospaced().bold()).foregroundColor(.white)
                Spacer()
                Text("X").font(.caption.bold()).padding(.horizontal, 6).background(Color(white: 0.7)).foregroundColor(.black)
            }.padding(6).background(Color.blue)
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "trash.fill").font(.largeTitle).foregroundColor(.black)
                    VStack(alignment: .leading) {
                        Text("Removing C:\\Windows\\System32...").font(.subheadline.monospaced().bold()).foregroundColor(.black)
                        Text("Time remaining: \(remainingSeconds / 60)m \(remainingSeconds % 60)s").font(.caption.monospaced()).foregroundColor(.black)
                    }
                }
                ProgressView(value: progress).tint(.blue)
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(logs, id: \.self) { line in
                        Text(line).font(.caption2.monospaced()).foregroundColor(.black).lineLimit(1)
                    }
                }.frame(maxWidth: .infinity, minHeight: 160, alignment: .topLeading).padding(6).background(Color.white).border(Color.gray, width: 1)
            }.padding(16).background(Color(white: 0.8))
        }.frame(width: 420).border(Color.white, width: 2).shadow(radius: 12)
    }
}

struct MandelaFaceView: View {
    let type: Int
    var body: some View {
        ZStack {
            if type == 0 {
                Path { p in
                    p.move(to: CGPoint(x: 120, y: 15)); p.addQuadCurve(to: CGPoint(x: 20, y: 290), control: CGPoint(x: 15, y: 105))
                    p.addLine(to: CGPoint(x: 220, y: 290)); p.addQuadCurve(to: CGPoint(x: 120, y: 15), control: CGPoint(x: 225, y: 105))
                }.fill(Color.black)
                Ellipse().fill(Color(white: 0.14)).frame(width: 110, height: 150).offset(y: -10)
                HStack(spacing: 28) {
                    ZStack { Circle().fill(.white).frame(width: 24, height: 24); Circle().fill(.black).frame(width: 9, height: 9) }
                    ZStack { Circle().fill(.white).frame(width: 24, height: 24); Circle().fill(.black).frame(width: 9, height: 9) }
                }.offset(y: -25)
                Path { p in p.move(to: CGPoint(x: 80, y: 175)); p.addQuadCurve(to: CGPoint(x: 160, y: 175), control: CGPoint(x: 120, y: 210)) }.stroke(Color.white, lineWidth: 4)
            } else if type == 1 {
                Ellipse().fill(Color.black).frame(width: 145, height: 250); Ellipse().stroke(Color.white, lineWidth: 3).frame(width: 145, height: 250)
                HStack(spacing: 36) {
                    Circle().fill(.white).frame(width: 30, height: 36).overlay(Circle().fill(.black).frame(width: 8, height: 8))
                    Circle().fill(.white).frame(width: 30, height: 36).overlay(Circle().fill(.black).frame(width: 8, height: 8))
                }.offset(y: -50)
                Path { p in
                    p.move(to: CGPoint(x: 65, y: 165)); p.addQuadCurve(to: CGPoint(x: 175, y: 165), control: CGPoint(x: 120, y: 280))
                    p.addQuadCurve(to: CGPoint(x: 65, y: 165), control: CGPoint(x: 120, y: 205))
                }.fill(Color.white)
            } else {
                Capsule().fill(Color.black).frame(width: 170, height: 265)
                HStack(spacing: 42) {
                    Circle().fill(.white).frame(width: 36, height: 36).overlay(Circle().fill(.black).frame(width: 7, height: 7))
                    Circle().fill(.white).frame(width: 36, height: 36).overlay(Circle().fill(.black).frame(width: 7, height: 7))
                }.offset(y: -25)
            }
        }.shadow(color: .white.opacity(0.75), radius: 10)
    }
}

class BytebeatEngine: ObservableObject {
    enum AudioMode { case mandela, staticNoise, drone }
    var mode: AudioMode = .mandela
    private var engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private var t: Int = 0
    private var sampleAccumulator: Double = 0
    private var currentSample: Float = 0
    private var isRunning = false
    
    init() { setupAudio() }
    private func setupAudio() {
        let mainMixer = engine.mainMixerNode
        let outputFormat = mainMixer.outputFormat(forBus: 0)
        let rate = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44100.0
        sourceNode = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let step = 8000.0 / rate
            for frame in 0..<Int(frameCount) {
                if self.isRunning {
                    self.sampleAccumulator += step
                    if self.sampleAccumulator >= 1.0 {
                        self.sampleAccumulator -= 1.0; self.t &+= 1
                        switch self.mode {
                        case .mandela:
                            let byte = (((self.t >> 6) | self.t | (self.t >> (self.t >> 16))) &* 10 + ((self.t >> 11) & 7)) ^ (self.t >> 3)
                            self.currentSample = ((Float(byte & 255) / 127.5) - 1.0) * 0.32
                        case .staticNoise:
                            self.currentSample = Float.random(in: -0.35...0.35)
                        case .drone:
                            let byte = (self.t >> 5) ^ (self.t >> 8)
                            self.currentSample = ((Float(byte & 255) / 127.5) - 1.0) * 0.18
                        }
                    }
                } else { self.currentSample = 0 }
                for buffer in ablPointer { UnsafeMutableBufferPointer<Float>(buffer)[frame] = self.currentSample }
            }
            return noErr
        }
        if let sourceNode = sourceNode { engine.attach(sourceNode); engine.connect(sourceNode, to: mainMixer, format: outputFormat) }
    }
    func start() {
        guard !isRunning else { return }
        t = 0; sampleAccumulator = 0
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        if !engine.isRunning { try? engine.start() }
        isRunning = true
    }
    func stop() { isRunning = false }
}

struct CRTOverlay: View {
    let isActive: Bool
    var body: some View {
        VStack(spacing: 3) {
            ForEach(0..<160, id: \.self) { _ in
                Color.black.opacity(isActive ? 0.35 : 0.12).frame(height: 1)
                Spacer(minLength: 2)
            }
        }
    }
}

struct ConditionalInvert: ViewModifier {
    let isInverted: Bool
    func body(content: Content) -> some View { if isInverted { content.colorInvert() } else { content } }
}

struct DesktopIcon: View {
    let name: String; let systemImage: String
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: systemImage).font(.system(size: 30)).foregroundColor(.white)
            Text(name).font(.caption2.monospaced()).foregroundColor(.white).padding(.horizontal, 4).background(Color.black.opacity(0.6))
        }.frame(width: 90)
    }
}

struct FakeErrorBox: View {
    let message: String
    var body: some View {
        VStack(spacing: 0) {
            HStack { Text("SYSTEM WARNING").font(.caption2.monospaced().bold()).foregroundColor(.white); Spacer() }.padding(4).background(Color.black)
            HStack { Image(systemName: "eye.fill").foregroundColor(.black); Text(message).font(.caption.monospaced().bold()).foregroundColor(.black) }.padding(12).background(Color(white: 0.88))
        }.frame(width: 240).border(Color.black, width: 2)
    }
}
