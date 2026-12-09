//
//  NoteMarkerViews.swift
//  Tunio
//
//  Created by Sophie Saunders on 6/10/24.
//
//  The tuning dial (flat-to-sharp arc with a needle) and the staff that
//  shows the detected note in notation.
//

import CoreText
import SwiftUI

// MARK: - Palette

enum Palette {
    static let paper = Color(red: 0.984, green: 0.973, blue: 0.949)      // #FBF8F2
    static let card = Color.white
    static let border = Color(red: 0.910, green: 0.875, blue: 0.816)     // #E8DFD0
    static let ink = Color(red: 0.165, green: 0.071, blue: 0.251)        // #2A1240
    static let inkSoft = Color(red: 0.420, green: 0.353, blue: 0.502)    // #6B5A80
    static let orange = Color(red: 0.878, green: 0.478, blue: 0.180)     // #E07A2E
    static let orangeDeep = Color(red: 0.788, green: 0.400, blue: 0.122) // #C9661F
    static let waveTint = Color(red: 0.992, green: 0.941, blue: 0.894)   // #FDF0E4
}

// MARK: - Tuning zones

/// Green inside ±10 cents, yellow up to ±25, red beyond.
enum TuningZone {
    case inTune, close, off

    init(cents: Float) {
        let a = abs(cents)
        self = a < 10 ? .inTune : (a < 25 ? .close : .off)
    }

    var color: Color {
        switch self {
        case .inTune: Color(red: 0.180, green: 0.545, blue: 0.341)  // #2E8B57
        case .close: Color(red: 0.718, green: 0.475, blue: 0.122)   // #B7791F
        case .off: Color(red: 0.722, green: 0.259, blue: 0.122)     // #B8421F
        }
    }

    /// Darker shade for small text, so it stays readable on white.
    var textColor: Color {
        self == .close ? Color(red: 0.541, green: 0.353, blue: 0.063) : color
    }

    var tint: Color {
        switch self {
        case .inTune: Color(red: 0.804, green: 0.910, blue: 0.827)  // #CDE8D3
        case .close: Color(red: 0.965, green: 0.906, blue: 0.769)   // #F6E7C4
        case .off: Color(red: 0.953, green: 0.827, blue: 0.776)     // #F3D3C6
        }
    }
}

// MARK: - Dial

/// The card at the top: a flat-to-sharp arc with coloured zones, tick marks,
/// a needle that rides the arc, the note name in the middle and a status line.
struct TunerDial: View {
    let note: String          // "–" when nothing has been heard yet
    let octave: Int?
    let cents: Float
    let hasNote: Bool
    let statusOverride: String?
    let onTapNote: () -> Void

    /// How far the needle swings either side of centre at ±50 cents.
    private let maxAngle: Double = 62

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            // Layout is designed at 342 x 256 and scaled to fit.
            let s = min(w / 342, h / 256)
            let center = CGPoint(x: w / 2, y: h / 2 + 96 * s)
            let radius = 182 * s
            let zone = TuningZone(cents: cents)
            let clamped = Double(max(-50, min(50, cents)))

            ZStack {
                // Zone bands
                band(-50, -25.6, .off, center, radius, s)
                band(-24.4, -10.6, .close, center, radius, s)
                band(-9.4, 9.4, .inTune, center, radius, s)
                band(10.6, 24.4, .close, center, radius, s)
                band(25.6, 50, .off, center, radius, s)

                // Ticks every 5 cents
                ForEach(Array(stride(from: -50, through: 50, by: 5)), id: \.self) { k in
                    let major = k % 25 == 0, mid = k == 0
                    let inner = radius - (mid ? 38 : major ? 28 : 21) * s
                    Path { p in
                        p.move(to: point(Double(k), radius - 14 * s, center))
                        p.addLine(to: point(Double(k), inner, center))
                    }
                    .stroke(Palette.ink.opacity(major ? 0.7 : 0.3),
                            style: StrokeStyle(lineWidth: mid ? 3 : 2, lineCap: .round))
                }

                Text("♭").position(x: 30 * s, y: center.y - 22 * s)
                Text("♯").position(x: w - 30 * s, y: center.y - 22 * s)

                // Needle, drawn pointing straight up and rotated around the
                // dial's centre so it sweeps along the arc when it animates.
                if hasNote {
                    ZStack {
                        Capsule()
                            .fill(zone.color)
                            .frame(width: 5, height: 40 * s)
                            .position(x: center.x, y: center.y - radius + 20 * s)
                        Circle()
                            .fill(zone.color)
                            .overlay(Circle().stroke(.white, lineWidth: 3))
                            .frame(width: 22, height: 22)
                            .position(x: center.x, y: center.y - radius)
                    }
                    .rotationEffect(.degrees(clamped / 50 * maxAngle),
                                    anchor: UnitPoint(x: center.x / w, y: center.y / h))
                    .animation(.easeInOut(duration: 0.25), value: clamped)
                }

                // Note + octave
                Button(action: onTapNote) {
                    HStack(alignment: .lastTextBaseline, spacing: 4 * s) {
                        NoteName(note: note, size: 116 * s)
                        if let octave {
                            Text(String(octave))
                                .font(.custom("GentiumPlus", size: 32 * s))
                                .foregroundStyle(Palette.inkSoft)
                        }
                    }
                    .foregroundStyle(Palette.ink)
                    .frame(width: 230 * s)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Detected note \(note)\(octave.map { " \($0)" } ?? ""). Tap to switch sharps and flats.")
                .position(x: w / 2, y: 145 * s + (h - 256 * s) / 2)

                Text(statusOverride ?? status(zone))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(hasNote ? zone.textColor : Palette.inkSoft)
                    .position(x: w / 2, y: h - 22 * s)
            }
            .font(.custom("GentiumPlus", size: 26 * s))
            .foregroundStyle(Palette.inkSoft)
        }
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 28))
        .overlay(RoundedRectangle(cornerRadius: 28).stroke(Palette.border))
    }

    private func status(_ zone: TuningZone) -> String {
        guard hasNote else { return "Listening… play a note" }
        switch zone {
        case .inTune: return "In tune"
        case .close: return cents < 0 ? "A little flat" : "A little sharp"
        case .off: return cents < 0 ? "Flat, tune up" : "Sharp, tune down"
        }
    }

    /// A point on a circle around `center`, at the angle for `cents`
    /// (0 is straight up, positive is clockwise).
    private func point(_ cents: Double, _ r: CGFloat, _ center: CGPoint) -> CGPoint {
        let a = cents / 50 * maxAngle * .pi / 180
        return CGPoint(x: center.x + r * sin(a), y: center.y - r * cos(a))
    }

    private func band(_ from: Double, _ to: Double, _ zone: TuningZone,
                      _ center: CGPoint, _ r: CGFloat, _ s: CGFloat) -> some View {
        Path { p in
            p.move(to: point(from, r, center))
            var c = from
            while c < to {
                c = min(to, c + 0.5)
                p.addLine(to: point(c, r, center))
            }
        }
        .stroke(zone.tint, lineWidth: 12 * s)
    }
}

// MARK: - Note name

/// Draws a note such as "D♭" the way engraved music does. Gentium's ♭ and ♯
/// are taller than a capital letter and hang below the baseline, so the
/// accidental is set smaller, raised to the letter's cap height and tucked
/// in against the letter.
struct NoteName: View {
    let note: String
    let size: CGFloat

    var body: some View {
        let letter = String(note.prefix(1))
        let accidental = String(note.dropFirst())
        HStack(alignment: .firstTextBaseline, spacing: -0.02 * size) {
            Text(letter)
                .font(.custom("GentiumPlus", size: size))
            if !accidental.isEmpty {
                Text(accidental)
                    .font(.custom("GentiumPlus", size: 0.6 * size))
                    .baselineOffset(0.2 * size)
            }
        }
        .lineLimit(1)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Staff

/// Five-line staff showing the detected note. The clef has an overlap zone:
/// treble stays until a note falls below A3 and bass stays until a note rises
/// above E4, and a switch must hold for half a second, so notes near middle C
/// or background noise don't flip it back and forth. Notes are never drawn more
/// than 3 ledger lines from the staff: anything further out is moved an octave
/// (or two) closer and marked 8va/15ma or 8vb/15mb, so it always fits the card.
struct StaffView: View {
    /// 0 = C ... 11 = B, or nil when nothing has been heard.
    let semitone: Int?
    let octave: Int
    let showSharps: Bool
    let cents: Float

    private static let sharpLetters = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6]
    private static let flatLetters = [0, 1, 1, 2, 2, 3, 4, 4, 5, 5, 6, 6]
    private static let blackKeys: Set<Int> = [1, 3, 6, 8, 10]

    @State private var trebleClef = true
    @State private var switchPendingSince: Date?

    var body: some View {
        Canvas { ctx, size in
            let space = min(12, size.height / 15.2)
            // Middle line sits slightly below centre: a note three ledger lines
            // up needs room for its accidental's tall stem, more than the
            // lowest notes need below.
            let bottom = size.height / 2 + 2.3 * space
            let left: CGFloat = 18, right = size.width - 18
            let ink = GraphicsContext.Shading.color(Palette.ink.opacity(0.8))

            let treble = trebleClef
            let base = treble ? 30 : 18   // diatonic step of the bottom line (E4 / G2)

            for i in 0..<5 {
                let y = bottom - CGFloat(i) * space
                ctx.stroke(Path { p in
                    p.move(to: CGPoint(x: left, y: y))
                    p.addLine(to: CGPoint(x: right, y: y))
                }, with: ink, lineWidth: 1.2)
            }

            // Clef glyphs sit with their baseline on the bottom line.
            // Noto Music's bass clef sits a little low on its baseline; lift it
            // so the dots straddle the F line (4th line from the bottom).
            let origin = CGPoint(x: left + 4, y: bottom - (treble ? 0 : 0.42 * space))
            ctx.fill(MusicGlyphs.path(treble ? .treble : .bass, origin: origin, space: space),
                     with: .color(Palette.ink))

            guard let semitone else { return }
            let letters = showSharps ? Self.sharpLetters : Self.flatLetters
            // Keep the note within 3 ledger lines of the staff so it always
            // fits the card; anything further out is drawn an octave (or two)
            // closer and marked 8va/15ma or 8vb/15mb.
            var step = octave * 7 + letters[semitone]
            var octavesMoved = 0
            while step > base + 14 { step -= 7; octavesMoved += 1 }
            while step < base - 6 { step += 7; octavesMoved -= 1 }
            let octaveMark: String? = octavesMoved == 0 ? nil
                : octavesMoved > 0 ? (octavesMoved == 1 ? "8va" : "15ma")
                : (octavesMoved == -1 ? "8vb" : "15mb")
            let hx = left + (right - left) * 0.58
            let hy = bottom - CGFloat(step - base) * space / 2
            let zone = TuningZone(cents: cents)

            // Ledger lines
            var ledgers: [Int] = []
            if step <= base - 2 { ledgers += Array(stride(from: base - 2, through: step, by: -2)) }
            if step >= base + 10 { ledgers += Array(stride(from: base + 10, through: step, by: 2)) }
            for l in ledgers {
                let y = bottom - CGFloat(l - base) * space / 2
                ctx.stroke(Path { p in
                    p.move(to: CGPoint(x: hx - 1.4 * space, y: y))
                    p.addLine(to: CGPoint(x: hx + 1.4 * space, y: y))
                }, with: ink, lineWidth: 1.2)
            }

            // Accidental, drawn from the Noto Music glyph so it sits like
            // engraved music: a flat's bowl (or a sharp's middle) is centred
            // on the note's line or space, just left of the note head.
            if Self.blackKeys.contains(semitone) {
                let rightEdge: CGFloat = showSharps ? 1.10 : 1.00
                let accOrigin = CGPoint(x: hx - (0.72 + 0.35 + rightEdge) * space,
                                        y: hy + (showSharps ? 0.52 : 0.41) * space)
                ctx.fill(MusicGlyphs.path(showSharps ? .sharp : .flat, origin: accOrigin, space: space),
                         with: .color(Palette.ink))
            }

            // Note head (tilted oval) and stem
            let rx = 0.72 * space, ry = 0.52 * space
            let head = Path(ellipseIn: CGRect(x: -rx, y: -ry, width: 2 * rx, height: 2 * ry))
                .applying(CGAffineTransform(rotationAngle: -.pi / 9))
                .applying(CGAffineTransform(translationX: hx, y: hy))
            ctx.fill(head, with: .color(zone.color))
            let stemUp = step < base + 4
            let sx = stemUp ? hx + rx - 0.6 : hx - rx + 0.6
            ctx.stroke(Path { p in
                p.move(to: CGPoint(x: sx, y: hy))
                p.addLine(to: CGPoint(x: sx, y: hy + (stemUp ? -3.4 : 3.4) * space))
            }, with: .color(zone.color), lineWidth: 1.6)

            if let octaveMark {
                let mark = Text(octaveMark)
                    .font(.custom("GentiumPlus", size: 1.3 * space).italic())
                    .foregroundColor(Palette.inkSoft)
                let y = octavesMoved > 0 ? bottom - 6 * space : bottom + 2.2 * space
                ctx.draw(mark, at: CGPoint(x: left + 1.6 * space, y: y), anchor: .center)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Palette.border))
        .accessibilityHidden(true)
        .onChange(of: cents) { updateClef() }
        .onChange(of: semitone) { updateClef() }
    }

    /// Picks the clef with an overlap zone and a short hold: treble stays
    /// until a note is below A3, bass stays until a note is above E4, and the
    /// new range must last half a second, so background noise or a note near
    /// middle C can't flip the clef back and forth.
    private func updateClef() {
        guard let semitone else { switchPendingSince = nil; return }
        let n = octave * 12 + semitone              // C0 = 0, A3 = 45, E4 = 52
        let wantsSwitch = trebleClef ? n < 45 : n > 52
        guard wantsSwitch else { switchPendingSince = nil; return }
        let now = Date()
        if let since = switchPendingSince {
            if now.timeIntervalSince(since) >= 0.5 {
                trebleClef.toggle()
                switchPendingSince = nil
            }
        } else {
            switchPendingSince = now
        }
    }
}

// MARK: - Music symbols

/// Clef and accidental symbols drawn from the bundled Noto Music font
/// (SIL Open Font License 1.1, see NotoMusic-OFL.txt). Core Text gives us each
/// glyph's outline so it can be placed exactly on the staff: one staff space
/// is 250 font units, and the origin is the glyph's baseline-left point.
enum MusicGlyphs {
    enum Symbol: String, CaseIterable {
        case treble = "\u{1D11E}"
        case bass = "\u{1D122}"
        case flat = "\u{266D}"
        case sharp = "\u{266F}"
    }

    /// Outlines at 1000 pt, so path units equal font units.
    private static let outlines: [Symbol: CGPath] = {
        let font = CTFontCreateWithName("NotoMusic-Regular" as CFString, 1000, nil)
        var result: [Symbol: CGPath] = [:]
        for symbol in Symbol.allCases {
            let utf16 = Array(symbol.rawValue.utf16)
            var glyphs = [CGGlyph](repeating: 0, count: utf16.count)
            guard CTFontGetGlyphsForCharacters(font, utf16, &glyphs, utf16.count), glyphs[0] != 0,
                  let path = CTFontCreatePathForGlyph(font, glyphs[0], nil) else { continue }
            result[symbol] = path
        }
        return result
    }()

    /// The symbol's outline with its baseline-left at `origin`, scaled so one
    /// staff space is `space` points.
    static func path(_ symbol: Symbol, origin: CGPoint, space: CGFloat) -> Path {
        guard let outline = outlines[symbol] else { return Path() }
        let s = space / 250
        let transform = CGAffineTransform(translationX: origin.x, y: origin.y).scaledBy(x: s, y: -s)
        return Path(outline).applying(transform)
    }
}
