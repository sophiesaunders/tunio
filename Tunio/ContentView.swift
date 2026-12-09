//
//  ContentView.swift
//  Tunio
//
//  Created by Sophie Saunders on 6/3/24.
//

import AudioKit
import AudioKitUI
import SwiftUI

struct ContentView: View {

    // StateObject means that when a Published value changes, we will be notified.
    @StateObject var td = ToneDetector()
    @Environment(\.scenePhase) var scenePhase
    @State var displaySharp = false
    @State var missingPermissions = false

    private var hasNote: Bool { td.data.noteIndex != nil }

    var body: some View {
        GeometryReader { geo in
            // Wide windows (Mac, iPhone/iPad in landscape) get two columns.
            let wide = geo.size.width > geo.size.height * 1.05

            VStack(spacing: 14) {
                header
                if missingPermissions { micBanner }

                if wide {
                    HStack(alignment: .top, spacing: 16) {
                        VStack(spacing: 14) {
                            dial.layoutPriority(1)
                            staff.frame(height: 180)
                        }
                        VStack(spacing: 14) {
                            readouts
                            waveform
                        }
                    }
                } else {
                    // Scale down a little on short screens (e.g. iPhone SE).
                    dial.frame(height: min(256, geo.size.height * 0.32))
                    staff.frame(height: min(180, geo.size.height * 0.22))
                    readouts
                    waveform
                }

                Text("A4 = 440 Hz")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.inkSoft)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .frame(maxWidth: wide ? 1100 : 520)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(Palette.ink)
        .background(Palette.paper)
        .preferredColorScheme(.light)
        .animation(.easeInOut(duration: 0.3), value: missingPermissions)
        .task {
            if await !PermissionsChecker.getMicrophoneAccess() {
                missingPermissions = true
            }
        }
        .onChange(of: scenePhase) { oldPhase, newPhase in
            if newPhase == .active {
                if !td.engine.avEngine.isRunning {
                    td.start()
                }
            } else if newPhase == .inactive {
                if td.engine.avEngine.isRunning {
                    td.stop()
                }
            } else if newPhase == .background {
                if td.engine.avEngine.isRunning {
                    td.stop()
                }
            }
        }
    }

    // MARK: Pieces

    private var header: some View {
        HStack {
            HStack(spacing: 10) {
                Image(.iconOnlyTransparentNoBuffer)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 36)
                Text("Tunio")
                    .font(.custom("GentiumPlus", size: 26))
            }
            .accessibilityElement(children: .combine)
            Spacer()
            ToggleSwitch(toggleOn: $displaySharp)
        }
        .frame(height: 56)
    }

    private var micBanner: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "mic.slash.fill")
                .foregroundStyle(TuningZone.off.color)
                .font(.system(size: 18))
            Text("**Tunio needs your microphone.** Turn it on in Settings › Privacy › Microphone.")
                .font(.system(size: 14))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(TuningZone.off.color, lineWidth: 2))
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    private var dial: some View {
        TunerDial(
            note: displaySharp ? td.data.noteSharp : td.data.noteFlat,
            octave: hasNote ? td.data.octave : nil,
            cents: td.data.distance,
            hasNote: hasNote,
            statusOverride: missingPermissions ? "Microphone is off" : nil,
            onTapNote: { displaySharp.toggle() }
        )
    }

    private var staff: some View {
        StaffView(
            semitone: td.data.noteIndex,
            octave: td.data.octave,
            showSharps: displaySharp,
            cents: td.data.distance
        )
    }

    private var readouts: some View {
        HStack(spacing: 12) {
            readout("Frequency",
                    value: hasNote ? String(format: "%.1f", td.data.pitch) : "–",
                    unit: "Hz",
                    color: Palette.ink)
            readout("Off by",
                    value: hasNote ? centsText(td.data.distance) : "–",
                    unit: "cents",
                    color: hasNote ? TuningZone(cents: td.data.distance).textColor : Palette.ink)
        }
    }

    private func readout(_ label: String, value: String, unit: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .tracking(1)
                .foregroundStyle(Palette.inkSoft)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 28, weight: .semibold).monospacedDigit())
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(unit)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Palette.inkSoft)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.border))
        .accessibilityElement(children: .combine)
    }

    private var waveform: some View {
        WaveformView(node: td.tappableB, pitch: td.data.pitch)
            .frame(minHeight: 60, maxHeight: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .accessibilityHidden(true)
    }

    private func centsText(_ cents: Float) -> String {
        let r = Int(cents.rounded())
        if r > 0 { return "+\(r)" }
        if r < 0 { return "−\(-r)" }
        return "0"
    }
}

// MARK: - Waveform

/// Collects raw mic samples from a node for the waveform display.
final class WaveformModel: ObservableObject {
    @Published var samples: [Float] = []
    /// Latest detected pitch in Hz, used to pick how much of the signal to show.
    var pitch: Float = 0
    private var tap: RawDataTap?

    func start(_ node: Node) {
        guard tap == nil else { return }
        var sampleRate = Float(node.avAudioNode.outputFormat(forBus: 0).sampleRate)
        if sampleRate <= 0 { sampleRate = Float(Settings.sampleRate) }
        tap = RawDataTap(node, bufferSize: 2048, callbackQueue: .main) { [weak self] data in
            guard let self else { return }
            self.samples = WaveformModel.window(data, pitch: self.pitch, sampleRate: sampleRate)
        }
        tap?.start()
    }

    /// About three periods of the detected pitch, starting at a rising zero
    /// crossing so the wave stands still like an oscilloscope trace.
    static func window(_ data: [Float], pitch: Float, sampleRate: Float) -> [Float] {
        guard pitch > 20, sampleRate > 0, data.count > 8 else { return downsample(data, to: 160) }
        let length = min(max(Int(sampleRate / pitch * 3), 32), data.count / 2)
        var start = 0
        for i in 1..<(data.count - length) where data[i - 1] < 0 && data[i] >= 0 {
            start = i
            break
        }
        let slice = Array(data[start..<(start + length)])
        return slice.count > 240 ? downsample(slice, to: 240) : slice
    }

    static func downsample(_ data: [Float], to count: Int) -> [Float] {
        guard data.count > count else { return data }
        let step = Double(data.count) / Double(count)
        return (0..<count).map { data[Int(Double($0) * step)] }
    }
}

/// Live waveform of the mic signal. Each sample is soft-clipped with tanh,
/// so ordinary playing fills most of the box and even very loud sounds
/// flatten out near the edges instead of shooting past them.
struct WaveformView: View {
    let node: Node
    /// Detected pitch in Hz; the trace shows about three periods of it.
    let pitch: Float
    @StateObject private var model = WaveformModel()

    /// Higher = quiet sounds look bigger. 4 makes a peak of 0.1 fill about 35%
    /// of the half-height and 0.3 about 75%.
    private let gain: Float = 4

    var body: some View {
        Canvas { ctx, size in
            let mid = size.height / 2
            let samples = model.samples
            guard samples.count > 1 else {
                ctx.stroke(Path { p in
                    p.move(to: CGPoint(x: 0, y: mid))
                    p.addLine(to: CGPoint(x: size.width, y: mid))
                }, with: .color(Palette.orange.opacity(0.5)), lineWidth: 2)
                return
            }
            var path = Path()
            for (i, s) in samples.enumerated() {
                let x = size.width * CGFloat(i) / CGFloat(samples.count - 1)
                let y = mid - CGFloat(tanh(gain * s)) * mid * 0.85
                if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            ctx.stroke(path, with: .color(Palette.orange),
                       style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
        }
        .background(Palette.waveTint)
        .onAppear {
            model.pitch = pitch
            model.start(node)
        }
        .onChange(of: pitch) { _, new in model.pitch = new }
    }
}
