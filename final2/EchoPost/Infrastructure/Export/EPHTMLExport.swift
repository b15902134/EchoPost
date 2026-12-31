import SwiftUI
import UniformTypeIdentifiers

struct EPHTMLPostcard: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .html) { $0.data }
            .suggestedFileName("EchoPost.html")
    }

    private static func escaped(_ text: String) -> String {
        text.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    @MainActor
    init(card: EPCard, store: EPStore, options: EPWebOptions = EPWebOptions()) async throws {
        let theme = EPWebTheme(card.template)
        guard !card.isLocked, !card.needsMediaDownload,
              card.kind != .received || card.openedAt != nil else {
            throw EPFailure.message(String(localized: "請先開封並下載明信片。", bundle: EPInterfaceLanguage.bundle))
        }
        let imageURL = store.fileURL(card.imageFile)
        if card.imageFile != nil && !(imageURL.map { FileManager.default.fileExists(atPath: $0.path) } ?? false) {
            throw EPFailure.message(String(localized: "找不到照片，無法匯出完整明信片。", bundle: EPInterfaceLanguage.bundle))
        }
        let title = Self.escaped(card.displayTitle)
        let count = 1 + (card.albumPhotos?.count ?? 0)
        var fronts = ""
        // Render one page at a time so the browser needs no fonts or remote assets.
        for page in 0..<count {
            try Task.checkCancellation()
            let document = try autoreleasepool {
                try EPCardImageDocument(card: card, imageURL: imageURL, back: false,
                                        albumPage: page, forWeb: true)
            }
            let encoded = document.data.base64EncodedString()
            let frame = document.photoBounds.flatMap { $0.isEmpty ? nil : $0 } ?? CGRect(x: 0, y: 0, width: 1, height: 0.7)
            fronts += "<img data-crop=\"\(document.photoBounds?.isEmpty == false && (imageURL != nil || page > 0 || card.isDemo) ? "yes" : "no")\" data-height=\"\(frame.height * 100)%\" data-left=\"\(frame.minX * 100)%\" data-right=\"\((1 - frame.maxX) * 100)%\" data-y=\"\(frame.midY * 100)%\" alt=\"\(title) · \(epText("照片", "Photo")) \(page + 1)\" src=\"data:image/png;base64,\(encoded)\">"
            await Task.yield()
        }
        let back = try EPCardImageDocument(card: card, imageURL: imageURL, back: true, forWeb: true)
        let message = Self.escaped([card.recipient, card.message, card.sender].joined(separator: " "))
        let arrows = count > 1 ? """
        <button class="photoArrow prev" aria-label="\(epText("上一張照片", "Previous photo"))"><svg viewBox="0 0 24 24"><path d="M15 5L8 12L15 19"/></svg></button>
        <button class="photoArrow next" aria-label="\(epText("下一張照片", "Next photo"))"><svg viewBox="0 0 24 24"><path d="M9 5L16 12L9 19"/></svg></button>
        """ : ""
        var player = ""
        var samples = card.waveform
        if card.hasSound {
            guard let url = store.fileURL(card.audioFile) else { throw EPFailure.message(String(localized: "請先下載錄音。", bundle: EPInterfaceLanguage.bundle)) }
            let bytes = try await Task.detached(priority: .userInitiated) { try Data(contentsOf: url) }.value
            try Task.checkCancellation()
            guard !bytes.isEmpty else { throw EPFailure.message(String(localized: "錄音檔是空的。", bundle: EPInterfaceLanguage.bundle)) }
            if samples.isEmpty { samples = (try? await EPAudioAnalysis.waveform(from: url)) ?? [] }
            let mime = bytes.starts(with: Data("RIFF".utf8)) ? "audio/wav" : "audio/mp4"
            player = "<audio controls preload=\"metadata\" aria-label=\"\(epText("明信片音訊", "Postcard audio"))\" src=\"data:\(mime);base64,\(bytes.base64EncodedString())\"></audio>"
        }
        if !player.isEmpty {
            let options = card.cardDesign.studioOptions
            let style = options.wave
            let circular = [EPWaveStyle.ring, .orbit, .fingerprint, .vinyl, .halo].contains(style)
            let wave = EPArtWave(weight: options.waveWeight ?? 1, samples: samples, style: style, color: .white, progress: 1)
                .frame(width: circular ? 44 : 256, height: 44)
            let renderer = ImageRenderer(content: wave)
            renderer.scale = 3
            #if os(iOS)
            let mask = renderer.uiImage?.pngData()
            #else
            let mask = renderer.nsImage?.tiffRepresentation.flatMap { NSBitmapImageRep(data: $0) }?
                .representation(using: .png, properties: [:])
            #endif
            let graphic = mask.map { "--wave:url(data:image/png;base64,\($0.base64EncodedString()))" } ?? ""
            player += """
            <section class="player" hidden>
              <button id="play" aria-label="\(epText("播放", "Play"))"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M7 4L21 12L7 20Z"/></svg></button>
              <div class="track"><div class="bars\(circular ? " radial" : "")" data-wave="\(style.rawValue)" aria-hidden="true" style="\(graphic)"></div>
                <input type="range" id="seek" aria-label="\(epText("播放進度", "Playback position"))" min="0" max="1000" value="0" disabled>
              </div>
              <time id="clock">0:00</time>
            </section>
            """
        }
        let levels = samples.filter(\.isFinite).map { String(min(1,max(0,$0))) }.joined(separator:",")
        let stamp = options.stamp.map { "<video id=\"stamp\" loop muted playsinline preload=\"metadata\" aria-label=\"\(epText("動態郵票","Video stamp"))\" src=\"data:video/mp4;base64,\($0.base64EncodedString())\"></video>" } ?? ""
        let captions = options.captions.split(separator:"\n").enumerated().map { index, line in
            let start = options.captions == options.original && options.times.indices.contains(index) ? options.times[index] : -1
            return "<span data-start=\"\(start)\">\(Self.escaped(String(line)))</span>"
        }.joined()
        let nonce = UUID().uuidString
        let html = """
        <!doctype html>
        <html lang="\(epText("zh-Hant", "en"))"><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width,initial-scale=1">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none';script-src 'nonce-\(nonce)';style-src 'unsafe-inline';img-src data:;media-src data:;base-uri 'none';form-action 'none'">
        <title>\(title) · EchoPost</title>
        <style>
        *{box-sizing:border-box}
        :root{color-scheme:light dark;--ink:#173c32;--muted:#695942;--line:#bda989;--sheet:#fffaf0;--gold:#af6938;--ground:#f5f0e6;--glow:#fffdf6}
        body{margin:0;min-height:100svh;color:var(--ink);font:16px system-ui;text-align:center;
          background:var(--ground);overflow-x:clip}
        main{width:min(90%,460px);margin:auto;padding:clamp(18px,4svh,48px) 0 max(24px,env(safe-area-inset-bottom))}
        header{display:flex;gap:12px;align-items:center;justify-content:center;letter-spacing:.24em;font:600 13px Georgia,serif}
        header:before,header:after{content:"";height:1px;background:var(--line);flex:1}
        header svg{width:26px;height:22px;stroke:var(--gold);fill:none;stroke-width:1.5}
        h1{font:600 clamp(23px,5vw,31px)/1.32 Georgia,"Songti TC",serif;letter-spacing:.025em;margin:16px 0 7px;overflow-wrap:anywhere}
        .date{display:block;font:12px ui-monospace,monospace;letter-spacing:.16em;color:var(--muted);margin-bottom:12px}
        input:not([type=range]){position:absolute;opacity:0;width:1px;height:1px}
        label,button{cursor:pointer;color:inherit}
        button:focus-visible,.track:focus-within,#flip:focus-visible+.letter{outline:3px solid var(--gold);outline-offset:2px}
        .stage{position:relative;margin:22px 0;isolation:isolate}
        .letter{display:block;touch-action:pan-y pinch-zoom;user-select:none;-webkit-user-select:none;-webkit-tap-highlight-color:transparent}
        .card,.face{display:block;border-radius:9px}
        .card{background:var(--sheet);box-shadow:0 14px 30px -12px #24180955,0 2px 5px #24180918}
        img{width:100%;height:auto;display:block;border-radius:9px;pointer-events:none}
        .album img:not(:first-child),#back,#flip:checked+.letter #front,#flip:checked~.photoArrow{display:none}
        #flip:checked+.letter #back{display:block}
        .photoArrow{position:absolute;top:calc(var(--photo-y) - 22px);width:44px;height:44px;padding:0;display:grid;place-items:center;
          background:none;border:0;touch-action:manipulation;z-index:2}
        .prev{left:calc(var(--photo-left) - 3px)}.next{right:calc(var(--photo-right) - 3px)}
        .photoArrow svg{width:26px;height:26px;padding:6px;border-radius:50%;background:var(--sheet);stroke:var(--ink);
          stroke-width:2.4;stroke-linecap:round;stroke-linejoin:round;fill:none;box-shadow:0 2px 8px #13211f40;border:1px solid var(--line)}
        .photoArrow:active svg{background:var(--ink);stroke:var(--sheet)}
        @media(prefers-reduced-motion:no-preference){
            .stage:not(.settled) .photoArrow{animation:reveal 2.4s backwards}
            @keyframes reveal{0%,85%{opacity:0}100%{opacity:1}}
        }
        .stage.settled .letter{animation:none}
        .stage.settled :is(.envelope,.flap,.pocket){display:none}
        .envelope,.pocket,.flap{position:absolute;inset:0;pointer-events:none;opacity:0;border-radius:9px}
        .envelope{background:#a97852;z-index:-1;box-shadow:0 12px 26px #60402133}
        .pocket{background:conic-gradient(from 45deg at 50% 46%,#e6cca2 0 25%,#f8e7c8 25% 50%,#ecd5ae 50%);clip-path:polygon(0 0,50% 46%,100% 0,100% 100%,0 100%)}
        .flap{height:55%;background:linear-gradient(#fff0d2,#dfb985);clip-path:polygon(0 0,100% 0,50% 100%);transform-origin:top}
        @media(prefers-reduced-motion:no-preference){
            .envelope,.pocket{animation:drop 2.4s backwards}
            .flap{animation:open 2.4s backwards}
            .letter{animation:extract 2.4s backwards}
        }
        @keyframes open{
            0%,12%{opacity:1;transform:rotateX(0)}
            31%{opacity:1;transform:rotateX(90deg)}
            32%,46%{opacity:1;z-index:-1}
            46%{transform:rotateX(178deg)}
            64%,100%{opacity:0;transform:rotateX(178deg);z-index:-1}
        }
        @keyframes drop{
            0%,44%{opacity:1;transform:translateY(0)}
            76%,100%{opacity:0;transform:translateY(65%)}
        }
        @keyframes extract{
            0%,12%{transform:scale(.94);opacity:0}
            31%,40%{transform:scale(.94);opacity:1}
            66%{transform:translateY(-12%) scale(.94)}
            100%{transform:none}
        }
        audio{width:100%}
        .player:not([hidden]){display:flex;gap:14px;align-items:center;padding:10px 16px 10px 10px;background:var(--sheet);border:1px solid var(--line);border-radius:36px;box-shadow:0 5px 18px #2418090c}
        #play{width:46px;height:46px;display:grid;place-items:center;border:0;border-radius:50%;background:var(--ink);color:var(--sheet);flex:none}
        #play svg{width:24px;fill:currentColor}\n        @media print{.envelope,.flap,.pocket,.player,audio{display:none!important}.letter{animation:none!important}}
        .track{flex:1;min-width:0;position:relative;border-radius:6px}
        .bars{height:44px;position:relative;--fill:linear-gradient(to right,var(--ink) var(--pos,0%),var(--line) 0)}
        .bars canvas{display:block;width:100%;height:44px;color:var(--ink);border-color:var(--line)}
        .bars.radial canvas{width:44px;margin:auto}
        .bars.radial:after,.bars.empty:after{content:"";position:absolute;inset:20px 0;background:var(--fill);border-radius:4px}
        .bars.radial:not(.empty):after{clip-path:polygon(0 0,calc(50% - 24px) 0,calc(50% - 24px) 100%,calc(50% + 24px) 100%,calc(50% + 24px) 0,100% 0,100% 100%,0 100%)}
        .track:after{content:"";position:absolute;left:var(--position,0%);top:50%;width:8px;height:8px;border-radius:50%;background:var(--ink);box-shadow:0 0 0 2px var(--sheet);transform:translate(-50%,-50%);pointer-events:none}
        #seek{position:absolute;inset:0;opacity:0;width:100%;height:100%;margin:0;cursor:pointer}
        #clock{font:600 13px ui-monospace,monospace}
        @media(max-height:520px) and (orientation:landscape){main{padding-top:10px;width:min(70vw,430px)}h1{font-size:20px;margin:6px}}
        @media(prefers-color-scheme:dark){:root{--ground:#0c1c19;--glow:#24433a;--ink:#ffeac1;--sheet:#172e28;--line:#877859;--muted:#dbc7a3;--gold:#e5b979}}
        \(Self.experienceStyle)
        \(theme.css)
        </style></head><body data-template="\(card.template.rawValue)" class="\(theme.layout)">
        <main>
        <button id="tools" aria-label="\(epText("明信片選單", "Postcard menu"))">•••</button>
        <header><svg viewBox="0 0 28 22" aria-hidden="true"><rect x="2" y="3" width="24" height="16" rx="2"/><path d="M3 4L14 13L25 4M3 18L11 11M25 18L17 11"/></svg>ECHO POST</header>
        <h1>\(title)</h1>
        <span class="date">\(card.createdAt.formatted(.dateTime.year().month(.twoDigits).day(.twoDigits).locale(Locale(identifier: "zh_TW"))).replacingOccurrences(of: "/", with: " · "))</span>
        <input id="unseal" type="checkbox" autocomplete="off" aria-label="\(epText("拆信", "Open letter"))" \(options.seal ? "" : "checked")>
        <div class="stage">
            <div class="envelope"></div>
            <input type="checkbox" id="flip" aria-label="\(epText("顯示明信片背面", "Show postcard back"))">
            <label class="letter" for="flip"><span class="card">
                <span class="face \(count > 1 ? "album" : "")" id="front">\(fronts)\(stamp)</span>
                <span class="face" id="back"><img alt="\(epText("明信片背面", "Postcard back")) \(message)" src="data:image/png;base64,\(back.data.base64EncodedString())"></span>
            </span></label>
            \(arrows)
            <label for="unseal" id="wax"><span aria-hidden="true">E</span></label>
            <div class="pocket"></div><div class="flap" aria-hidden="true"></div>
        </div>
        <div hidden id="lines">\(captions)</div>
        <div id="subtitles" hidden dir="auto"></div>
        \(player)
        <span hidden id="inkSource">\(Self.escaped(card.message))</span>
        \(Self.experienceMenu)
        </main>
        <script nonce="\(nonce)">
        const letter = document.querySelector('.letter');
        const flip = document.getElementById('flip');
        const stage = letter.parentElement, card = letter.querySelector('.card');
        const photos = Array.from(document.querySelectorAll('#front img'));
        let start, swiped = false, page = 0, turning = null;
        function settle(){
            stage.classList.add('settled');
            clearBend();card.classList.remove('turning');
            if (turning) { turning.cancel(); turning = null; }
            updateFaces();
        }
        function updateFaces() {
            const back = flip.checked;
            document.getElementById('front').style.display = back ? 'none' : 'block';
            document.getElementById('back').style.display = back ? 'block' : 'none';
            document.getElementById('front').ariaHidden = String(back);
            document.getElementById('back').ariaHidden = String(!back);
            stage.dispatchEvent(new Event('facechange'));
        }
        function positionArrows() {
            for (const key of ['left','right','y']) {
                stage.style.setProperty('--photo-' + key, photos[page].dataset[key]);
            }
        }
        positionArrows();
        let requestedPage=0, photoRequest=0;
        function cancelPhoto(){
            photoRequest++;
            requestedPage=page;
            stage.removeAttribute('aria-busy');
        }
        async function changePhoto(delta) {
            if(flip.checked || turning || photos.length<2)return;
            const request=++photoRequest;
            requestedPage=(requestedPage+delta+photos.length)%photos.length;
            const next=photos[requestedPage];
            if(requestedPage===page){cancelPhoto();return}
            stage.setAttribute('aria-busy','true');
            try {
                if(next.decode)await next.decode();
                else if(!next.complete)await new Promise((resolve,reject)=>{
                    next.addEventListener('load',resolve,{once:true});
                    next.addEventListener('error',reject,{once:true});
                });
            } catch {
                if(request!==photoRequest)return;
            }
            if(request!==photoRequest)return;
            if(!next.naturalWidth||flip.checked||document.hidden){
                cancelPhoto();
                if(!next.naturalWidth)stage.dispatchEvent(new Event('photofailure'));
                return;
            }
            stage.removeAttribute('aria-busy');
            stage.classList.add('settled');
            page=requestedPage;
            positionArrows();
            photos.forEach((photo,i)=>photo.style.display = i===page ? 'block' : 'none');
            stage.dispatchEvent(new Event('photochange'));
        }
        stage.querySelectorAll('.photoArrow').forEach(button=>{
            button.onclick=()=>changePhoto(button.classList.contains('prev') ? -1 : 1);
        });
        letter.addEventListener('animationend',()=>stage.classList.add('settled'));
        window.addEventListener('scroll',()=>{if(turning) settle()},{passive:true});
        function clearBend(){
            card.querySelector('.bend')?.remove();
            card.querySelectorAll('.face').forEach(face=>face.style.visibility='');
        }
        function bend(image,sign,opening){
            clearBend();
            if(!image?.naturalWidth||!image.naturalHeight)return;
            const sheet=document.createElement('span');
            sheet.className='bend';sheet.setAttribute('aria-hidden','true');
            const width=image.naturalWidth,height=image.naturalHeight;
            const n=16;
            for(let i=0;i<n;i++){
                const slice=document.createElement('canvas'),x=Math.floor(i*width/n);
                slice.width=Math.floor((i+1)*width/n)-x;slice.height=height;
                slice.style.width=(100/n)+'%';
                slice.getContext('2d').drawImage(image,x,0,slice.width,height,0,0,slice.width,height);
                const phase=(i+.5)/n,curve=Math.sin(phase*Math.PI);
                const flat={transform:'scaleX(1.025)',filter:'brightness(1)'};
                const bent={transform:'translateY('+(-sign*curve*2.3)+'%) scale(1.04,'+(1+curve*.035)+')',filter:'brightness('+(1-.26*phase)+')'};
                slice.animate(opening?[bent,flat]:[flat,bent],{duration:opening?230:200,fill:'both'});
                sheet.append(slice);
            }
            image.parentElement.style.visibility='hidden';card.append(sheet);
        }
        function turn(direction) {
            cancelPhoto();
            stage.classList.add('settled');
            if(document.body.classList.contains('quiet') || turning || !card.animate || matchMedia('(prefers-reduced-motion: reduce)').matches){settle();return}
            card.classList.add('turning');
            const backImage=document.querySelector('#back img');
            bend(flip.checked?photos[page]:backImage,direction,false);
            const edge = sign=>'perspective(1100px) rotateY('+sign*89+'deg)';
            turning = card.animate([{transform:'none'},{transform:edge(direction)}],{duration:200,easing:'ease-in',fill:'forwards'});
            turning.onfinish=()=>{
                if(!turning)return;
                turning.cancel();
                updateFaces();
                bend(flip.checked?backImage:photos[page],direction,true);
                turning=card.animate([{transform:edge(-direction)},{transform:'none'}],{duration:230,easing:'ease-out'});
                turning.onfinish=()=>{turning=null;clearBend();card.classList.remove('turning')};
            };
        }
        flip.addEventListener('change', () => turn(flip.checked ? -1 : 1));
        updateFaces();
        letter.addEventListener('pointerdown', event => {
            if (!event.isPrimary || event.button !== 0) return;
            swiped = false;
            start = event;
            if(event.pointerType==="mouse" && event.isTrusted) letter.setPointerCapture(event.pointerId);
        });
        letter.addEventListener('pointermove', event => {
            if (!start || start.pointerId !== event.pointerId) return;
            const dy = Math.abs(event.clientY - start.clientY);
            if (dy > 10 && dy >= Math.abs(event.clientX - start.clientX)) {
                start = null;
                swiped = true;
            }
        });
        letter.addEventListener('pointercancel', () => { start = null; swiped = true; });
        letter.addEventListener('pointerup', event => {
            if (!start || start.pointerId !== event.pointerId) return;
            const dx = event.clientX - start.clientX, dy = event.clientY - start.clientY;
            start = null;
            if (Math.abs(dx) < 32 || Math.abs(dx) <= 1.3 * Math.abs(dy)) {
                swiped = Math.max(Math.abs(dx), Math.abs(dy)) > 10;
                return;
            }
            swiped = true;
            flip.checked = !flip.checked;
            turn(Math.sign(dx));
        });
        letter.addEventListener('click', event => {
            if (swiped && event.detail !== 0) event.preventDefault();
            swiped = false;
        });
        const audio = document.querySelector('audio');
        if (audio) {
            const play = document.getElementById('play'), seek = document.getElementById('seek');
            const bars = document.querySelector('.bars'), clock = document.getElementById('clock');
            const panel = document.querySelector('.player');
            const wave = new Image(), plot = document.createElement('canvas');
            const ctx = plot.getContext('2d');
            const source = bars.style.getPropertyValue('--wave').trim();
            function drawWave(progress) {
                if(!wave.naturalWidth || !ctx)return;
                const w=plot.width,h=plot.height,colors=getComputedStyle(plot);
                ctx.globalCompositeOperation='source-over';
                ctx.clearRect(0,0,w,h);
                ctx.drawImage(wave,0,0);
                ctx.globalCompositeOperation='source-in';
                const fill=ctx.createLinearGradient(0,0,w,0);
                fill.addColorStop(progress,colors.color);
                fill.addColorStop(progress,colors.borderTopColor);
                ctx.fillStyle=fill;
                ctx.fillRect(0,0,w,h);
            }
            bars.classList.add('empty');
            wave.onload=()=>{
                if(!ctx)return;
                plot.width=wave.naturalWidth;plot.height=wave.naturalHeight;
                bars.append(plot);bars.classList.remove('empty');sync();
            };
            if(source.startsWith('url('))wave.src=source.slice(4,-1).replaceAll('"','');
            matchMedia('(prefers-color-scheme: dark)').addEventListener('change',sync);
            function fallback(){panel.hidden=true;audio.hidden=false}
            let scrubbing=false;
            function sync(){
                const ready = Number.isFinite(audio.duration) && audio.duration > 0;
                const elapsed = ready && scrubbing ? audio.duration*seek.value/1000 : audio.currentTime;
                const progress = ready ? Math.min(1,Math.max(0,elapsed/audio.duration)) : 0;
                seek.disabled = !ready;
                if(!scrubbing)seek.value = Math.round(progress*1000);
                const seconds = Math.floor(elapsed || 0);
                clock.textContent = Math.floor(seconds/60)+':'+String(seconds%60).padStart(2,'0');
                seek.setAttribute('aria-valuetext',seconds+' / '+Math.floor(audio.duration||0)+' s');
                bars.style.setProperty('--pos',progress*100+'%');
                bars.parentElement.style.setProperty('--position',progress*100+'%');
                drawWave(progress);

                play.setAttribute('aria-label',audio.paused?'\(epText("播放", "Play"))':'\(epText("暫停", "Pause"))');
                if(audio.ended)play.setAttribute('aria-label',document.documentElement.lang==='en'?'Replay':'重新播放');
                play.querySelector('path').setAttribute('d',audio.ended?'M4 4V11H11L8.2 8.2A6 6 0 1 1 6 14H3A9 9 0 1 0 6.1 6.1Z':audio.paused?'M7 4L21 12L7 20Z':'M5 4H10V20H5ZM14 4H19V20H14Z');
            }
            play.onclick=()=>{
                if(!audio.paused){audio.pause();return}
                if(audio.ended)audio.currentTime=0;
                audio.play().catch(error=>{if(error.name!=='AbortError')fallback()});
            };
            function commitSeek(){
                if(!seek.disabled && Number.isFinite(audio.duration)){
                    audio.currentTime=audio.duration*Number(seek.value)/1000;
                }
                scrubbing=false;sync();
            }
            seek.addEventListener('pointerdown',event=>{
                if(!seek.disabled && event.isPrimary){
                    scrubbing=true;
                    if(event.isTrusted)seek.setPointerCapture?.(event.pointerId);
                }
            });
            seek.addEventListener('input',()=>scrubbing?sync():commitSeek());
            seek.addEventListener('change',()=>{if(scrubbing)commitSeek()});
            seek.addEventListener('pointerup',()=>{if(scrubbing)commitSeek()});
            function cancelSeek(){scrubbing=false;sync()}
            seek.addEventListener('pointercancel',cancelSeek);
            window.addEventListener('pagehide',cancelSeek);
            document.addEventListener('visibilitychange',()=>{if(document.hidden)cancelSeek()});
            seek.addEventListener('lostpointercapture',()=>{if(scrubbing)commitSeek()});
            ['loadedmetadata','durationchange','timeupdate','play','pause','ended'].forEach(event=>audio.addEventListener(event,sync));
            audio.addEventListener('error',fallback);
            sync();
            if(!audio.error){
                panel.hidden=false;
                audio.hidden=true;
                function startAudio(event) {
                    if(event && !stage.contains(event.target))return;
                    if(audio.paused) audio.play().catch(error=>{
                        if(error.name === 'NotAllowedError'){
                            document.addEventListener('click',startAudio,true);
                        } else if(error.name !== 'AbortError') fallback();
                    });
                }
                audio.addEventListener('play',()=>document.removeEventListener('click',startAudio,true));
                const sealControl=document.getElementById("unseal");
                if(sealControl.checked) startAudio();
                else sealControl.addEventListener('change',()=>startAudio(),{once:true});
            }
        }
        \(Self.experienceScript)
        const levels=[\(levels)],starSeed=\(Int(card.createdAt.timeIntervalSince1970 / 86400));
        setupExperience(\(card.template == .vinyl ? "true" : "false"), document.getElementById("inkSource").textContent);
        </script></body></html>
        """
        data = Data(html.utf8)
    }
}

struct EPHTMLExporter: ViewModifier {
    let card: EPCard
    let store: EPStore
    @Binding var preparing: Bool
    @State private var confirmed = false
    @State private var configuring = false
    @State private var exporting = false
    @State private var options = EPWebOptions()
    @State private var item: EPHTMLPostcard?
    @State private var showing = false
    @State private var errorMessage: String?

    func body(content: Content) -> some View {
        content
            .onChange(of: preparing) { _, active in
                if active && !exporting {
                    confirmed = false
                    options = EPWebOptions()
                    configuring = true
                }
            }
            .sheet(isPresented: $configuring, onDismiss: {
                if confirmed { exporting = true } else { preparing = false }
            }) {
                EPWebSettings(options: $options, audioURL:store.fileURL(card.audioFile)) {
                    confirmed = true
                    configuring = false
                }
            }
            .task(id: exporting) {
                guard exporting else { return }
                defer { preparing = false; exporting = false }
                do {
                    let document = try await EPHTMLPostcard(card: card, store: store, options: options)
                    try Task.checkCancellation()
                    item = document
                    showing = true
                } catch is CancellationError {
                } catch { errorMessage = error.localizedDescription }
            }
            .fileExporter(isPresented: $showing, item: item, contentTypes: [.html], defaultFilename: "EchoPost") { result in
                item = nil
                if case .failure(let error) = result { errorMessage = error.localizedDescription }
            } onCancellation: { item = nil }
            .alert(epText("無法匯出 HTML", "Could not export HTML"), isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
                Button(epText("好", "OK")) { errorMessage = nil }
            } message: { Text(errorMessage ?? "") }
    }
}

struct EPWebOptions {
    var stamp: Data?
    var captions=""
    var times=[Double]()
    var original=""
    var seal = false
}

private struct EPWebSettings: View {
    @State private var working=false
    @Binding var options: EPWebOptions
    let audioURL: URL?
    let export: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Toggle(epText("點封蠟拆信", "Tap seal to open"), isOn: $options.seal)
                EPWebMediaSettings(options:$options,audioURL:audioURL,working:$working)
            }
            .navigationTitle(epText("HTML 明信片", "HTML postcard"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(epText("取消", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(epText("匯出", "Export")) {
                        export()
                    }.disabled(working)
                }
            }
        }
    }
}

private extension EPHTMLPostcard {
    static var experienceStyle: String {
        """
        [hidden]{display:none!important}
        main{position:relative}
        #tools,#closeMenu,#closeReading{background:var(--sheet);border:1px solid var(--line);border-radius:50%;width:44px;height:44px;position:absolute;right:0;top:10px;z-index:3}
        #closeMenu,#closeReading{right:12px}
        #reading{width:min(94vw,640px);padding:20px 0 0;overflow:hidden;max-height:92svh}
        #reading[open]{display:flex;flex-direction:column}
        #reading article{min-height:0;flex:1 1 auto;scrollbar-gutter:stable}
        #reading #typeSize{position:absolute;left:10px;top:10px;width:44px;height:44px;min-height:44px;border:1px solid var(--line);border-radius:50%;background:var(--sheet);font:600 17px Georgia,serif}
        #reading #typeSize[data-level="1"]{font-size:20px}
        #reading #typeSize[data-level="2"]{font-size:23px}
        #readProgress{height:3px;flex:none;background:var(--line)}
        #readProgress:before{content:"";display:block;height:100%;background:var(--ink);transform:scaleX(var(--fraction,0));transform-origin:left}
        #reading #readTitle{font-size:1.25rem;line-height:1.3}
        #reading #closeReading{min-height:44px;font-size:22px}
        @media(max-height:420px){#reading #typeSize{top:2px}}
        #reading .player:not([hidden]){flex:none;width:calc(100% - 24px);max-width:450px;margin:8px auto 12px;gap:9px;padding:6px 10px 6px 6px}
        #reading #play{padding:0}
        #reading #clock{padding:0;border:0}
        #reading #readTitle{max-height:16svh;overflow:auto;flex:none}
        @media(max-height:420px){#reading{padding-top:12px}#reading #readTitle{margin-bottom:12px;font-size:18px}#reading #closeReading{top:2px}#reading article{padding-block:10px}}
        html:has(dialog[open]){overflow:hidden}
        #readTitle{overflow-wrap:anywhere;margin:0 60px 16px;font-weight:600}
        #reading article{white-space:pre-wrap;overflow-wrap:anywhere;max-height:60svh;overflow:auto;overscroll-behavior:contain;
            font:var(--letter-size,1.2rem)/1.85 Georgia,"Songti TC",serif;text-align:start;padding:18px clamp(20px,6vw,52px) 34px;border-top:1px solid var(--line)}
        dialog button:disabled,dialog select:disabled{opacity:.5}
        dialog button:focus-visible{outline-offset:-3px}
        @media(max-width:360px){
            header{letter-spacing:.11em;font-size:11px}
            .player:not([hidden]){gap:8px;padding:7px 10px 7px 7px}
            #clock{font-size:12px}
        }
        header{margin:0 48px}
        dialog{width:min(92vw,385px);max-height:85svh;overflow:auto;border:1px solid var(--line);border-radius:22px;background:var(--sheet);color:var(--ink);padding:20px}
        dialog::backdrop{background:#09161488}
        dialog h2{font:22px Georgia,serif;margin:0 40px 18px}
        dialog button,dialog select{color:inherit;background:transparent;border:0;border-bottom:1px solid var(--line);font:inherit;width:100%;min-height:46px}
        dialog button[aria-pressed=true]::after{content:' ✓';color:var(--gold)}
        html,body{background-color:var(--paper,var(--ground))}
        #wax,#unseal:checked{display:none}
        #unseal:not(:checked)+.stage :is(.envelope,.flap,.pocket){animation:none;opacity:1}
        #unseal:not(:checked)+.stage :is(.photoArrow,.letter,#flip),#unseal:not(:checked)~.player,#unseal:not(:checked)~audio{visibility:hidden;animation:none}
        #unseal:not(:checked)+.stage #wax{display:block;position:absolute;inset:0;z-index:5;touch-action:manipulation}
        #unseal:focus-visible+.stage #wax span{outline:3px solid var(--ink)}
        #wax span{position:absolute;top:46%;left:50%;transform:translate(-50%,-50%);pointer-events:none;border-radius:50%;border:4px double #d79778;background:radial-gradient(circle at 35% 20%,#cd6751,#741e1c);color:#ffe4ac;width:62px;height:62px;font:italic 32px Georgia;box-shadow:0 4px 9px #57280955}
        .pan,.disc,#weather{position:absolute;pointer-events:none}
        #front{position:relative}
        .vinyl #stamp{width:14%;right:7%;top:3%}
        #stamp{position:absolute;width:19%;aspect-ratio:4/5;object-fit:cover;right:4%;top:4%;pointer-events:none;border:4px dashed #fffaf0;outline:2px solid #fffaf0;box-shadow:0 3px 7px #0004;transform:rotate(4deg)}
        #subtitles{font:500 1.05rem/1.55 system-ui;max-height:25svh;overflow:auto;overflow-wrap:anywhere;padding:8px 14px;margin:0 auto 12px;border-radius:10px;color:white;background:#151918ee}
        #zoomView{padding:0;width:min(96vw,1024px);height:88svh;max-width:96vw;overflow:hidden;background:#111}
        #zoomView[open]{display:flex;flex-direction:column}
        #zoomView nav{display:flex;justify-content:space-around;background:#181818;color:white}
        #zoomView nav button{width:30%;font-size:24px}
        #zoomArea{flex:1;overflow:auto;overscroll-behavior:contain;touch-action:none;display:grid;place-items:center}
        #zoomArea canvas{max-width:none;display:block;touch-action:none}
        .card{position:relative}
        .bend{position:absolute;inset:0;display:flex;pointer-events:none;overflow:visible}
        .bend canvas{height:100%;min-width:0;transform-origin:center}
        .card.turning:after{content:"";position:absolute;inset:0;pointer-events:none;border-radius:inherit;background:linear-gradient(90deg,#15090244,transparent 38%,#fffae82a 65%,#2a11074d)}
        #front.develop .pan canvas{animation:develop 1.8s ease-out both,drift 14s ease-in-out infinite alternate}
        @keyframes develop{0%{filter:blur(6px) grayscale(1) brightness(1.7)}55%{filter:blur(1px) grayscale(.85)}100%{filter:none}}
        .pan{overflow:hidden;contain:strict}
        .pan canvas{width:100%;height:100%;display:block;animation:drift 14s ease-in-out infinite alternate}
        .disc{border-radius:50%;aspect-ratio:1}
        #weather{inset:0;width:100%;height:100%;border-radius:9px}
        @keyframes drift{to{transform:scale(1.085) translateX(-1%)}}
        .quiet *{animation:none!important;transition:none!important}
        .quiet .pan,.quiet #weather{display:none}
        .focus main{width:min(95vw,660px);padding:0;min-height:100svh;display:grid;align-content:center}
        .focus main{grid-template-columns:minmax(0,1fr)}
        .focus .stage{container-type:inline-size}
        @container (max-width:240px){.photoArrow svg{width:22px;height:22px;padding:4px}}
        .focus :is(header,h1,.date){display:none!important}
        .focus .stage{width:min(100%,var(--fit,100%));margin:12px auto}
        .focus .player:not([hidden]){width:min(100%,430px);margin:0 auto 12px}
        .focus #tools{top:max(8px,env(safe-area-inset-top))}
        .suspended .pan canvas{animation-play-state:paused}
        @media(max-height:420px){.focus main{display:flex;align-items:center;justify-content:center;gap:14px}.focus .player:not([hidden]){width:45%;margin:0}}
        .focus #tools{opacity:.65;position:fixed;right:10px}
        #ink{white-space:pre-wrap;overflow-wrap:anywhere;font:italic 21px/1.8 "Kaiti TC","Bradley Hand",serif}
        #ink{position:absolute;inset:0;overflow:auto;padding:9%;background:var(--sheet);border-radius:9px;text-align:left}
        #back{position:relative}
        @media(prefers-reduced-motion:reduce){.pan,#weather{display:none}}
        """
    }

    static var experienceMenu: String {
        """
        <dialog id="menu" aria-labelledby="menuTitle">
        <button id="closeMenu" aria-label="\(epText("關閉","Close"))">×</button>
        <h2 id="menuTitle">EchoPost</h2>
        <button id="zoomPhoto">\(epText("放大照片","Enlarge photo"))</button>
        <button id="subtitleToggle">\(epText("電影字幕","Captions"))</button>
        <button id="developFilm">\(epText("底片顯影","Film development"))</button>
        <button id="reader">\(epText("閱讀全文", "Read letter"))</button>
        <button id="focusMode">\(epText("沉浸模式","Immersive mode"))</button>
        <button id="motion">\(epText("動態效果","Motion"))</button>
        <button id="cinema">\(epText("電影運鏡","Cinematic photo"))</button>
        <button id="carousel">\(epText("自動輪播","Slideshow"))</button>
        <button id="tilt">\(epText("立體視差","Parallax"))</button>
        <select id="interval" aria-label="\(epText("照片輪播間隔", "Slideshow interval"))">
        <option value="4">\(epText("每 4 秒換照片", "Every 4 seconds"))</option>
        <option value="7" selected>\(epText("每 7 秒換照片", "Every 7 seconds"))</option>
        <option value="12">\(epText("每 12 秒換照片", "Every 12 seconds"))</option></select>
        <select id="effect" aria-label="\(epText("環境特效","Atmosphere"))">
        <option>\(epText("無環境特效","No effects"))</option><option>\(epText("雨滴","Rain"))</option>
        <option>\(epText("飄雪","Snow"))</option><option>\(epText("落櫻","Petals"))</option><option>\(epText("螢火蟲","Fireflies"))</option>
        <option>\(epText("聲音粒子","Sound particles"))</option><option>\(epText("聲音漣漪","Sound ripples"))</option>
        <option>\(epText("窗邊光影","Window light"))</option><option>\(epText("日期星空","Date sky"))</option></select>
        </dialog>
        <dialog id="zoomView" aria-label="\(epText("放大照片","Enlarge photo"))">
            <nav><button id="zoomOut" aria-label="\(epText("縮小","Zoom out"))">−</button><button id="zoomIn" aria-label="\(epText("放大","Zoom in"))">+</button><button id="closeZoom" aria-label="\(epText("關閉","Close"))">×</button></nav>
            <div id="zoomArea"><canvas></canvas></div>
        </dialog>
        <dialog id="reading" aria-labelledby="readTitle">
            <button id="closeReading" aria-label="\(epText("關閉", "Close"))">×</button>
            <button id="typeSize" aria-label="\(epText("切換閱讀字級", "Change reading size"))">Aa</button>
            <h2 id="readTitle"></h2>
            <div id="readProgress" aria-hidden="true"></div>
            <article tabindex="0" dir="auto"></article>
        </dialog>
        """
    }

    static var experienceScript: String {
        """
        function setupExperience(vinyl, message) {
            const get=id=>document.getElementById(id), front=get('front'), menu=get('menu');
            const unseal=get('unseal'), reduced=matchMedia('(prefers-reduced-motion: reduce)');
            const active=()=>unseal.checked;
            const enabled=id=>get(id).getAttribute('aria-pressed')==='true';
            const mark=(id,value)=>get(id).setAttribute('aria-pressed',String(value));
            const moving=()=>!reduced.matches && enabled('motion');
            const pan=document.createElement('div'), crop=document.createElement('canvas');
            pan.className='pan';pan.append(crop);
            const disc=document.createElement('canvas'), weather=document.createElement('canvas');
            disc.className='disc';weather.id='weather';
            pan.hidden=disc.hidden=weather.hidden=true;
            front.append(pan,disc,weather);
            for(const node of [pan,disc,weather]) node.setAttribute('aria-hidden','true');
            let timer,angle=0,speed=0,raf,last=0,writing;
            const reading=get('reading'), article=reading.querySelector('article');
            const controls=document.querySelector('.player');
            const typeSize=get('typeSize'), progress=get('readProgress');
            let fraction=0,level=0,layoutWidth=0,layoutHeight=0;
            const sizes=[1.2,1.45,1.75];
            function rememberReading(){
                if(!reading.open||article.clientWidth!==layoutWidth||article.clientHeight!==layoutHeight)return;
                const limit=article.scrollHeight-article.clientHeight;
                if(limit>0)fraction=Math.min(1,Math.max(0,article.scrollTop/limit));
                progress.style.setProperty('--fraction',fraction);
            }
            function restoreReading(){
                if(!reading.open)return;
                const limit=article.scrollHeight-article.clientHeight;
                layoutWidth=article.clientWidth;layoutHeight=article.clientHeight;
                progress.style.visibility=limit>0?'visible':'hidden';
                article.scrollTop=Math.round(fraction*Math.max(0,limit));
                rememberReading();
            }
            article.addEventListener('scroll',rememberReading,{passive:true});
            if(window.ResizeObserver)new ResizeObserver(restoreReading).observe(article);
            else window.addEventListener('resize',restoreReading);
            typeSize.onclick=()=>{
                rememberReading();
                level=(level+1)%sizes.length;
                typeSize.dataset.level=String(level);
                const labels=document.documentElement.lang==='en'?['Standard','Large','Extra large']:['標準','大字','特大字'];
                typeSize.setAttribute('aria-label',labels[level]+(document.documentElement.lang==='en'?'. Change reading size':'，切換閱讀字級'));
                article.style.setProperty('--letter-size',sizes[level]+'rem');
                restoreReading();
            };
            const home=document.createComment('player');
            if(controls)controls.before(home);
            function restorePlayer(){
                if(controls && reading.contains(controls)){
                    home.after(controls);
                    fit();
                }
            }
            reading.addEventListener('close',()=>{
                if(reading.open)return;
                restorePlayer();
                get('tools').focus({preventScroll:true});
            });
            get('reader').hidden=!message.trim();
            get('reader').onclick=()=>{
                menu.close();
                get('readTitle').textContent=document.querySelector('h1').textContent;
                if(!article.hasChildNodes())article.textContent=message;
                if(controls && !controls.hidden)reading.append(controls);
                reading.showModal();restoreReading();article.focus({preventScroll:true});
            };
            get('closeReading').onclick=()=>{rememberReading();reading.close()};
            function fit(){
                if(!document.body.classList.contains('focus'))return;
                const img=flip.checked?get('back').querySelector('img'):photos[page];
                if(!img.naturalHeight)return;
                const available=innerHeight-(audio&&innerHeight>420?112:32)-(get('subtitles').hidden?0:Math.ceil(innerHeight*.25)+12);
                stage.style.setProperty('--fit',Math.max(160,Math.floor(available*img.naturalWidth/img.naturalHeight))+'px');
            }
            window.addEventListener('resize',fit);
            stage.addEventListener('facechange',()=>{fit();cycle()});
            document.addEventListener('keydown',event=>{
                if(!active()||menu.open||viewer.open||event.altKey||event.ctrlKey||event.metaKey||event.isComposing)return;
                if(reading.open){
                    if(event.code==='Space' && audio && !event.repeat && event.target===article){
                        event.preventDefault();get('play').click();
                    }
                    return;
                }
                if(event.target.matches?.('select,textarea'))return;
                if(event.key==='Escape'&&document.body.classList.contains('focus')){
                    get('focusMode').click();return;
                }
                if(event.repeat||event.target.matches?.('input[type=range]'))return;
                if(event.key==='ArrowLeft'||event.key==='ArrowRight'){
                    event.preventDefault();
                    const direction=event.key==='ArrowRight'?1:-1;
                    if(photos.length>1&&!flip.checked)changePhoto(direction);
                    else{flip.checked=!flip.checked;turn(direction)}
                }else if(event.key.toLowerCase()==='f'){
                    event.preventDefault();flip.click();
                }else if(event.code==='Space'&&audio&&!event.target.matches?.('button,input')){
                    event.preventDefault();get('play').click();
                }
            });
            const viewer=get('zoomView'), area=get('zoomArea'), detail=area.querySelector('canvas');
            const pointers=new Map();
            let scale=1;
            function zoom(value,x=area.clientWidth/2,y=area.clientHeight/2){
                const oldW=detail.clientWidth,oldH=detail.clientHeight;
                const u=(area.scrollLeft+x-Math.max(0,(area.clientWidth-oldW)/2))/Math.max(1,oldW);
                const v=(area.scrollTop+y-Math.max(0,(area.clientHeight-oldH)/2))/Math.max(1,oldH);
                scale=Math.min(5,Math.max(1,value));
                const ratio=Math.min(area.clientWidth/detail.width,area.clientHeight/detail.height)*scale;
                detail.style.width=ratio*detail.width+'px';detail.style.height=ratio*detail.height+'px';
                area.scrollLeft=u*detail.clientWidth-x;area.scrollTop=v*detail.clientHeight-y;
                get('zoomOut').disabled=scale<=1;get('zoomIn').disabled=scale>=5;
            }
            get('zoomPhoto').onclick=()=>{
                menu.close();viewer.showModal();
                detail.width=crop.width;detail.height=crop.height;
                detail.getContext('2d').drawImage(crop,0,0);zoom(1);resumeScene();
            };
            get('zoomOut').onclick=()=>zoom(scale/1.6);
            get('zoomIn').onclick=()=>zoom(scale*1.6);
            get('closeZoom').onclick=()=>viewer.close();
            viewer.addEventListener('close',()=>{pointers.clear();detail.width=detail.height=1;resumeScene()});
            window.addEventListener('resize',()=>{if(viewer.open)zoom(scale)});
            area.onpointerdown=e=>{area.setPointerCapture(e.pointerId);pointers.set(e.pointerId,e)};
            area.onpointerup=area.onpointercancel=area.onlostpointercapture=e=>pointers.delete(e.pointerId);
            area.onpointermove=e=>{
                const prior=pointers.get(e.pointerId);if(!prior)return;
                const other=Array.from(pointers.values()).find(p=>p.pointerId!==e.pointerId);
                if(other){
                    const distance=p=>Math.hypot(other.clientX-p.clientX,other.clientY-p.clientY);
                    const rect=area.getBoundingClientRect();
                    zoom(scale*distance(e)/Math.max(1,distance(prior)),(other.clientX+e.clientX)/2-rect.left,(other.clientY+e.clientY)/2-rect.top);
                }else{area.scrollLeft+=prior.clientX-e.clientX;area.scrollTop+=prior.clientY-e.clientY}
                pointers.set(e.pointerId,e);
            };
            const cues=Array.from(get('lines').children),subtitle=get('subtitles');
            get('subtitleToggle').hidden=!audio||!cues.length;
            mark('subtitleToggle',true);
            function caption(){
                let cue;
                if(audio&&enabled('subtitleToggle')&&active()&&!audio.ended&&audio.duration>0){
                    cues.forEach((item,i)=>{
                        const t=Number(item.dataset.start);
                        if(audio.currentTime>=(t<0?audio.duration*i/cues.length:t))cue=item;
                    });
                }
                const visibilityChanged=subtitle.hidden===Boolean(cue);
                subtitle.hidden=!cue;
                if(visibilityChanged)fit();
                if(cue&&subtitle.textContent!==cue.textContent)subtitle.textContent=cue.textContent;
            }
            get('subtitleToggle').onclick=()=>{mark('subtitleToggle',!enabled('subtitleToggle'));caption()};
            if(audio)for(const event of ['timeupdate','play','ended','seeked'])audio.addEventListener(event,caption);
            function develop(){
                front.classList.remove('develop');
                if(moving()&&enabled('developFilm')){
                    void front.offsetWidth;front.classList.add('develop');
                }
            }
            mark('developFilm',false);
            get('developFilm').onclick=()=>{
                mark('developFilm',!enabled('developFilm'));mark('cinema',true);menu.close();refresh();develop();
            };
            const stamp=get('stamp');
            function syncStamp(){
                if(!stamp)return;
                if(active()&&moving()&&!paused()&&!flip.checked){stamp.muted=true;stamp.play().catch(()=>{})}
                else stamp.pause();
            }
            stage.addEventListener('facechange',syncStamp);
            let painted;
            function paint(){
                const img=photos[page], w=img.naturalWidth,h=img.naturalHeight;
                if(!w || !h)return;
                fit();
                if(painted===img)return;
                painted=img;
                const hasPhoto=img.dataset.crop==='yes';
                get('cinema').hidden=get('zoomPhoto').hidden=get('developFilm').hidden=!hasPhoto;
                pan.hidden=!hasPhoto||!enabled('cinema');
                const val=k=>parseFloat(img.dataset[k])/100;
                const x=val('left')*w, y=(val('y')-val('height')/2)*h;
                const width=w-x-val('right')*w,height=val('height')*h;
                if(width<2||height<2)return;
                Object.assign(pan.style,{left:x/w*100+'%',top:y/h*100+'%',width:width/w*100+'%',height:height/h*100+'%'});
                crop.width=width;crop.height=height;
                crop.getContext('2d').drawImage(img,x,y,width,height,0,0,crop.width,crop.height);
                const swatch=document.createElement('canvas');swatch.width=swatch.height=1;
                const ctx=swatch.getContext('2d');ctx.drawImage(crop,0,0,1,1);
                const rgb=ctx.getImageData(0,0,1,1).data;
                document.documentElement.style.setProperty('--paper','color-mix(in srgb, var(--ground) 86%, rgb('+Array.from(rgb.slice(0,3)).join(',')+') 14%)');
                disc.hidden=!vinyl||!audio;
                if(!disc.hidden){
                    const size=w*88/380,left=w*280/380,top=y+height/2-size/2-w*10/380;
                    disc.width=disc.height=size;
                    Object.assign(disc.style,{width:size/w*100+'%',left:left/w*100+'%',top:top/h*100+'%'});
                    const c=disc.getContext('2d');c.drawImage(img,left,top,size,size,0,0,size,size);
                    c.fillStyle='#ffedc1';c.fillRect(size*.48,size*.21,size*.04,size*.07);
                }
                if(weather.width!==w)weather.width=w;
                if(weather.height!==h)weather.height=h;
            }
            photos.forEach(img=>img.addEventListener('load',()=>{if(img===photos[page])paint()}));
            function cycle(){
                clearInterval(timer);
                if(active() && !flip.checked && moving() && enabled('carousel') && photos.length>1 && !paused())
                    timer=setInterval(()=>{if(active()&&!flip.checked&&!turning&&!paused()&&!start&&!get('seek')?.matches(':active')&&!stage.hasAttribute('aria-busy'))changePhoto(1)},Number(get('interval').value)*1000);
            }
            stage.addEventListener('photochange',()=>{pan.hidden=true;disc.hidden=true;painted=null;paint();develop();cycle();
                if(moving()&&front.animate)front.animate([{opacity:.68},{opacity:1}],{duration:450})});
            function frame(now){
                raf=0;
                if(!moving()||!active()||flip.checked||paused())return;
                if(now-last<30){wake();return}
                const dt=Math.min(65,now-last);last=now;
                const playing=audio&&!audio.paused&&!disc.hidden;
                speed+=((playing?1:0)-speed)*Math.min(1,dt/260);
                if(speed>.005){angle=(angle+dt*.105*speed)%360;disc.style.transform='rotate('+angle+'deg)'}
                const mode=get('effect').selectedIndex;
                if(mode){
                    const c=weather.getContext('2d'),w=weather.width,h=weather.height,t=now/1000;
                    c.globalAlpha=1;
                    c.clearRect(0,0,w,h);
                    const level=audio&&audio.duration>0&&levels.length?levels[Math.min(levels.length-1,Math.floor(audio.currentTime/audio.duration*levels.length))]:0;
                    if(mode===5||mode===6){
                        c.save();c.translate(w/2,h/2);c.strokeStyle='#ffe3af';c.fillStyle='#fff1d6';
                        const phase=audio?.currentTime||0;
                        for(let i=0;i<(mode===5?72:5);i++){
                            c.beginPath();
                            if(mode===5){
                                const a=i*2.39996+phase*.15,r=w*(.13+(i%17)*.017+level*.11);
                                c.globalAlpha=.3+level*.65;c.arc(Math.cos(a)*r,Math.sin(a)*r,1+level*4,0,Math.PI*2);c.fill();
                            }else{
                                const p=(phase*.38+i/5)%1;c.globalAlpha=(1-p)*.8;c.lineWidth=1+level*4;
                                c.arc(0,0,w*(.04+p*.58+level*.045),0,Math.PI*2);c.stroke();
                            }
                        }
                        c.restore();
                    }else if(mode===7){
                        c.save();c.translate(Math.sin(t*.35)*w*.1,0);c.rotate(.32);
                        for(let i=-2;i<8;i++){
                            const x=i*w/5,light=c.createLinearGradient(x,0,x+w/6,0);
                            light.addColorStop(0,'#ffe3ad00');light.addColorStop(.3,'#fff8c93d');light.addColorStop(1,'#ffe3ad00');
                            c.fillStyle=light;c.fillRect(x,-h,w/6,h*3);
                        }
                        c.restore();
                    }else if(mode===8){
                        c.save();c.fillStyle='#09183855';c.fillRect(0,0,w,h);c.fillStyle='#fff6dc';
                        let seed=starSeed>>>0;
                        const random=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296};
                        for(let i=0;i<95;i++){
                            c.globalAlpha=.6+.35*Math.sin(i+t);c.beginPath();c.arc(random()*w,random()*h,random()*2.8+.5,0,Math.PI*2);c.fill();
                        }
                        c.restore();
                    }else for(let i=0;i<44;i++){
                        const x=(i*137%w)+Math.sin(t+i)*24,y=(i*293+t*[0,570,52,82,18][mode])%h;
                        c.fillStyle=['','#e5f4ff99','#fff','#ffc3cd','#faff84'][mode];
                        c.globalAlpha=mode===4?.5+.45*Math.sin(i+t*2):.73;
                        c.beginPath();c.ellipse(x,y,mode===1?1:3+i%4,[0,19,4,9,4][mode],mode===1?.15:t+i,0,Math.PI*2);c.fill();
                    }
                }
                if((mode&&((mode!==5&&mode!==6)||!audio?.paused))||speed>.005||playing)wake();
            }
            function wake(){if(!raf)raf=requestAnimationFrame(frame)}
            function refresh(){
                document.body.classList.toggle('quiet',!moving());
                pan.hidden=get('cinema').hidden||!enabled('cinema');
                get('interval').hidden=photos.length<2||!moving()||!enabled('carousel');
                weather.hidden=!get('effect').selectedIndex;
                if(!moving()){settleIfOpen();letter.style.transform='';stopWriting()}
                if(!moving()||!enabled('tilt'))window.removeEventListener('deviceorientation',orient);
                else window.addEventListener('deviceorientation',orient);
                for(const id of ['tilt','effect','cinema','carousel','developFilm'])get(id).disabled=!moving();
                cycle();wake();syncStamp();
            }
            function settleIfOpen(){if(active())settle()}
            get('tools').hidden=!active();
            mark('tilt',false);mark('focusMode',false);
            get('tools').onclick=()=>{menu.showModal();resumeScene()};
            get('closeMenu').onclick=()=>menu.close();
            for(const id of ['motion','cinema','carousel']){
                mark(id,true);
                get(id).onclick=()=>{mark(id,!enabled(id));refresh()};
            }
            get('motion').setAttribute('aria-pressed',String(!reduced.matches));
            get('carousel').hidden=photos.length<2;
            get('interval').onchange=cycle;
            stage.addEventListener('photofailure',()=>{
                mark('carousel',false);refresh();
                const notice=document.createElement('div');
                notice.setAttribute('role','status');
                notice.textContent='\(epText("照片無法載入，已保留目前照片", "Photo unavailable. Keeping the current photo."))';
                stage.after(notice);setTimeout(()=>notice.remove(),3500);
            });
            get('motion').disabled=reduced.matches;
            reduced.addEventListener('change',()=>{get('motion').disabled=get('effect').disabled=reduced.matches;mark('motion',!reduced.matches);refresh()});
            if(!audio||!levels.length){
                for(const i of [5,6])get('effect').options[i].disabled=true;
            }
            get('effect').onchange=refresh;
            get('effect').disabled=reduced.matches;
            function paused(){return document.hidden||menu.open||reading.open||viewer.open}
            function resumeScene(){
                syncStamp();
                document.body.classList.toggle('suspended',paused());
                cycle();wake();
            }
            function suspendScene(){
                start=null;swiped=false;cancelPhoto();
                clearInterval(timer);stopWriting();
                if(turning)settle();
                cancelAnimationFrame(raf);raf=0;last=0;
                letter.style.transform='';
                document.body.classList.add('suspended');
            }
            document.addEventListener('visibilitychange',()=>document.hidden?suspendScene():resumeScene());
            window.addEventListener('pagehide',suspendScene);
            window.addEventListener('pageshow',resumeScene);
            for(const dialog of [menu,reading]){
                dialog.addEventListener('close',resumeScene);
                dialog.addEventListener('click',event=>{
                    if(event.target!==dialog)return;
                    const r=dialog.getBoundingClientRect();
                    if(event.clientX<r.left||event.clientX>r.right||event.clientY<r.top||event.clientY>r.bottom)dialog.close();
                });
            }
            get('focusMode').onclick=()=>{
                menu.close();
                const on=document.body.classList.toggle('focus');mark('focusMode',on);fit();
                if(on)document.documentElement.requestFullscreen?.().catch(()=>{});
                else if(document.fullscreenElement)document.exitFullscreen();
            };
            document.addEventListener('fullscreenchange',()=>{if(!document.fullscreenElement){
                document.body.classList.remove('focus');mark('focusMode',false)}});
            function lean(x,y){
                if(!moving()||!enabled('tilt')||!active()||paused()||turning)return;
                letter.style.transform='perspective(1100px) rotateY('+x+'deg) rotateX('+y+'deg)';
            }
            stage.addEventListener('pointermove',e=>{
                if(e.pointerType==='mouse')lean((e.clientX/innerWidth-.5)*8,(.5-e.clientY/innerHeight)*8)
            });
            stage.onpointerleave=()=>letter.style.transform='';
            function orient(e){lean(Math.max(-5,Math.min(5,e.gamma/5)),Math.max(-5,Math.min(5,(45-e.beta)/6)))}
            get('tilt').onclick=async()=>{
                const on=!enabled('tilt');
                if(on && window.DeviceOrientationEvent?.requestPermission){
                    try{if(await DeviceOrientationEvent.requestPermission()!=='granted')return}catch{return}
                }
                mark('tilt',on);letter.style.transform='';
                if(on)window.addEventListener('deviceorientation',orient);
                else window.removeEventListener('deviceorientation',orient);
            };

            function stopWriting(){clearInterval(writing);get('ink')?.remove()}
            stage.addEventListener('facechange',()=>{
                stopWriting();wake();
                if(!flip.checked||!moving()||!message||message.length>80||message.split(String.fromCharCode(10)).length>5)return;
                const ink=document.createElement('span');ink.id='ink';ink.setAttribute('aria-hidden','true');
                get('back').append(ink);
                const chars=typeof Intl.Segmenter==='function'?Array.from(new Intl.Segmenter().segment(message),part=>part.segment):Array.from(message);let i=0;
                writing=setInterval(()=>{
                    i+=Math.max(1,Math.ceil(chars.length/65));ink.textContent=chars.slice(0,i).join('');
                    if(ink.scrollHeight>ink.clientHeight){stopWriting();return}
                    if(i>=chars.length){clearInterval(writing);setTimeout(()=>ink.remove(),900)}
                },35);
            });
            unseal.addEventListener('change',()=>{
                get('tools').hidden=false;
                paint();refresh();
            });
            if(audio){
                audio.addEventListener('play',wake);
                audio.addEventListener('pause',wake);
                audio.addEventListener('seeked',wake);
            }
            paint();refresh();
        }
        """
    }
}

// Keep this switch exhaustive so a new template requires a web presentation.
private struct EPWebTheme {
    let layout: String
    let accent: String

    init(_ template: EPTemplate) {
        switch template {
        case .voyage: (layout, accent) = ("post", "#984232")
        case .film: (layout, accent) = ("film", "#e8ac63")
        case .everyday: (layout, accent) = ("journal", "#805941")
        case .nature: (layout, accent) = ("garden", "#335b37")
        case .polaroid: (layout, accent) = ("journal", "#794a23")
        case .journal: (layout, accent) = ("journal", "#72503b")
        case .midnight: (layout, accent) = ("night", "#c5b3ff")
        case .botanical: (layout, accent) = ("garden", "#276044")
        case .ticket: (layout, accent) = ("ticket", "#914334")
        case .airmail: (layout, accent) = ("post", "#234c83")
        case .gallery: (layout, accent) = ("gallery", "#343434")
        case .cassette: (layout, accent) = ("sound", "#5f443e")
        case .ukiyo: (layout, accent) = ("sea", "#164a78")
        case .wabi: (layout, accent) = ("gallery", "#534e42")
        case .kissaten: (layout, accent) = ("journal", "#6b3f2a")
        case .seasons: (layout, accent) = ("bloom", "#975441")
        case .paris: (layout, accent) = ("salon", "#87494b")
        case .nouveau: (layout, accent) = ("bloom", "#855137")
        case .deco: (layout, accent) = ("salon", "#80541c")
        case .secret: (layout, accent) = ("salon", "#6d3540")
        case .swiss: (layout, accent) = ("print", "#c02e20")
        case .bauhaus: (layout, accent) = ("print", "#194fa0")
        case .editorial: (layout, accent) = ("press", "#292c2a")
        case .brutalist: (layout, accent) = ("print", "#20242b")
        case .scrapbook: (layout, accent) = ("journal", "#944331")
        case .pressed: (layout, accent) = ("garden", "#655633")
        case .riso: (layout, accent) = ("print", "#b72656")
        case .papercut: (layout, accent) = ("print", "#a74428")
        case .vinyl: (layout, accent) = ("vinyl", "#173c32")
        case .soundprint: (layout, accent) = ("sound", "#22586b")
        case .score: (layout, accent) = ("sound", "#353033")
        case .frequency: (layout, accent) = ("sound", "#284a8d")
        case .cinema: (layout, accent) = ("film", "#ef9961")
        case .contact: (layout, accent) = ("film", "#b7ced4")
        case .explorer: (layout, accent) = ("post", "#45603c")
        case .dream: (layout, accent) = ("night", "#f1c1df")
        case .met45434: (layout, accent) = ("sea", "#224d75")
        case .met918311: (layout, accent) = ("gallery", "#795432")
        case .met375808: (layout, accent) = ("bloom", "#9b5446")
        case .met339760: (layout, accent) = ("film", "#d5d9eb")
        case .met655951: (layout, accent) = ("journal", "#794761")
        case .met333990: (layout, accent) = ("print", "#9c2e38")
        case .met55285: (layout, accent) = ("gallery", "#265261")
        case .met918306: (layout, accent) = ("garden", "#235536")
        case .met436535: (layout, accent) = ("salon", "#305957")
        case .met11145: (layout, accent) = ("press", "#755337")
        case .met53192: (layout, accent) = ("sea", "#205967")
        case .met459241: (layout, accent) = ("post", "#835131")
        case .met384022: (layout, accent) = ("garden", "#486526")
        case .met437654: (layout, accent) = ("film", "#ef9abb")
        case .met334125: (layout, accent) = ("bloom", "#974872")
        case .met336327: (layout, accent) = ("print", "#6640a0")
        case .met37053: (layout, accent) = ("night", "#c1d9fa")
        case .met918293: (layout, accent) = ("garden", "#7c3939")
        case .met436528: (layout, accent) = ("bloom", "#5c458b")
        case .met459193: (layout, accent) = ("night", "#c9d6d8")
        case .met55609: (layout, accent) = ("night", "#fce1ae")
        case .met36722: (layout, accent) = ("bloom", "#9f3941")
        case .met383485: (layout, accent) = ("garden", "#304c54")
        case .met11122: (layout, accent) = ("sea", "#174b63")
        case .met715672: (layout, accent) = ("night", "#d1ef91")
        case .met459123: (layout, accent) = ("print", "#815508")
        case .met45283: (layout, accent) = ("journal", "#974a36")
        case .met918304: (layout, accent) = ("garden", "#854727")
        case .met437998: (layout, accent) = ("garden", "#47622d")
        case .met438015: (layout, accent) = ("journal", "#285662")
        case .met37196: (layout, accent) = ("sea", "#355372")
        case .met918307: (layout, accent) = ("gallery", "#475251")
        case .met365338: (layout, accent) = ("bloom", "#654479")
        case .met11125: (layout, accent) = ("film", "#eec59a")
        case .met715686: (layout, accent) = ("bloom", "#844669")
        case .met436532: (layout, accent) = ("print", "#824c19")
        case .met49931: (layout, accent) = ("sea", "#904521")
        case .met461548: (layout, accent) = ("press", "#272b40")
        case .met436819: (layout, accent) = ("night", "#c9b4ec")
        case .met437657: (layout, accent) = ("night", "#b1caed")
        case .met55281: (layout, accent) = ("bloom", "#9b4361")
        case .met55587: (layout, accent) = ("sea", "#205575")
        case .met337071: (layout, accent) = ("garden", "#8a3735")
        case .met333817: (layout, accent) = ("film", "#a7c6ee")
        case .met366085: (layout, accent) = ("press", "#543e30")
        case .met437835: (layout, accent) = ("print", "#7d275e")
        case .met53659: (layout, accent) = ("sea", "#2d605b")
        case .met461566: (layout, accent) = ("garden", "#19595f")
        case .met437658: (layout, accent) = ("salon", "#406243")
        case .met12116: (layout, accent) = ("garden", "#315938")
        case .web226924: (layout, accent) = ("sea", "#007068")
        case .web310861: (layout, accent) = ("garden", "#204c37")
        case .web168919: (layout, accent) = ("film", "#c3b0fc")
        case .web193036: (layout, accent) = ("bloom", "#983658")
        case .web280234: (layout, accent) = ("night", "#b4bcff")
        case .web308723: (layout, accent) = ("press", "#2a4453")
        case .web325241: (layout, accent) = ("print", "#a44408")
        case .web307668: (layout, accent) = ("ticket", "#1c5280")
        case .web314946: (layout, accent) = ("salon", "#68412a")
        case .web123025: (layout, accent) = ("print", "#006f68")
        case .web205823: (layout, accent) = ("night", "#d8e6f3")
        case .web254289: (layout, accent) = ("film", "#f6c174")
        case .web183144: (layout, accent) = ("garden", "#465d36")
        case .web269920: (layout, accent) = ("bloom", "#684881")
        case .web275089: (layout, accent) = ("night", "#fcb778")
        case .web267431: (layout, accent) = ("post", "#b13939")
        case .web310749: (layout, accent) = ("post", "#147465")
        case .web224557: (layout, accent) = ("bloom", "#9b4263")
        case .web289222: (layout, accent) = ("journal", "#453c39")
        case .web161875: (layout, accent) = ("salon", "#743025")
        case .web310859: (layout, accent) = ("garden", "#135747")
        case .web183554: (layout, accent) = ("film", "#e9dcca")
        case .web191189: (layout, accent) = ("bloom", "#58428a")
        case .web175704: (layout, accent) = ("ticket", "#b22e3f")
        case .web321320: (layout, accent) = ("bloom", "#634174")
        case .web282878: (layout, accent) = ("print", "#a32c55")
        case .web347972: (layout, accent) = ("night", "#d6bfff")
        case .web226917: (layout, accent) = ("gallery", "#8a521e")
        case .web276936: (layout, accent) = ("salon", "#942f34")
        case .web194343: (layout, accent) = ("garden", "#14604f")
        case .web291004: (layout, accent) = ("garden", "#484d28")
        case .web338418: (layout, accent) = ("ticket", "#885d10")
        case .web308721: (layout, accent) = ("press", "#164a58")
        case .web296293: (layout, accent) = ("salon", "#835817")
        case .web188800: (layout, accent) = ("press", "#684832")
        case .web297200: (layout, accent) = ("bloom", "#a23c53")
        case .web320448: (layout, accent) = ("bloom", "#843752")
        case .web227730: (layout, accent) = ("garden", "#8a4824")
        case .web290851: (layout, accent) = ("garden", "#345d27")
        case .web140395: (layout, accent) = ("sea", "#1d66a2")
        case .web169110: (layout, accent) = ("garden", "#785421")
        case .web338589: (layout, accent) = ("salon", "#705335")
        case .web304389: (layout, accent) = ("print", "#146090")
        case .web270309: (layout, accent) = ("salon", "#515960")
        case .web232029: (layout, accent) = ("garden", "#274e3b")
        case .web49345: (layout, accent) = ("salon", "#72503d")
        case .web310487: (layout, accent) = ("post", "#76461e")
        case .web332593: (layout, accent) = ("bloom", "#9c5060")
        case .web268327: (layout, accent) = ("film", "#c4cafa")
        case .web64213: (layout, accent) = ("sea", "#125b86")
        case .boardingGate: (layout, accent) = ("post", "#234677")
        case .campPatch: (layout, accent) = ("garden", "#385839")
        case .calendarDay: (layout, accent) = ("ticket", "#a33730")
        case .honeyJar: (layout, accent) = ("garden", "#825317")
        case .tvNight: (layout, accent) = ("film", "#9dd5cc")
        case .libraryLoan: (layout, accent) = ("ticket", "#773643")
        case .noren: (layout, accent) = ("sea", "#23485d")
        case .snowPost: (layout, accent) = ("night", "#dbecff")
        case .popPrint: (layout, accent) = ("print", "#b62f64")
        case .galleryArch: (layout, accent) = ("salon", "#914621")
        case .portPass: (layout, accent) = ("post", "#245568")
        case .desertPost: (layout, accent) = ("gallery", "#954824")
        case .metroMap: (layout, accent) = ("ticket", "#285789")
        case .polarDay: (layout, accent) = ("night", "#b2ebf7")
        case .botanyLab: (layout, accent) = ("garden", "#21583c")
        case .marketDay: (layout, accent) = ("print", "#895811")
        case .morningNews: (layout, accent) = ("press", "#433932")
        case .linenBook: (layout, accent) = ("journal", "#755733")
        case .movieStub: (layout, accent) = ("film", "#e7b6aa")
        case .instantDate: (layout, accent) = ("journal", "#9c4621")
        case .blueprint: (layout, accent) = ("press", "#184f8c")
        case .recordSleeve: (layout, accent) = ("sound", "#803754")
        case .moonLetter: (layout, accent) = ("night", "#d8c9ed")
        case .indigoDye: (layout, accent) = ("sea", "#303e74")
        case .redSun: (layout, accent) = ("print", "#b03223")
        case .bambooFold: (layout, accent) = ("garden", "#526233")
        case .collageDuo: (layout, accent) = ("film", "#dedad1")
        case .triptych: (layout, accent) = ("gallery", "#353d42")
        case .memphis: (layout, accent) = ("print", "#6148a3")
        case .museumTag: (layout, accent) = ("press", "#343331")
        case .london: (layout, accent) = ("post", "#853c35")
        case .nightStack: (layout, accent) = ("film", "#e2b17e")
        case .verona: (layout, accent) = ("salon", "#a04630")
        case .seaCliffs: (layout, accent) = ("sea", "#125e6e")
        case .oldStreet: (layout, accent) = ("post", "#885635")
        case .fourViews: (layout, accent) = ("journal", "#854639")
        case .flowerPaper: (layout, accent) = ("garden", "#566331")
        case .parisLights: (layout, accent) = ("night", "#ffc691")
        case .tripPrints: (layout, accent) = ("journal", "#3c605c")
        case .pinkAlbum: (layout, accent) = ("bloom", "#a7466d")
        case .islandMail: (layout, accent) = ("post", "#12665d")
        case .alpinePass: (layout, accent) = ("ticket", "#1c6558")
        case .sunsetBay: (layout, accent) = ("gallery", "#964636")
        case .filmLab: (layout, accent) = ("film", "#e78c61")
        case .coffeeLetter: (layout, accent) = ("ticket", "#794522")
        case .bluePorcelain: (layout, accent) = ("sea", "#24548d")
        case .matchaNote: (layout, accent) = ("gallery", "#516633")
        case .sakuraWindow: (layout, accent) = ("bloom", "#943f61")
        case .cityPress: (layout, accent) = ("press", "#75382a")
        case .violetGallery: (layout, accent) = ("salon", "#64457c")
        }
    }

    var css: String {
        guard layout != "vinyl" else { return "" }
        let dark = layout == "night" || layout == "film"
        return """
        :root{--accent:\(accent);--ground:\(dark ? "#121722" : "#f7f4ed");--sheet:\(dark ? "#222839" : "#fffdf7");
        --ink:var(--accent);--gold:var(--accent);--muted:\(dark ? "#e7ded5" : "#584e47");
        --line:color-mix(in srgb,var(--ink) 43%,var(--sheet))}
        @media(prefers-color-scheme:dark){
            :root{--sheet:#202528;--ground:#12171a;--muted:#dedad2;--ink:color-mix(in srgb,var(--accent) 32%,white);--gold:var(--ink)}
        }
        .player:not([hidden]){border-color:var(--line)}
        .post header{border-block:3px double;padding:6px 0}
        .post .player{border-style:dashed;border-radius:6px}
        .post main{border-top:5px solid transparent;border-image:repeating-linear-gradient(120deg,#ad4036 0 12px,transparent 12px 20px,#315f88 20px 32px,transparent 32px 40px) 5}
        :is(.film,.night) h1{font-weight:400;letter-spacing:.1em}
        .film .stage{border-block:9px dotted #b7aea1}
        .film .player{border-radius:4px;background:#17181d}
        :is(.ticket,.press,.print,.sound) h1{font-family:system-ui,sans-serif;text-align:left;font-weight:800}
        :is(.ticket,.press,.print,.sound) .date{text-align:left}
        .ticket main{border-block:5px dotted var(--ink)}
        .ticket .player{border-radius:0;border:2px dashed var(--ink)}
        .ticket #clock{padding:12px 0 12px 10px;border-left:1px dashed}
        .garden header:before,.garden header:after{height:7px;border-radius:100% 0;background:var(--ink)}
        .garden .player{border-radius:26px 3px}
        .bloom header:before,.bloom header:after{height:9px;background:radial-gradient(circle,var(--ink) 2px,transparent 3px) center/15px 9px}
        .bloom h1,.journal h1{font-family:"Kaiti TC","Bradley Hand",serif;font-style:italic}
        .bloom .player{border:4px double var(--line)}
        .print header{justify-content:start;margin-left:0}
        .print header:before{flex:none;width:22px;height:22px;border-radius:50%;background:var(--ink)}
        .print header:after{display:none}
        .print .player{border:2px solid;border-radius:0;box-shadow:5px 5px var(--ink)}
        .print #play{border-radius:0}
        .press header{border-block:4px double;padding:5px 0}
        .press h1{font:700 30px Georgia,serif;border-bottom:1px solid;padding-bottom:8px}
        .press .player,.gallery .player{border-radius:0;border-width:1px 0;box-shadow:none;background:none}
        .sea header:before,.sea header:after{height:8px;background:radial-gradient(ellipse at top,transparent 48%,var(--ink) 50% 62%,transparent 65%) center/18px 8px}
        .sea .player{border-radius:6px 28px;border-bottom:4px double}
        .night main{background:radial-gradient(ellipse at top,color-mix(in srgb,var(--ink) 12%,transparent),transparent 48%)}
        .night .player{box-shadow:0 0 28px color-mix(in srgb,var(--ink) 18%,transparent)}
        .salon header{outline:3px double var(--line);outline-offset:5px}
        .salon h1{margin-top:24px;font-style:italic}
        .salon .player{border:4px double;border-radius:2px}
        .journal .date{border-bottom:1px dashed var(--line);padding-bottom:8px}
        .journal .player{border-radius:5px;box-shadow:0 4px 0 var(--line)}
        .journal header{letter-spacing:.12em}
        .gallery h1{font-weight:400;text-align:left;margin-top:30px}
        .gallery .date{text-align:left;letter-spacing:.08em}
        .gallery .card{box-shadow:0 0 0 6px var(--sheet),0 8px 18px #0002}
        .sound header{letter-spacing:.3em}
        .sound .player{border-radius:14px;border-left:6px solid}
        :is(.ticket,.film,.sound,.post) h1{font-family:ui-monospace,monospace}
        :is(.press,.gallery,.sea,.film,.print,.ticket) :is(.face,.face img,.card){border-radius:0}
        """
    }
}
