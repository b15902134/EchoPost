// Run with Xcode RunCodeSnippet in EPCardExport.swift on an iOS simulator.
// This check uses a disposable store and bundled artwork. No network or user data.
import WebKit
import UIKit

do {
    let store = EPStore(inMemory: true)
    defer { try? FileManager.default.removeItem(at: store.mediaRoot) }
    var card = EPCard()
    card.kind = .memory
    card.title = "紙上風景 <日記> & 星夜"
    card.message = String(repeating: "長信 🌊 <b>原文</b> & 風景\n", count: 16)
    card.applyTemplate(.voyage)
    guard let data = UIImage(named: "MetArt436535")?.jpegData(compressionQuality: 0.7) else {
        throw EPFailure.message("Missing test artwork")
    }
    let photo = store.newMediaURL(extension: "jpg")
    try data.write(to: photo)
    card.imageFile = photo.lastPathComponent
    let config = WKWebViewConfiguration()
    config.websiteDataStore = .nonPersistent()
    let web = WKWebView(frame: CGRect(x: 0, y: 0, width: 320, height: 568), configuration: config)
    let window = UIWindow(frame: web.bounds)
    let host = UIViewController()
    window.rootViewController = host
    host.view.addSubview(web)
    window.isHidden = false
    defer { window.isHidden = true }
    func check(_ label: String, _ script: String) async throws {
        guard try await web.evaluateJavaScript(script) as? Bool == true else {
            throw EPFailure.message("Failed: " + label)
        }
        print("PASS", label)
    }
    for sealed in [true, false] {
        window.overrideUserInterfaceStyle = sealed ? .dark : .light
        web.overrideUserInterfaceStyle = window.overrideUserInterfaceStyle
        let doc = try await EPHTMLPostcard(card: card, store: store, options: EPWebOptions(seal: sealed))
        // Preview hosts may ignore UIKit appearance overrides. Exercise each CSS branch explicitly.
        let page = String(decoding: doc.data, as: UTF8.self)
            .replacingOccurrences(of: "@media(prefers-color-scheme:dark)", with: sealed ? "@media all" : "@media print")
        web.loadHTMLString(page, baseURL: nil)
        try await Task.sleep(for: .milliseconds(1300))
        for _ in 0..<80 {
            if !web.isLoading { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        let sheet = sealed ? "#202528" : "#fffdf7"
        try await check("paper " + sheet, "getComputedStyle(document.body).getPropertyValue('--sheet').trim() === '\(sheet)'")
        try await check("single silent card", "!document.querySelector('audio,.player,.photoArrow,#reply,#ticket,#secret,#locked') && innerWidth >= document.body.scrollWidth")
        try await check("seal state", "(document.querySelector('#wax').offsetWidth > 0) === \(sealed)")
        if sealed {
            try await check("open envelope", "document.querySelector('#wax').click(); document.querySelector('#unseal').checked")
        }
        try await check("keyboard flip", "document.body.dispatchEvent(new KeyboardEvent('keydown',{key:'f',bubbles:true})); document.querySelector('#flip').checked")
        try await Task.sleep(for: .milliseconds(550))
        try await check("back", "document.querySelector('#back').offsetWidth>0 && !document.querySelector('#ink')")
        try await check("plain text and scrolling", """
        document.querySelector('#tools').click();
        document.querySelector('#reader').click();
        const article=document.querySelector('#reading article');
        article.textContent.includes('<b>原文</b>') && !article.children.length && article.scrollHeight>article.clientHeight
        """)
        try await check("reading size and progress", """
        const fractionRead=()=>article.scrollTop/(article.scrollHeight-article.clientHeight);
        article.scrollTop=(article.scrollHeight-article.clientHeight)*0.54;
        const oldSize=parseFloat(getComputedStyle(article).fontSize);
        document.querySelector('#typeSize').click();
        Math.abs(fractionRead()-0.54)<0.02 && parseFloat(getComputedStyle(article).fontSize)>oldSize
        """)
        try await check("reopen letter", """
        document.querySelector('#closeReading').click();
        document.querySelector('#tools').click();
        document.querySelector('#reader').click();
        Math.abs(fractionRead()-0.54)<0.02
        """)
        try await check("motion off", """
        document.querySelector('#closeReading').click();
        document.querySelector('#tools').click();
        if(!document.querySelector('#motion').disabled)document.querySelector('#motion').click();
        document.querySelector('#closeMenu').click();
        document.body.classList.contains('quiet')
        """)
        try await check("fit", """
        document.querySelector('#tools').click();
        document.querySelector('#focusMode').click();
        document.body.scrollWidth<=innerWidth && document.querySelector('.stage').offsetHeight<=innerHeight
        """)
    }
    card.albumPhotos = [data]
    let album = try await EPHTMLPostcard(card: card, store: store)
    web.loadHTMLString(String(decoding: album.data, as: UTF8.self), baseURL: nil)
    try await Task.sleep(for: .milliseconds(1300))
    for _ in 0..<80 {
        if !web.isLoading { break }
        try await Task.sleep(for: .milliseconds(100))
    }
    try await check("retain visible photo while decoding", """
    const next=()=>document.querySelector('.next').click();
    let resolvePhoto;
    photos[1].decode=()=>new Promise(resolve=>{resolvePhoto=resolve});
    next();
    stage.hasAttribute('aria-busy') && photos[0].offsetWidth>0 && photos[1].offsetWidth===0
    """)
    try await check("cancel outdated request", """
    document.querySelector('.prev').click();
    resolvePhoto();
    !stage.hasAttribute('aria-busy')
    """)
    try await check("keep last selection", "page===0 && photos[0].offsetWidth>0")
    try await check("background during decode", """
    next();
    window.dispatchEvent(new Event('pagehide'));
    resolvePhoto();
    window.dispatchEvent(new Event('pageshow'));
    !stage.hasAttribute('aria-busy')
    """)
    try await check("recover after background", "page===0 && !document.body.classList.contains('suspended')")
    try await check("start new request", "delete photos[1].decode;next();true")
    for _ in 0..<40 {
        if try await web.evaluateJavaScript("page===1") as? Bool == true { break }
        try await Task.sleep(for: .milliseconds(50))
    }
    try await check("display next image", "page===1 && photos[1].offsetWidth>0 && photos[0].offsetWidth===0")
    print("PASS HTML regression")
} catch {
    print("FAIL", error.localizedDescription)
}
