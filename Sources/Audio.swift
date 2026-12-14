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
        engine = nil
        isRunning = false
    }
}

// MARK: - 3D 伙伴专属互动音效引擎（按物种/角色区分音色：奶猫叫、柯基汪、龙猫陶笛、煤炭球星星糖、波妞水泡铃、青蛙呱等）

@MainActor final class BuddySFXEngine {
    static let shared = BuddySFXEngine()

    private let sampleRate = 44_100.0
    private var engine: AVAudioEngine?
    private var players: [AVAudioPlayerNode] = []
    private var nextPlayerIdx = 0
    private var bufferCache: [String: AVAudioPCMBuffer] = [:]
    private var lastSplashTime: TimeInterval = 0
    private var lastGreetTime: TimeInterval = 0

    private init() {}

    /// 点击指定伙伴时播放专属角色音效（完全受 Cfg.rainBuddySfxEnabled 开关控制）
    func playTap(style: Int) {
        guard let buffer = tapBuffer(style: style) else { return }
        playBuffer(buffer)
    }

    func tapBuffer(style: Int) -> AVAudioPCMBuffer? {
        guard Cfg.rainBuddySfxEnabled else { return nil }
        guard let key = RainSpecies(rawValue: style) else { return nil }
        // 每次点击加入轻微自然音高起伏，避免反复点同一只机械重复
        let jitter = Double.random(in: 0.95...1.05)
        let buf: AVAudioPCMBuffer?
        switch key {
        case .minuet: // 乳白米努特：标志性“咕噜呼噜 + 奶凶低软咪呜～”（带 26Hz 喉咙呼噜震颤）
            buf = self.synthMinuetTrillMeow(pitchScale: jitter)
        case .ragdoll: // 蓝眼布偶猫：优雅悠长甜美“喵——呜～”（高音舒缓歌唱感）
            buf = self.synthRagdollSingingMeow(pitchScale: jitter)
        case .calico: // 草莓三花小猫：小奶猫双连脆叫“咪！咪呀～” + 项圈小金铃轻响
            buf = self.synthCalicoKittenChirp(pitchScale: jitter)
        case .tabby:
            buf = synthTabbyYawn(pitchScale: jitter)
        case .silverTabby:
            buf = synthSilverChirp(pitchScale: jitter)
        case .corgi: // 短腿柯基：元气双连“汪！汪！”
            buf = self.synthCorgiBark(pitchScale: jitter)
        case .girl: // 波妞风红裙女孩：水花泡泡 + 欢快浪花铃声
            buf = cached("ponyo_bubble") { self.synthPonyoSplashChime() }
        case .forest: // 龙猫风森林精灵：治愈系森林陶笛双音
            buf = cached("totoro_ocarina") { self.synthTotoroOcarina() }
        case .star: // 煤炭球小精灵：金平糖星星晶莹叮当雨
            buf = cached("soot_stars") { self.synthSootStarCandy() }
        case .rabbit: // 嫩芽小白兔精灵：Q 弹弹簧“啵嘤～” + 嫩叶风铃
            buf = cached("bunny_boing") { self.synthBunnyBoing() }
        case .frog: // 青蛙帽萌娃：俏皮水洼“呱啵～” + 溅水声
            buf = cached("frog_ribbit") { self.synthFrogSplash() }
        }
        return buf
    }

    /// 踩水落地 / 蹦跳入水轻柔水花声（带节流，不吵闹）
    func playPuddleSplash(soft: Bool = true) {
        guard Cfg.rainBuddySfxEnabled else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastSplashTime > 0.28 else { return }
        lastSplashTime = now
        let k = soft ? "splash_soft" : "splash_pop"
        if let b = cached(k, builder: { self.synthWaterPop(amp: soft ? 0.11 : 0.17) }) {
            playBuffer(b)
        }
    }

    /// 两位伙伴擦肩相遇挥手时的温暖短风铃
    func playBuddyGreet() {
        guard Cfg.rainBuddySfxEnabled else { return }
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastGreetTime > 1.8 else { return }
        lastGreetTime = now
        if let b = cached("buddy_greet", builder: { self.synthGreetChime() }) {
            playBuffer(b)
        }
    }

    /// 拖拽松手撑伞滑翔时的轻柔风伞声
    func playUmbrellaWhoosh() {
        guard Cfg.rainBuddySfxEnabled else { return }
        if let b = cached("umb_whoosh", builder: { self.synthUmbrellaWhoosh() }) {
            playBuffer(b)
        }
    }

    // MARK: - 音频引擎播放池

    func stop() {
        players.forEach { $0.stop() }
        engine?.stop()
        players.removeAll()
        engine = nil
        nextPlayerIdx = 0
        lastGreetTime = 0
    }

    private func cached(_ key: String, builder: () -> AVAudioPCMBuffer?) -> AVAudioPCMBuffer? {
        if let hit = bufferCache[key] { return hit }
        if let created = builder() {
            bufferCache[key] = created
            return created
        }
        return nil
    }

    private func ensureEngine() -> Bool {
        if let eng = engine {
            if !eng.isRunning {
                do { try eng.start() } catch { return false }
            }
            return true
        }
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return false }
        let eng = AVAudioEngine()
        var list: [AVAudioPlayerNode] = []
        for _ in 0..<4 {
            let p = AVAudioPlayerNode()
            eng.attach(p)
            eng.connect(p, to: eng.mainMixerNode, format: fmt)
            list.append(p)
        }
        do {
            try eng.start()
            engine = eng
            players = list
            return true
        } catch {
            return false
        }
    }

    private func playBuffer(_ buffer: AVAudioPCMBuffer) {
        guard ensureEngine(), !players.isEmpty else { return }
        let p = players[nextPlayerIdx % players.count]
        nextPlayerIdx = (nextPlayerIdx + 1) % players.count
        p.stop()
        p.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        p.play()
    }

    private func makeBuffer(duration: Double, render: (UnsafeMutablePointer<Float>, Int) -> Void) -> AVAudioPCMBuffer? {
        guard let fmt = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return nil }
        let count = AVAudioFrameCount(sampleRate * duration)
        guard let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: count),
              let ptr = buf.floatChannelData?[0] else { return nil }
        buf.frameLength = count
        render(ptr, Int(count))
        return buf
    }

    // MARK: - 角色专属物理/共振峰合成

    /// 1. 乳白米努特（style 6）：先“prrr”奶呼噜滚音，再软糯低沉“咪呜～”（奶凶小老板专属！）
    private func synthMinuetTrillMeow(pitchScale: Double) -> AVAudioPCMBuffer? {
        let dur = 0.48
        return makeBuffer(duration: dur) { ptr, count in
            var phase = 0.0
            var lpNoise = 0.0
            var seed: UInt64 = 0x51A7C0DE
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let u = t / dur
                let f0: Double
                let trillMod: Double
                if u < 0.30 {
                    // 前段 0.14s 标志性猫喉咙呼噜滚音 "prrr~"
                    let k = u / 0.30
                    f0 = (310.0 + 135.0 * k * k) * pitchScale
                    trillMod = 0.62 + 0.38 * sin(2 * .pi * 27.0 * t)
                } else {
                    // 后段软糯低沉圆润滑落 "mrr-ow~"
                    let k = (u - 0.30) / 0.70
                    let peak = 525.0 * pitchScale
                    let tail = 335.0 * pitchScale
                    f0 = (k < 0.28)
                        ? (445.0 * pitchScale + (peak - 445.0 * pitchScale) * sin((k / 0.28) * .pi * 0.5))
                        : (peak + (tail - peak) * pow((k - 0.28) / 0.72, 1.35))
                    trillMod = 1.0 - 0.10 * exp(-6.0 * k) * sin(2 * .pi * 24.0 * t)
                }
                phase += 2.0 * .pi * f0 / sampleRate
                // 偏温暖浑厚胸腔共振峰（圆脸扁鼻长毛猫质感）
                let open = sin(min(1.0, max(0.0, (u - 0.22) / 0.68)) * .pi)
                let sig = (sin(phase) * 0.95 + sin(phase * 2.0) * (0.58 + 0.22 * open)
                           + sin(phase * 3.0) * (0.20 + 0.16 * open) + sin(phase * 4.0) * 0.06) * 0.42
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let white = (Double((seed >> 33) & 0xFFFF) / 32768.0) - 1.0
                lpNoise += (white - lpNoise) * 0.09
                let att = min(1.0, t / 0.028)
                let rel = u > 0.72 ? max(0.0, 1.0 - (u - 0.72) / 0.28) : 1.0
                ptr[i] = Float(max(-0.85, min(0.85, (sig + lpNoise * 0.045) * trillMod * att * pow(rel, 1.35) * 0.32)))
            }
        }
    }

    /// 2. 蓝眼布偶猫（style 7）：优雅悠长甜美“喵——呜～”（清亮舒缓，公主般歌唱腔）
    private func synthRagdollSingingMeow(pitchScale: Double) -> AVAudioPCMBuffer? {
        let dur = 0.56
        return makeBuffer(duration: dur) { ptr, count in
            var phase = 0.0
            var lpNoise = 0.0
            var seed: UInt64 = 0x7A9D0110
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let u = t / dur
                let baseF: Double
                if u < 0.34 {
                    let k = sin((u / 0.34) * .pi * 0.5)
                    baseF = (610.0 + 230.0 * k) * pitchScale
                } else {
                    let k = (u - 0.34) / 0.66
                    let sm = k * k * (3 - 2 * k)
                    baseF = (840.0 - 330.0 * sm) * pitchScale
                }
                let vib = 1.0 + 0.018 * sin(2 * .pi * 7.2 * t) * sin(u * .pi)
                phase += 2.0 * .pi * (baseF * vib) / sampleRate
                let open = sin(u * .pi)
                let sig = (sin(phase) + sin(phase * 2.0) * (0.42 + 0.34 * open)
                           + sin(phase * 3.0) * (0.22 * open) + sin(phase * 4.0) * (0.10 * open)) * 0.40
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let white = (Double((seed >> 33) & 0xFFFF) / 32768.0) - 1.0
                lpNoise += (white - lpNoise) * 0.14
                let att = min(1.0, t / 0.05)
                let rel = u > 0.70 ? max(0.0, 1.0 - (u - 0.70) / 0.30) : 1.0
                ptr[i] = Float(max(-0.85, min(0.85, (sig + lpNoise * 0.04) * att * pow(rel, 1.5) * 0.27)))
            }
        }
    }

    /// 3. 草莓三花小猫（style 9）：小奶猫双连脆叫“咪！咪呀～” + 项圈金铃铛“叮！”
    private func synthCalicoKittenChirp(pitchScale: Double) -> AVAudioPCMBuffer? {
        let dur = 0.46
        return makeBuffer(duration: dur) { ptr, count in
            var ph1 = 0.0, ph2 = 0.0
            for i in 0..<count {
                let t = Double(i) / sampleRate
                var v = 0.0
                // 第一声短促小奶猫“咪！”
                if t < 0.11 {
                    let u = t / 0.11
                    let f = (840.0 + 310.0 * sin(u * .pi * 0.85)) * pitchScale
                    ph1 += 2.0 * .pi * f / sampleRate
                    let tone = sin(ph1) + 0.38 * sin(ph1 * 2.0) + 0.16 * sin(ph1 * 3.0)
                    v += tone * sin(u * .pi) * 0.13
                }
                // 第二声欢快上扬再俏皮回落“咪呀～”
                if t >= 0.15 && t < 0.40 {
                    let age = t - 0.15
                    let u = age / 0.25
                    let f = (790.0 + 410.0 * sin(min(1.0, u * 1.25) * .pi) - 140.0 * u) * pitchScale
                    ph2 += 2.0 * .pi * f / sampleRate
                    let tone = sin(ph2) + 0.45 * sin(ph2 * 2.0) + 0.22 * sin(ph2 * 3.0)
                    let att = min(1.0, age / 0.015)
                    let dec = u > 0.65 ? max(0.0, 1.0 - (u - 0.65) / 0.35) : 1.0
                    v += tone * att * dec * 0.13
                }
                // 项圈小金铃清脆“叮～”微响
                if t >= 0.03 {
                    let ba = t - 0.03
                    let bell = (sin(2 * .pi * 2960.0 * ba) + 0.45 * sin(2 * .pi * 4440.0 * ba)) * exp(-16.0 * ba) * 0.065
                    v += bell
                }
                ptr[i] = Float(max(-0.85, min(0.85, v)))
            }
        }
    }

    /// 眯眼狸花：先张大嘴，随后慢悠悠地把声音拖低，像个小哈欠。
    private func synthTabbyYawn(pitchScale: Double) -> AVAudioPCMBuffer? {
        let dur = 0.68
        return makeBuffer(duration: dur) { ptr, count in
            var phase = 0.0
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let u = t / dur
                let open = sin(.pi * pow(u, 0.72))
                let pitch = 365 + 225 * open - 130 * u + 9 * sin(2 * .pi * 6 * t)
                phase += 2 * .pi * pitch * pitchScale / sampleRate
                let voice = sin(phase) + 0.52 * sin(2 * phase) + (0.16 + 0.37 * open) * sin(3 * phase)
                let rasp = 1 + 0.12 * sin(phase / 2) + 0.08 * sin(2 * .pi * 31 * t)
                ptr[i] = Float(0.105 * voice * open * rasp)
            }
        }
    }

    /// 圆脸银虎斑：短促的疑问尾音，跟着领结上的铃铛响一下。
    private func synthSilverChirp(pitchScale: Double) -> AVAudioPCMBuffer? {
        let dur = 0.36
        return makeBuffer(duration: dur) { ptr, count in
            var ph = 0.0
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let u = t / dur
                let f = (295.0 + 345.0 * pow(u, 1.8)) * pitchScale
                ph += 2.0 * .pi * f / sampleRate
                let trill = 1.0 - 0.26 * exp(-7.5 * u) * sin(2 * .pi * 25.0 * t)
                let body = (sin(ph) + 0.55 * sin(ph * 2.0) + 0.32 * sin(ph * 3.0) + 0.14 * sin(ph * 4.0)) * 0.38
                let att = min(1.0, t / 0.022)
                let rel = u > 0.80 ? max(0.0, 1.0 - (u - 0.80) / 0.20) : 1.0
                var v = body * trill * att * rel * 0.29
                if t >= 0.18 {
                    let age = t - 0.18
                    let bell = sin(2 * .pi * 2150 * age) + 0.35 * sin(2 * .pi * 3380 * age)
                    v += bell * exp(-20 * age) * rel * 0.045
                }
                ptr[i] = Float(max(-0.85, min(0.85, v)))
            }
        }
    }

    /// 柯基元气双连“汪！汪！”合成：两声短促清脆小狗轻吠
    private func synthCorgiBark(pitchScale: Double = 1.0) -> AVAudioPCMBuffer? {
        let dur = 0.42
        return makeBuffer(duration: dur) { ptr, count in
            var ph1 = 0.0, ph2 = 0.0
            var lp = 0.0
            var seed: UInt64 = 0xC061B47F
            let barks: [(start: Double, len: Double, base: Double, gain: Double)] = [
                (0.00, 0.115, 365.0 * pitchScale, 0.30),
                (0.165, 0.125, 405.0 * pitchScale, 0.27),
            ]
            for i in 0..<count {
                let t = Double(i) / sampleRate
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let white = (Double((seed >> 33) & 0xFFFF) / 32768.0) - 1.0
                lp += (white - lp) * 0.22
                var sum = 0.0
                for (bIdx, b) in barks.enumerated() {
                    let age = t - b.start
                    guard age >= 0 && age < b.len else { continue }
                    let u = age / b.len
                    // 小狗吠叫：瞬间上挑“w-”后迅速回落“-af!”
                    let f = b.base * (0.85 + 0.70 * sin(min(1.0, u * 1.45) * .pi) - 0.28 * u)
                    let dph = 2.0 * .pi * f / sampleRate
                    if bIdx == 0 { ph1 += dph } else { ph2 += dph }
                    let ph = (bIdx == 0) ? ph1 : ph2
                    let tone = sin(ph) + 0.58 * sin(ph * 2.0) + 0.30 * sin(ph * 3.0) + 0.14 * sin(ph * 4.0)
                    let att = min(1.0, age / 0.012)
                    let dec = exp(-5.2 * u)
                    let chuff = lp * 0.18 * exp(-18.0 * u)
                    sum += (tone * 0.42 + chuff) * att * dec * b.gain
                }
                ptr[i] = Float(max(-0.85, min(0.85, sum)))
            }
        }
    }

    /// 波妞风女孩：浪花泡泡“噗嘟～” + 欢快清澈三连铃音
    private func synthPonyoSplashChime() -> AVAudioPCMBuffer? {
        let dur = 0.56
        return makeBuffer(duration: dur) { ptr, count in
            var bubblePh = 0.0
            let chimes: [(start: Double, freq: Double, dur: Double)] = [
                (0.05, 1046.50, 0.30), // C6
                (0.13, 1318.51, 0.32), // E6
                (0.21, 1567.98, 0.34), // G6
            ]
            for i in 0..<count {
                let t = Double(i) / sampleRate
                var v = 0.0
                if t < 0.12 {
                    let u = t / 0.12
                    let f = 340.0 + 780.0 * u * u
                    bubblePh += 2.0 * .pi * f / sampleRate
                    v += sin(bubblePh) * sin(u * .pi) * 0.22
                }
                for n in chimes {
                    let age = t - n.start
                    guard age >= 0 && age < n.dur else { continue }
                    let att = min(1.0, age / 0.006)
                    let dec = exp(-6.5 * age / n.dur)
                    let p = 2.0 * .pi * n.freq * age
                    v += (sin(p) + 0.30 * sin(p * 2.0)) * att * dec * 0.13
                }
                ptr[i] = Float(max(-0.8, min(0.8, v)))
            }
        }
    }

    /// 龙猫风森林精灵：治愈系温暖木质陶笛双音（G4 -> C5）
    private func synthTotoroOcarina() -> AVAudioPCMBuffer? {
        let dur = 0.62
        return makeBuffer(duration: dur) { ptr, count in
            var ph = 0.0
            var lp = 0.0
            var seed: UInt64 = 0x70706011
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let u = t / dur
                let trans = min(1.0, max(0.0, (u - 0.32) / 0.14))
                let smooth = trans * trans * (3 - 2 * trans)
                let f = (392.0 + (523.25 - 392.0) * smooth) * (1.0 + 0.008 * sin(2 * .pi * 5.6 * t))
                ph += 2.0 * .pi * f / sampleRate
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let white = (Double((seed >> 33) & 0xFFFF) / 32768.0) - 1.0
                lp += (white - lp) * 0.08
                let att = min(1.0, t / 0.045)
                let rel = u > 0.68 ? max(0.0, 1.0 - (u - 0.68) / 0.32) : 1.0
                let env = att * pow(rel, 1.5)
                let flute = sin(ph) + 0.14 * sin(ph * 2.0) + 0.04 * sin(ph * 3.0) + lp * 0.06
                ptr[i] = Float(max(-0.8, min(0.8, flute * env * 0.25)))
            }
        }
    }

    /// 煤炭球小精灵：撒落金平糖星星的晶莹高频弹跳音
    private func synthSootStarCandy() -> AVAudioPCMBuffer? {
        let dur = 0.48
        return makeBuffer(duration: dur) { ptr, count in
            let notes: [(start: Double, freq: Double, len: Double)] = [
                (0.00, 1318.51, 0.18), // E6
                (0.06, 1567.98, 0.19), // G6
                (0.12, 1975.53, 0.22), // B6
                (0.18, 2637.02, 0.28), // E7
            ]
            for i in 0..<count {
                let t = Double(i) / sampleRate
                var v = 0.0
                for n in notes {
                    let age = t - n.start
                    guard age >= 0 && age < n.len else { continue }
                    let att = min(1.0, age / 0.003)
                    let dec = exp(-9.5 * age / n.len)
                    let p = 2.0 * .pi * n.freq * age
                    v += (sin(p) + 0.24 * sin(p * 2.01) + 0.10 * sin(p * 3.0)) * att * dec * 0.12
                }
                ptr[i] = Float(max(-0.8, min(0.8, v)))
            }
        }
    }

    /// 嫩芽小白兔精灵：Q 弹弹簧“啵嘤～” + 嫩叶叮铃
    private func synthBunnyBoing() -> AVAudioPCMBuffer? {
        let dur = 0.42
        return makeBuffer(duration: dur) { ptr, count in
            var ph = 0.0
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let u = t / dur
                let f = 250.0 + 420.0 * (1.0 - exp(-9.0 * u)) + 45.0 * sin(2 * .pi * 18.0 * t) * exp(-5.0 * u)
                ph += 2.0 * .pi * f / sampleRate
                let boing = (sin(ph) + 0.22 * sin(ph * 2.0)) * min(1.0, t / 0.008) * exp(-5.5 * u) * 0.24
                let chimeAge = max(0.0, t - 0.07)
                let chime = t >= 0.07 ? sin(2 * .pi * 1760.0 * chimeAge) * exp(-12.0 * chimeAge) * 0.10 : 0.0
                ptr[i] = Float(max(-0.8, min(0.8, boing + chime)))
            }
        }
    }

    /// 青蛙帽萌娃：俏皮小青蛙“呱啵！”+ 水洼波纹泡泡
    private func synthFrogSplash() -> AVAudioPCMBuffer? {
        let dur = 0.42
        return makeBuffer(duration: dur) { ptr, count in
            var ph = 0.0
            for i in 0..<count {
                let t = Double(i) / sampleRate
                var v = 0.0
                for (st, len, f0, f1) in [(0.00, 0.11, 240.0, 520.0), (0.14, 0.14, 290.0, 660.0)] {
                    let age = t - st
                    guard age >= 0 && age < len else { continue }
                    let u = age / len
                    let f = f0 + (f1 - f0) * pow(u, 0.75)
                    ph += 2.0 * .pi * f / sampleRate
                    let warble = 0.72 + 0.28 * sin(2 * .pi * 38.0 * age)
                    let env = sin(u * .pi)
                    v += (sin(ph) + 0.35 * sin(ph * 2.0)) * env * warble * 0.22
                }
                ptr[i] = Float(max(-0.8, min(0.8, v)))
            }
        }
    }

    /// 轻柔水滴入水“滴答/扑通”微音
    private func synthWaterPop(amp: Double) -> AVAudioPCMBuffer? {
        let dur = 0.11
        return makeBuffer(duration: dur) { ptr, count in
            var ph = 0.0
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let u = t / dur
                let f = 520.0 + 980.0 * u * u
                ph += 2.0 * .pi * f / sampleRate
                let env = sin(min(1.0, u * 1.15) * .pi) * exp(-3.5 * u)
                ptr[i] = Float(sin(ph) * env * amp)
            }
        }
    }

    /// 伙伴相遇打招呼的轻柔温暖两音风铃
    private func synthGreetChime() -> AVAudioPCMBuffer? {
        let dur = 0.42
        return makeBuffer(duration: dur) { ptr, count in
            let notes: [(Double, Double)] = [(0.00, 880.0), (0.10, 1108.73)]
            for i in 0..<count {
                let t = Double(i) / sampleRate
                var v = 0.0
                for (st, f) in notes {
                    let age = t - st
                    guard age >= 0 else { continue }
                    let env = min(1.0, age / 0.008) * exp(-8.5 * age)
                    v += (sin(2 * .pi * f * age) + 0.20 * sin(4 * .pi * f * age)) * env * 0.09
                }
                ptr[i] = Float(max(-0.5, min(0.5, v)))
            }
        }
    }

    /// 撑伞滑翔轻柔微风“呼～”声
    private func synthUmbrellaWhoosh() -> AVAudioPCMBuffer? {
        let dur = 0.24
        return makeBuffer(duration: dur) { ptr, count in
            var lp = 0.0, bp = 0.0
            var seed: UInt64 = 0x99887766
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let u = t / dur
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                let w = (Double((seed >> 33) & 0xFFFF) / 32768.0) - 1.0
                lp += (w - lp) * (0.06 + 0.14 * sin(u * .pi))
                bp += (lp - bp) * 0.04
                let env = sin(u * .pi)
                ptr[i] = Float((lp - bp) * env * 0.16)
            }
        }
    }
}
