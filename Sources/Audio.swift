import Cocoa
import AVFoundation

@MainActor final class Jingle {
    static let shared = Jingle()
    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?

    private init() {}

    func play() {
        let sampleRate = 44_100.0
        let length = 2.1
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        let frameCount = AVAudioFrameCount(sampleRate * length)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let samples = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frameCount

        let notes: [(start: Double, duration: Double)] = [
            (0.00, 0.24), (0.30, 0.24), (0.60, 0.36),
            (1.08, 0.24), (1.38, 0.24), (1.68, 0.36),
        ]
        let frequency = 659.25
        for i in 0..<Int(frameCount) {
            let time = Double(i) / sampleRate
            var value = 0.0
            for note in notes {
                let age = time - note.start
                guard age >= 0, age < note.duration else { continue }
                let attack = min(1, age / 0.008)
                let decay = exp(-7 * age / note.duration)
                let phase = 2 * Double.pi * frequency * age
                let bell = sin(phase) + 0.38 * sin(phase * 2.03) + 0.18 * sin(phase * 3.91)
                value += 0.11 * attack * decay * bell
            }
            samples[i] = Float(value)
        }

        let audioEngine: AVAudioEngine
        let audioPlayer: AVAudioPlayerNode
        if let engine = engine, let player = player {
            audioEngine = engine
            audioPlayer = player
        } else {
            audioEngine = AVAudioEngine()
            audioPlayer = AVAudioPlayerNode()
            audioEngine.attach(audioPlayer)
            audioEngine.connect(audioPlayer, to: audioEngine.mainMixerNode, format: format)
            engine = audioEngine
            player = audioPlayer
        }
        do {
            if !audioEngine.isRunning { try audioEngine.start() }
            audioPlayer.stop()
            audioPlayer.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
            audioPlayer.play()
        } catch {
            // Audio is optional; unavailable output stays silent.
        }
    }

    /// 圣诞老人登场专属欢快钟琴与雪橇铃铛和弦音效
    func playSantaArrival() {
        let sampleRate = 44100.0
        let duration = 2.4
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let samples = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frameCount

        // 欢快圣诞钟琴上行琶音 (C5-E5-G5-C6-E6) + 雪橇金铃轻响
        let chimeNotes: [(start: Double, dur: Double, freq: Double)] = [
            (0.00, 0.45, 523.25), (0.14, 0.45, 659.25), (0.28, 0.50, 783.99),
            (0.42, 0.65, 1046.50), (0.62, 0.85, 1318.51),
            (0.95, 0.35, 783.99), (1.12, 0.40, 1046.50), (1.30, 0.85, 1567.98),
        ]
        for i in 0..<Int(frameCount) {
            let time = Double(i) / sampleRate
            var v = 0.0
            for n in chimeNotes {
                let age = time - n.start
                guard age >= 0, age < n.dur else { continue }
                let att = min(1.0, age / 0.006)
                let dec = exp(-5.2 * age / n.dur)
                let p = 2 * Double.pi * n.freq * age
                let bell = sin(p) + 0.36 * sin(p * 2.01) + 0.16 * sin(p * 3.96)
                v += 0.10 * att * dec * bell
            }
            // 细碎清脆的雪橇银铃高频泛音
            let jingleEnv = exp(-1.2 * time) * (0.5 + 0.5 * sin(2 * Double.pi * 7.5 * time))
            let shimmer = sin(2 * Double.pi * 2637.0 * time) * 0.018 + sin(2 * Double.pi * 3136.0 * time) * 0.014
            samples[i] = Float(max(-0.85, min(0.85, v + shimmer * jingleEnv)))
        }

        let audioEngine: AVAudioEngine
        let audioPlayer: AVAudioPlayerNode
        if let engine = engine, let player = player {
            audioEngine = engine; audioPlayer = player
        } else {
            audioEngine = AVAudioEngine()
            audioPlayer = AVAudioPlayerNode()
            audioEngine.attach(audioPlayer)
            audioEngine.connect(audioPlayer, to: audioEngine.mainMixerNode, format: format)
            engine = audioEngine; player = audioPlayer
        }
        do {
            if !audioEngine.isRunning { try audioEngine.start() }
            audioPlayer.stop()
            audioPlayer.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
            audioPlayer.play()
        } catch {}
    }

    /// 任务完成 / 事件庆祝的柔和风铃三和弦（极短、克制、不刺耳）
    func playCelebrateChime() {
        let sampleRate = 44100.0
        let duration = 1.15
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let samples = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frameCount

        let notes: [(start: Double, dur: Double, freq: Double)] = [
            (0.00, 0.55, 587.33),  // D5
            (0.11, 0.65, 880.00),  // A5
            (0.24, 0.85, 1174.66), // D6
        ]
        for i in 0..<Int(frameCount) {
            let time = Double(i) / sampleRate
            var v = 0.0
            for n in notes {
                let age = time - n.start
                guard age >= 0, age < n.dur else { continue }
                let att = min(1.0, age / 0.008)
                let dec = exp(-4.8 * age / n.dur)
                let p = 2 * Double.pi * n.freq * age
                let tone = sin(p) + 0.25 * sin(p * 2.0)
                v += 0.075 * att * dec * tone
            }
            samples[i] = Float(max(-0.6, min(0.6, v)))
        }

        let audioEngine: AVAudioEngine
        let audioPlayer: AVAudioPlayerNode
        if let engine = engine, let player = player {
            audioEngine = engine; audioPlayer = player
        } else {
            audioEngine = AVAudioEngine()
            audioPlayer = AVAudioPlayerNode()
            audioEngine.attach(audioPlayer)
            audioEngine.connect(audioPlayer, to: audioEngine.mainMixerNode, format: format)
            engine = audioEngine; player = audioPlayer
        }
        do {
            if !audioEngine.isRunning { try audioEngine.start() }
            audioPlayer.stop()
            audioPlayer.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
            audioPlayer.play()
        } catch {}
    }
}

// MARK: - 圣诞音乐播放器（内置 CC-BY 4.0 原声录制曲目 + 本地音乐导入）

@MainActor final class HolidayPlayer: NSObject, AVAudioPlayerDelegate {
    static let shared = HolidayPlayer()

    struct Track {
        let title: String
        let subtitle: String
        let url: URL?
        let isBuiltIn: Bool
    }

    private(set) var tracks: [Track] = []
    private(set) var currentIndex = 0 {
        didSet { UserDefaults.standard.set(currentIndex, forKey: "st_music_index") }
    }
    private(set) var isPlaying = false
    var isShuffle = false {
        didSet { UserDefaults.standard.set(isShuffle, forKey: "st_music_shuffle") }
    }
    var volume: Float = 0.68 {
        didSet {
            filePlayer?.volume = volume
            UserDefaults.standard.set(volume, forKey: "st_music_volume")
        }
    }
    var onStateChange: (() -> Void)?

    private var filePlayer: AVAudioPlayer?
    private let savedURLsKey = "wic_local_music_paths"

    private static let builtInDefs: [(file: String, title: String)] = [
        ("We Wish You.mp3", "We Wish You a Merry Christmas"),
        ("Jingle Bells.mp3", "Jingle Bells · 铃儿响叮当"),
        ("Deck the Halls B.mp3", "Deck the Halls · 装饰大厅"),
        ("Silent Night.mp3", "Silent Night · 平安夜"),
        ("Dance Of The Sugar Plum Fairies.mp3", "糖梅仙子舞曲"),
    ]

    static let creditsText = """
    内置圣诞音乐均为知识共享署名许可（Creative Commons: By Attribution 4.0 License）的免费商用原声曲目：

    • We Wish you a Merry Christmas
    • Jingle Bells
    • Deck the Halls B
    • Silent Night
    • Dance of the Sugar Plum Fairies

    作者：Kevin MacLeod (incompetech.com)
    许可协议：https://creativecommons.org/licenses/by/4.0/

    您也可以点击「+ 本地歌曲」导入自己电脑上的 MP3 / M4A / WAV 音频。
    """

    private override init() {
        super.init()
        for def in Self.builtInDefs {
            if let u = Self.resolveBuiltInURL(fileName: def.file) {
                tracks.append(Track(title: def.title, subtitle: "Kevin MacLeod · CC-BY 4.0", url: u, isBuiltIn: true))
            }
        }
        if tracks.isEmpty {
            tracks.append(Track(title: "未找到内置音频资源", subtitle: "请运行 make-app.sh 或点击「+ 本地歌曲」", url: nil, isBuiltIn: true))
        }
        if let paths = UserDefaults.standard.stringArray(forKey: savedURLsKey) {
            for p in paths where FileManager.default.fileExists(atPath: p) {
                let u = URL(fileURLWithPath: p)
                tracks.append(Track(title: u.deletingPathExtension().lastPathComponent,
                                    subtitle: "本地音乐", url: u, isBuiltIn: false))
            }
        }
        let ud = UserDefaults.standard
        if ud.object(forKey: "st_music_volume") != nil {
            volume = max(0, min(1, ud.float(forKey: "st_music_volume")))
        }
        if ud.object(forKey: "st_music_shuffle") != nil {
            isShuffle = ud.bool(forKey: "st_music_shuffle")
        }
        if ud.object(forKey: "st_music_index") != nil {
            let idx = ud.integer(forKey: "st_music_index")
            if tracks.indices.contains(idx) { currentIndex = idx }
        }
    }

    private static func resolveBuiltInURL(fileName: String) -> URL? {
        let fm = FileManager.default
        if let res = Bundle.main.resourceURL {
            let bundled = res.appendingPathComponent("Music").appendingPathComponent(fileName)
            if fm.fileExists(atPath: bundled.path) { return bundled }
        }
        if let exeDir = Bundle.main.executableURL?.deletingLastPathComponent() {
            let local1 = exeDir.appendingPathComponent("assets/music").appendingPathComponent(fileName)
            if fm.fileExists(atPath: local1.path) { return local1 }
        }
        let cwdLocal = URL(fileURLWithPath: fm.currentDirectoryPath).appendingPathComponent("assets/music").appendingPathComponent(fileName)
        if fm.fileExists(atPath: cwdLocal.path) { return cwdLocal }
        return nil
    }

    var currentTrack: Track { tracks[max(0, min(currentIndex, tracks.count - 1))] }

    func togglePlay() {
        if isPlaying { pause() } else { playCurrent() }
    }

    func playTrack(at index: Int) {
        guard tracks.indices.contains(index) else { return }
        currentIndex = index
        playCurrent()
    }

    func pause() {
        isPlaying = false
        filePlayer?.pause()
        onStateChange?()
    }

    func nextTrack() {
        guard !tracks.isEmpty else { return }
        if isShuffle && tracks.count > 1 {
            var next = Int.random(in: 0..<tracks.count)
            if next == currentIndex { next = (currentIndex + 1) % tracks.count }
            currentIndex = next
        } else {
            currentIndex = (currentIndex + 1) % tracks.count
        }
        if isPlaying { playCurrent() } else { onStateChange?() }
    }

    func prevTrack() {
        guard !tracks.isEmpty else { return }
        currentIndex = (currentIndex - 1 + tracks.count) % tracks.count
        if isPlaying { playCurrent() } else { onStateChange?() }
    }

    func addLocalFiles(_ urls: [URL]) {
        var existing = Set(tracks.compactMap { $0.url?.path })
        var addedFirst: Int?
        for u in urls where !existing.contains(u.path) {
            existing.insert(u.path)
            if addedFirst == nil { addedFirst = tracks.count }
            tracks.append(Track(title: u.deletingPathExtension().lastPathComponent,
                                subtitle: "本地音乐", url: u, isBuiltIn: false))
        }
        UserDefaults.standard.set(tracks.filter { !$0.isBuiltIn }.compactMap { $0.url?.path }, forKey: savedURLsKey)
        if let first = addedFirst {
            currentIndex = first
            playCurrent()
        } else {
            onStateChange?()
        }
    }

    func playCurrent() {
        guard !tracks.isEmpty, let url = currentTrack.url else {
            isPlaying = false
            onStateChange?()
            return
        }
        if let p = filePlayer, p.url == url, !p.isPlaying {
            p.volume = volume
            p.play()
            isPlaying = true
            onStateChange?()
            return
        }
        filePlayer?.stop()
        do {
            let p = try AVAudioPlayer(contentsOf: url)
            p.delegate = self
            p.volume = volume
            p.prepareToPlay()
            filePlayer = p
            p.play()
            isPlaying = true
        } catch {
            isPlaying = false
        }
        onStateChange?()
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            guard let self = self, self.isPlaying else { return }
            self.nextTrack()
        }
    }
}

// MARK: - 纯算法实时合成窗外雨声与远雷（零音频文件，随雨势实时变化）

private final class RainSynthState: @unchecked Sendable {
    var targetGain: Float = 0
    var currentGain: Float = 0
    var intensity: Float = 0.45
    var seedL: UInt64 = 0x517CC1B727220A95
    var seedR: UInt64 = 0x9E3779B97F4A7C15
    // 粉红噪声滤波器状态（左右声道独立，立体声空间感更自然）
    var b0L: Float = 0, b1L: Float = 0, b2L: Float = 0, lpL: Float = 0
    var b0R: Float = 0, b1R: Float = 0, b2R: Float = 0, lpR: Float = 0
    // 偶发窗玻璃雨滴声（轻脆短促）
    var dropEnv: Float = 0
    var dropPhase: Float = 0
    var dropFreq: Float = 1400
    // 远雷低频轰鸣包络
    var thunderTime: Float = -1
    var thunderGain: Float = 0.65
    var thunderLP1: Float = 0
    var thunderLP2: Float = 0

    @inline(__always)
    func nextWhite(_ s: inout UInt64) -> Float {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        let u = Float((s >> 33) & 0x7FFFFFFF) / Float(0x7FFFFFFF)
        return u * 2.0 - 1.0
    }
}

@MainActor final class RainAudioEngine {
    static let shared = RainAudioEngine()
    private var engine: AVAudioEngine?
    private let state = RainSynthState()
    private(set) var isRunning = false

    private init() {}

    func sync(enabled: Bool, volume: Float, intensity: Float) {
        state.intensity = max(0.05, min(1.0, intensity))
        state.targetGain = enabled ? max(0.0, min(1.0, volume)) : 0.0
        if enabled {
            startIfNeeded()
        } else if isRunning {
            // 平滑淡出后停止引擎，零耗电
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
                guard let self = self, self.state.targetGain <= 0.001 else { return }
                self.stop()
            }
        }
    }

    func triggerThunder(allowStandalone: Bool = false) {
        guard isRunning || Cfg.rainAudioEnabled || allowStandalone else { return }
        state.thunderGain = max(0.45, Cfg.rainAudioVolume)
        state.thunderTime = 0.0
        if !isRunning {
            startIfNeeded()
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.4) { [weak self] in
                guard let self = self, self.state.targetGain <= 0.001, self.state.thunderTime < 0 else { return }
                self.stop()
            }
        }
    }

    private func startIfNeeded() {
        if let eng = engine {
            if !eng.isRunning {
                do { try eng.start(); isRunning = true } catch {}
            }
            return
        }
        let eng = AVAudioEngine()
        let outFormat = eng.outputNode.outputFormat(forBus: 0)
        let sampleRate = outFormat.sampleRate > 8000 ? outFormat.sampleRate : 44100.0
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2) else { return }
        let sr = Float(sampleRate)
        let st = state

        let src = AVAudioSourceNode(format: fmt) { _, _, frameCount, audioBufferList -> OSStatus in
            let abl = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard abl.count >= 2,
                  let outL = abl[0].mData?.assumingMemoryBound(to: Float.self),
                  let outR = abl[1].mData?.assumingMemoryBound(to: Float.self) else { return noErr }

            let dt = 1.0 / sr
            let inten = st.intensity
            // 雨势越大，高频沙沙声更明亮；细雨则偏温润柔和
            let lpCoeff: Float = 0.09 + inten * 0.22
            let gainStep: Float = 4.5 * dt

            for i in 0..<Int(frameCount) {
                if st.currentGain < st.targetGain {
                    st.currentGain = min(st.targetGain, st.currentGain + gainStep)
                } else if st.currentGain > st.targetGain {
                    st.currentGain = max(st.targetGain, st.currentGain - gainStep)
                }

                let wL = st.nextWhite(&st.seedL)
                let wR = st.nextWhite(&st.seedR)

                // 柔和 3 阶粉红噪声近似（窗外持续雨幕底噪）
                st.b0L = 0.997 * st.b0L + wL * 0.029
                st.b1L = 0.985 * st.b1L + wL * 0.032
                st.b2L = 0.950 * st.b2L + wL * 0.048
                let pinkL = (st.b0L + st.b1L + st.b2L + wL * 0.035) * (0.34 + inten * 0.42)
                st.lpL += (pinkL - st.lpL) * lpCoeff

                st.b0R = 0.997 * st.b0R + wR * 0.029
                st.b1R = 0.985 * st.b1R + wR * 0.032
                st.b2R = 0.950 * st.b2R + wR * 0.048
                let pinkR = (st.b0R + st.b1R + st.b2R + wR * 0.035) * (0.34 + inten * 0.42)
                st.lpR += (pinkR - st.lpR) * lpCoeff

                // 轻敲窗玻璃的零星雨滴声
                var dropSig: Float = 0
                if st.dropEnv > 0.001 {
                    st.dropPhase += 2.0 * Float.pi * st.dropFreq * dt
                    dropSig = sin(st.dropPhase) * st.dropEnv * 0.045
                    st.dropEnv *= 0.994
                } else if (st.seedL & 0xFFFF) < UInt64(6 + Int(inten * 18)) {
                    st.dropEnv = 0.45 + 0.55 * abs(wL)
                    st.dropFreq = 950 + abs(wR) * 1450
                    st.dropPhase = 0
                }

                // 远雷低频滚鸣
                var thunderSig: Float = 0
                if st.thunderTime >= 0 {
                    st.thunderTime += dt
                    let tt = st.thunderTime
                    if tt > 4.2 {
                        st.thunderTime = -1
                    } else {
                        let attack = min(1.0, tt / 0.14)
                        let rumble = 0.65 + 0.35 * sin(tt * 5.2) * sin(tt * 2.1)
                        let decay = exp(-tt * 0.85)
                        let rawT = (wL + wR) * 0.5
                        st.thunderLP1 += (rawT - st.thunderLP1) * 0.018
                        st.thunderLP2 += (st.thunderLP1 - st.thunderLP2) * 0.014
                        thunderSig = st.thunderLP2 * attack * decay * rumble * 2.8
                    }
                }

                let rainPartL = st.lpL * st.currentGain * 0.42
                let rainPartR = st.lpR * st.currentGain * 0.42
                let dropPart = dropSig * st.currentGain * 0.42
                let thunderPart = thunderSig * st.thunderGain * 0.42
                outL[i] = max(-0.85, min(0.85, rainPartL + dropPart + thunderPart))
                outR[i] = max(-0.85, min(0.85, rainPartR + dropPart * 0.7 + thunderPart))
            }
            return noErr
        }

        eng.attach(src)
        eng.connect(src, to: eng.mainMixerNode, format: fmt)
        do {
            try eng.start()
            engine = eng
            isRunning = true
        } catch {}
    }

    func stop() {
        engine?.stop()
        isRunning = false
    }
}
