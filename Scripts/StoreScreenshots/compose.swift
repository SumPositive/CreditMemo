// compose.swift
// fastlane snapshot の画面写真に、言葉と背景を付けて App Store 用の画像を作る
//
// 使い方（リポジトリ直下で）:
//   xcrun swift Scripts/StoreScreenshots/compose.swift [--only ja] [--out フォルダ]
// 入力: fastlane/screenshots/<言語>/<機種>-<カット>.png
// 出力: fastlane/screenshots_store/<言語>/<機種>-<番号><名前>.png
//
// 文字組みは HTML(WebKit) に任せ、書き出しは App Store の指定サイズ・透過なしにそろえる
// 体調メモ（Condition）・モチメモ（Packlin）の同名スクリプトを元に、見た目は明細書風に変えている
// 言葉は azukid.com の取扱説明（docs/*/sumpo/CreditMemo/creditmemo.html の前段）と同じにする

import AppKit
import WebKit

// MARK: - 内容

/// 1枚分の言葉
struct Copy { let tab, title, text: String }

/// 場面（並び順がそのまま App Store の並び順になる）
enum Scene: Int, CaseIterable {
    case status, newPayment, menu, methods

    var fileName: String { ["01DebitStatus", "02NewPayment", "03Menu", "04PayMethods"][rawValue] }
    /// 取扱説明の前段と同じ色
    var tone: String { ["#b3403d", "#1f6fd1", "#7a4fc4", "#2a8048"][rawValue] }
    /// 端末に映す元画像
    var screen: String { ["03PaymentStatus", "02NewPayment", "01MainScreen", "04PayMethods"][rawValue] }
}

/// 折り返してよい位置は <wbr> で示す。韓国語は離したくない語を &nbsp; でつなぐ
let copies: [String: [Copy]] = [
    "ja": [
        Copy(tab: "引き落とし状況", title: "引き落とし前後を<wbr>1画面で", text: "直近15日・次の15日・確認待ち・済み。<wbr>口座から落ちる前に<wbr>合計を確かめられます"),
        Copy(tab: "新しい決済", title: "金額だけでも<wbr>保存できる", text: "よくある利用先を押せば、<wbr>決済手段とタグも入ります"),
        Copy(tab: "メニュー", title: "声でも<wbr>入力できる", text: "金額と利用先を<wbr>話すだけで<wbr>明細ができます。<wbr>直近15日の合計も<wbr>メニューで見えます"),
        Copy(tab: "決済手段", title: "カードごとに<wbr>締日と支払日", text: "締日/支払日型と<wbr>N日後型に対応。<wbr>カードごとに<wbr>引き落とし日を<wbr>割り出します"),
    ],
    "en-US": [
        Copy(tab: "Debit Status", title: "Before and after debit, on one screen", text: "Next 15 days, the 15 after, past due and paid. Check the total before it leaves your account."),
        Copy(tab: "New Payment", title: "Save with just the amount", text: "Tap a frequent payee to fill in the method and tags. Add the details later."),
        Copy(tab: "Menu", title: "Enter it by voice", text: "Say the amount and payee to create an entry. The recent total shows right on the menu."),
        Copy(tab: "Pay Methods", title: "Closing and payment day per card", text: "Supports closing/payment-day and N-day billing, so each card knows its debit date."),
    ],
    "de-DE": [
        Copy(tab: "Abbuchungsstatus", title: "Vor und nach der Abbuchung im Blick", text: "Nächste 15 Tage, die 15 danach, überfällig und bezahlt. Prüfe die Summe, bevor sie abgebucht wird."),
        Copy(tab: "Neue Zahlung", title: "Schon mit dem Betrag speichern", text: "Tippe auf einen häufigen Empfänger, und Methode und Tags werden ergänzt. Details später nachtragen."),
        Copy(tab: "Menü", title: "Auch per Sprache erfassen", text: "Sag Betrag und Empfänger, schon ist der Eintrag da. Die aktuelle Summe steht direkt im Menü."),
        Copy(tab: "Methoden", title: "Abrechnungs- und Zahltag je Karte", text: "Abrechnungs-/Zahltag oder N Tage: So kennt jede Karte ihren Abbuchungstag."),
    ],
    "ko": [
        Copy(tab: "출금 상태", title: "출금 전후를 한 화면에서", text: "최근 15일, 다음 15일, 확인 대기, 출금 완료. 계좌에서 빠져나가기 전에 합계를 확인할&nbsp;수&nbsp;있습니다"),
        Copy(tab: "새 결제", title: "금액만으로도 저장", text: "자주 쓰는 사용처를 누르면 결제 수단과 태그가 채워집니다. 자세한 내용은 나중에 고칠&nbsp;수&nbsp;있습니다"),
        Copy(tab: "메뉴", title: "음성으로도 입력", text: "금액과 사용처를 말하기만 하면 내역이 만들어집니다. 최근 15일 합계도 메뉴에서 볼&nbsp;수&nbsp;있습니다"),
        Copy(tab: "결제 수단", title: "카드마다 마감일과 결제일", text: "마감일/결제일형과 N일 후형에 대응해 카드마다 출금일을 계산합니다"),
    ],
    "zh-Hant": [
        Copy(tab: "扣款狀態", title: "扣款前後<wbr>一個畫面掌握", text: "近15天、接下來15天、<wbr>待確認、已扣款。<wbr>從帳戶扣款前<wbr>先確認合計"),
        Copy(tab: "新建付款", title: "只填金額<wbr>也能儲存", text: "點一下常用商家，<wbr>付款方式與標籤<wbr>也會一併填入。<wbr>細節之後再補"),
        Copy(tab: "選單", title: "也能<wbr>用語音輸入", text: "只要說出金額與商家，<wbr>就能建立明細。<wbr>近15天合計<wbr>也顯示在選單上"),
        Copy(tab: "付款方式", title: "每張卡的<wbr>結算日與付款日", text: "支援結算日/付款日型<wbr>與N天後型，<wbr>依卡片算出扣款日"),
    ],
]

/// 機種ごとの大きさと配置（数値は書き出し画像のピクセル）
struct Device {
    let name: String
    let width, height: Int
    let pad, pill, title, body: Int       // 余白と文字の大きさ
    let textHeight: Int                   // 文字部分の最低の高さ（4枚で端末の位置をそろえる）
    let screenWidth, bezel, radius: Int   // 端末の幅・縁の太さ・角丸
    /// この機種の画面写真がまだ無いときに代わりに使う機種
    var fallback: String? = nil
    /// メニューの場面で、左の列（サイドバー）を切り抜いて拡大する（iPad は右側が空のため）
    var sidebarMenu = false
}

let devices = [
    Device(name: "iPhone 17 Pro Max", width: 1320, height: 2868,
           pad: 96, pill: 54, title: 116, body: 58, textHeight: 880,
           screenWidth: 1100, bezel: 24, radius: 150),
    Device(name: "iPad Pro 13-inch (M5)", width: 2064, height: 2752,
           pad: 150, pill: 66, title: 160, body: 72, textHeight: 1190,
           screenWidth: 1680, bezel: 40, radius: 90, sidebarMenu: true),
    // 縦が短いので文字を小さめにし、端末の下は切り落とす
    Device(name: "iPhone Duo", width: 1398, height: 2034,
           pad: 100, pill: 44, title: 100, body: 46, textHeight: 710,
           screenWidth: 1080, bezel: 24, radius: 110,
           fallback: "iPhone 17 Pro Max"),
]

// MARK: - 引数

func option(_ name: String) -> String? {
    guard let i = CommandLine.arguments.firstIndex(of: name),
          i + 1 < CommandLine.arguments.count else { return nil }
    return CommandLine.arguments[i + 1]
}

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let source = root.appendingPathComponent("fastlane/screenshots")
let output = option("--out").map { URL(fileURLWithPath: $0) }
    ?? root.appendingPathComponent("fastlane/screenshots_store")
let locales = option("--only").map { [$0] }
    ?? ["ja", "en-US", "de-DE", "ko", "zh-Hant"]
let work = FileManager.default.temporaryDirectory
    .appendingPathComponent("store-screenshots-\(ProcessInfo.processInfo.processIdentifier)")
try FileManager.default.createDirectory(at: work, withIntermediateDirectories: true)

// MARK: - 画像

func loadImage(_ url: URL) -> CGImage {
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        fail("元の画面写真がありません: \(url.path)\n先に fastlane screenshots を実行してください")
    }
    return image
}

func writePNG(_ image: CGImage, _ url: URL) {
    guard let dst = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil) else {
        fail("書き出せません: \(url.path)")
    }
    CGImageDestinationAddImage(dst, image, nil)
    guard CGImageDestinationFinalize(dst) else { fail("書き出せません: \(url.path)") }
}

/// 透過なしの決まった大きさへ描き直す
func flatten(_ image: CGImage, width: Int, height: Int) -> CGImage {
    let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.interpolationQuality = .high
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    return ctx.makeImage()!
}

/// iPad のメニュー（左の列）の範囲を返す。
/// 上の見出し（白）の下から、灰色の地に項目が描かれている最後の行の少し下まで
func sidebarRect(_ image: CGImage) -> CGRect {
    let w = image.width, h = image.height
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    let p = ctx.data!.bindMemory(to: UInt8.self, capacity: w * h * 4)
    func rgb(_ x: Int, _ y: Int) -> (Int, Int, Int) {
        let i = (y * w + x) * 4
        return (Int(p[i]), Int(p[i + 1]), Int(p[i + 2]))
    }
    // 列の右端: 中ほどの高さで、灰色の地から白に変わる位置
    let mid = h / 2, bg = rgb(20, mid)
    var right = 20
    while right < w / 2, rgb(right, mid) == bg { right += 1 }
    // 上端: 左端の列で、白い見出しが終わって地の色になる位置
    var top = 0
    while top < h / 2, rgb(20, top) != bg { top += 1 }
    // 下端: 地の色と違う画素がある最後の行
    var last = top
    for y in stride(from: top, to: h, by: 2) {
        for x in stride(from: 30, to: right - 30, by: 3) where rgb(x, y) != bg { last = y; break }
    }
    let bottom = min(h, last + 90)
    return CGRect(x: 0, y: top, width: right, height: bottom - top)
}

/// 元の画面写真。この機種の分が無ければ代わりの機種の分を使う（一度だけ知らせる）
var warned = Set<String>()
func shot(_ name: String, _ d: Device, _ locale: String) -> URL {
    let own = source.appendingPathComponent("\(locale)/\(d.name)-\(name).png")
    guard let other = d.fallback, !FileManager.default.fileExists(atPath: own.path) else { return own }
    if warned.insert("\(locale) \(d.name)").inserted {
        print("注意: \(locale) の \(d.name) の画面写真が無いので \(other) の分で代用します")
    }
    return source.appendingPathComponent("\(locale)/\(other)-\(name).png")
}

// MARK: - HTML

func html(_ scene: Scene, _ d: Device, _ locale: String) -> String {
    let copy = copies[locale]![scene.rawValue]
    // 別ボリュームの画像は WebKit が読めないことがあるので、作業フォルダへ写す
    let file = "\(locale)-\(d.width)-\(scene.rawValue).png"
    var view = "<div class='screen'><img src='\(file)'></div>"
    if scene == .menu && d.sidebarMenu {
        let image = loadImage(shot(scene.screen, d, locale))
        let rect = sidebarRect(image)
        writePNG(image.cropping(to: rect)!, work.appendingPathComponent(file))
        // 残りの高さに収まる幅にする（上下に少し余白）
        let room = Double(d.height - d.textHeight) * 0.9
        let width = min(1200, Int(room * rect.width / rect.height))
        view = "<div class='panel' style='width: \(width)px'><img src='\(file)'></div>"
    } else {
        writePNG(loadImage(shot(scene.screen, d, locale)), work.appendingPathComponent(file))
    }
    // 英語・ドイツ語の見出しは長いので、1行に収まりやすい大きさにする
    let latin = !["ja", "ko", "zh-Hant"].contains(locale)
    let title = latin ? Int(Double(d.title) * 0.8) : d.title
    let top = Int(Double(d.pad) * 0.7)      // 明細の上の余白
    let side = Int(Double(d.pad) * 0.55)    // 明細の左右の余白
    let teeth = Int(Double(d.pad) * 0.28)   // 下端のギザギザの高さ
    let number = String(format: "No.%02d", scene.rawValue + 1)
    return """
    <!DOCTYPE html><html lang="\(locale)"><meta charset="utf-8"><style>
    * { margin: 0; padding: 0; box-sizing: border-box; }
    html, body { width: \(d.width)px; height: \(d.height)px; overflow: hidden; }
    /* 明細書の見た目: クリーム色の紙に、ちぎった明細を重ねる */
    body {
      --tone: \(scene.tone);
      --slip: #fffdf8;
      font-family: -apple-system, "Hiragino Sans", sans-serif;
      color: #2a211c;
      background:
        radial-gradient(rgba(70,45,20,.07) 2px, transparent 2.5px) 0 0 / 34px 34px,
        linear-gradient(180deg,
          color-mix(in srgb, var(--tone) 8%, #f4ecde) 0%,
          color-mix(in srgb, var(--tone) 16%, #f1e7d6) 45%,
          color-mix(in srgb, var(--tone) 34%, #ecdfca) 100%);
      word-break: keep-all; overflow-wrap: anywhere;
    }
    .text { position: relative; z-index: 2; min-height: \(d.textHeight)px; padding: \(top)px \(side)px \(teeth)px; }
    .slip {
      position: relative; min-height: \(d.textHeight - top - teeth)px;
      padding: \(Int(Double(d.pad) * 0.6))px \(Int(Double(d.pad) * 0.65))px \(Int(Double(d.pad) * 0.5))px;
      background: var(--slip); border-top: \(max(10, d.pad / 8))px solid var(--tone);
      filter: drop-shadow(0 14px 22px rgba(70,45,20,.22));
    }
    /* 下端のギザギザ（ちぎった跡） */
    .slip::after {
      content: ""; position: absolute; left: 0; right: 0; top: 100%; height: \(teeth)px;
      background: conic-gradient(from -45deg at 50% 100%, var(--slip) 90deg, transparent 0) 0 0 / \(teeth * 2)px \(teeth)px repeat-x;
    }
    .meta {
      display: flex; justify-content: space-between; align-items: baseline; gap: 1em;
      padding-bottom: .55em; border-bottom: \(max(4, d.pad / 25))px dashed rgba(70,45,20,.3);
      color: var(--tone); font-size: \(d.pill)px; font-weight: 700; line-height: 1.3;
    }
    .no { font-family: "SF Mono", Menlo, monospace; letter-spacing: .06em; }
    h1 { margin-top: .45em; font-size: \(title)px; font-weight: 800; line-height: 1.25; text-wrap: balance; }
    p { margin-top: .5em; font-size: \(d.body)px; font-weight: 500; line-height: 1.5; color: #6b5c50; text-wrap: balance; }
    img { display: block; width: 100%; }
    main { position: relative; z-index: 1; margin-top: -\(teeth)px; }
    /* 端末は紙の上に少し傾けて置く */
    .screen {
      width: \(d.screenWidth)px; margin: 0 auto; overflow: hidden; background: #fff;
      border: \(d.bezel)px solid #1d1d1f; border-radius: \(d.radius)px;
      box-shadow: 0 30px 70px rgba(70,45,20,.35);
      transform: translateX(3%) rotate(3deg); transform-origin: 50% 0;
    }
    /* 切り抜いたメニューは逆へ傾ける */
    .panel {
      margin: 60px auto 0; overflow: hidden; border-radius: 56px;
      box-shadow: 0 30px 70px rgba(70,45,20,.35); transform: rotate(-3deg);
    }
    </style><body>
    <div class="text"><div class="slip">
      <div class="meta"><span class="no">\(number)</span><span>\(copy.tab)</span></div>
      <h1>\(copy.title)</h1><p>\(copy.text)</p>
    </div></div>
    <main>\(view)</main>
    </body></html>
    """
}

// MARK: - 書き出し

/// 1枚ずつ順に読み込んで撮る
final class Renderer: NSObject, WKNavigationDelegate {
    private var jobs: [(Scene, Device, String)] = []
    private let web = WKWebView(frame: .zero)
    private var count = 0

    override init() {
        super.init()
        web.navigationDelegate = self
        for locale in locales {
            guard copies[locale] != nil else { fail("未対応の言語です: \(locale)") }
            for d in devices { for s in Scene.allCases { jobs.append((s, d, locale)) } }
        }
    }

    func next() {
        guard let (scene, d, locale) = jobs.first else {
            try? FileManager.default.removeItem(at: work)
            print("\(count) 枚を書き出しました: \(output.path)")
            exit(0)
        }
        web.setFrameSize(NSSize(width: d.width, height: d.height))
        let page = work.appendingPathComponent("page.html")
        try! html(scene, d, locale).write(to: page, atomically: true, encoding: .utf8)
        web.loadFileURL(page, allowingReadAccessTo: work)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let (scene, d, locale) = jobs.removeFirst()
        // 文字が想定より高いと端末の位置がずれるので知らせる。画像の読み込み漏れは失敗にする
        let js = """
        [[...document.images].every(i => i.complete && 0 < i.naturalWidth),
         document.querySelector('.text').offsetHeight]
        """
        webView.evaluateJavaScript(js) { result, _ in
            let values = result as? [Any] ?? []
            guard values.first as? Bool == true else { fail("画像を読み込めません: \(locale) \(d.name) \(scene.fileName)") }
            if let height = values.last as? Int, d.textHeight < height {
                print("注意: 文字が \(height - d.textHeight)px はみ出して端末が下がります: \(locale) \(d.name) \(scene.fileName)")
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                webView.takeSnapshot(with: nil) { image, error in
                    guard let cg = image?.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
                        fail("撮影に失敗しました: \(String(describing: error))")
                    }
                    let dir = output.appendingPathComponent(locale)
                    try! FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                    writePNG(flatten(cg, width: d.width, height: d.height),
                             dir.appendingPathComponent("\(d.name)-\(scene.fileName).png"))
                    self.count += 1
                    self.next()
                }
            }
        }
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
let renderer = Renderer()
renderer.next()
app.run()
