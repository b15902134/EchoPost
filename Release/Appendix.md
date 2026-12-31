# 附錄｜用 Google Apps Script 打造一座數位聲音郵局

### 一封明信片，是怎麼從我的手機跑到另一個人的手機裡？

在完成 EchoPost 的本機收藏功能之後，我開始思考另一個問題。

如果我在台北製作了一張聲音明信片，想把它寄給住在高雄的朋友，而我們彼此沒有登入相同的帳號，我該怎麼讓他的手機取得這張明信片？

最直覺的方式，是直接透過通訊軟體傳送檔案。

但我希望保留一點收到信件時的期待感。朋友收到的第一個訊息，可以只有短短的一句話。

> 「有一封信寄給你。  
等你戴上耳機再拆。  
EP-ABCD-EFGH-23」

（以上為示意序號）

在輸入序號以前，他還不知道照片裡拍了什麼，也不知道我留下了哪一段聲音。

為了實現這個想法，我使用 Google Apps Script、Google Sheets 和 Google Drive，搭配 Swift 的 URLSession，建立了 EchoPost 專屬的數位郵局。

## 01. System Architecture｜一座由三項 Google 服務組成的郵局

最初選擇後端技術時，我希望能找到一種方便管理、容易部署，而且可以直接與 SwiftUI App 溝通的方式。

最後，我選擇將 Google 提供的三項服務分別負責不同的工作。

- Google Apps Script｜郵局工作人員，處理寄送、領取、驗證及撤回。
- Google Sheets｜郵件登記簿，記錄序號、寄送時間與領取狀態。
- Google Drive｜郵件保管室，保存照片、聲音與明信片資料。
- Swift URLSession｜傳送網路請求與接收回應。
- JSON｜統一資料交換格式。
- Keychain｜保存裝置識別與操作憑據。

```text
寄件人的 EchoPost
    ↓ HTTPS POST / JSON
Google Apps Script
    ├─ Google Sheets　序號與寄件紀錄
    └─ Google Drive　明信片完整資料
    ↓ 回傳領取序號
EP-ABCD-EFGH-23
    ↓ 輸入序號或掃描 QR Code
收件人的 EchoPost 向郵局領取作品
    ↓ SwiftData
本機收藏
```

例如寄出《城市的聲音》時，Google Sheets 會記錄這封信的標題、序號和到期時間，而實際的街景照片、十二秒環境音與藝術設計資料，則保存在 Google Drive。

當朋友輸入序號，Apps Script 就會根據登記簿找到對應的檔案，再將完整作品交給他的手機。

## 02. Google Apps Script｜建立自己的 Web API

Google Apps Script 可以使用 JavaScript 撰寫程式，並透過網頁應用程式的部署方式，提供一個讓 App 存取的網址。

在 EchoPost 中，我將這個網址作為郵局的 API 入口。

當 Swift 傳送 HTTP POST 請求時，Apps Script 會執行 doPost(e)，讀取 App 傳過來的 JSON 資料，再依照操作種類決定接下來要做什麼。

*Code.gs · JAVASCRIPT*

```javascript
function doPost(e) {
  const lock = LockService.getScriptLock();
  try {
    if (!e || !e.postData || e.postData.length > LIMIT + 4096) return output_({error:'size'});
    const req = JSON.parse(e.postData.contents);
    const cfg = PropertiesService.getScriptProperties().getProperties();
    if (!cfg.SHEET || !cfg.FOLDER || !cfg.POST_SECRET) return output_({error:'setup'});
    if (!['ping','register','send','sendGroup','claim','revoke','status'].includes(req.action)) return output_({error:'invalid'});
    if (req.action === 'ping' && !req.key) return output_({service:'EchoPost/4',canSend:true});
    if (req.action !== 'claim') {
      if (typeof req.key !== 'string' || !/^device-[A-F0-9-]{36}$/.test(req.key)) return output_({error:'key'});
      // Older clients expect v2 when they register. No approval row is required.
      if (['ping','register'].includes(req.action)) {
        return output_({service:'EchoPost/2',canSend:true,deviceID:'EP-'+digest_(req.key).slice(2,14)});
      }
    }
    if (typeof req.token !== 'string' || !/^[0-9a-f-]{36}$/i.test(req.token || '')) return output_({error:'invalid'});
    if (!lock.tryLock(12000)) return output_({error:'busy'});
    const sheet = SpreadsheetApp.openById(cfg.SHEET).getSheetByName('Post');
    const result = handlePost_(req, sheet, cfg, Date.now());
    SpreadsheetApp.flush();
    return output_(result);
  } catch (err) {
    return output_({error:'server'});
  } finally {
    if (lock.hasLock()) lock.releaseLock();
  }
}
```

這裡的 e.postData.contents 就是 App 傳送過來的內容。透過 JSON.parse()，可以將 JSON 字串轉換成 JavaScript 物件，再讀取其中的 action 欄位。

目前 EchoPost 第四版郵局提供七種主要操作。

- ping　確認郵局服務是否正常
- register　相容舊版裝置登記流程
- send　寄送單人明信片
- sendGroup　 寄送多人明信片
- claim　 領取明信片
- status　查詢寄件與領取狀態
- revoke　撤回已寄出的明信片

這樣的設計讓所有操作可以共用同一個 API 網址，透過不同的請求內容完成不同工作。

### 回程也需要一種共同語言

朋友輸入序號後，畫面可能出現一封信，也可能只顯示「已過期」。兩種答案都用 JSON 包裝，手機才知道接下來該做什麼。

```javascript
function output_(value) {
  return ContentService.createTextOutput(JSON.stringify(value)).setMimeType(ContentService.MimeType.JSON);
}
```

## 03. Initializing the Post Office｜第一次建立郵局時會發生什麼事？

如果每次部署都需要手動建立試算表、資料夾、欄位與排程，後續維護會很容易漏掉其中一個步驟。

因此，我建立了 setupEchoPost()，負責初始化整座郵局。

*Code.gs · JAVASCRIPT*

```javascript
function setupEchoPost() {
  const props = PropertiesService.getScriptProperties();
  if (!props.getProperty('SHEET')) {
    const book = SpreadsheetApp.create('EchoPost 郵局');
    const sheet = book.getSheets()[0];
    sheet.setName('Post');
    sheet.appendRow(['序號','寄件人','標題','寄件時間','到期時間','狀態','領取時間','Drive ID','寄件識別','領取裝置']);
    sheet.setFrozenRows(1);
    sheet.hideColumns(8,3);
    const folder = DriveApp.createFolder('EchoPost 私人明信片');
    props.setProperties({SHEET:book.getId(), FOLDER:folder.getId()});
  }
  const book = SpreadsheetApp.openById(props.getProperty('SHEET'));
  const post = book.getSheetByName('Post');
  post.getRange(1,11).setValue('寄件裝置摘要');
  post.hideColumns(11);
  post.getRange(1,12).setValue('領取裝置上限');
  if (!props.getProperty('POST_SECRET')) {
    props.setProperty('POST_SECRET', Utilities.getUuid()+Utilities.getUuid());
  }
  // Disable legacy sender credentials, including on previous deployments.
  props.deleteProperty('SEND_KEY');
  if (!ScriptApp.getProjectTriggers().some(t => t.getHandlerFunction() === 'cleanupEchoPost')) {
    ScriptApp.newTrigger('cleanupEchoPost').timeBased().everyHours(6).create();
  }
  console.log('試算表 https://docs.google.com/spreadsheets/d/' + props.getProperty('SHEET'));
  console.log('已啟用免申請寄件及每日限額。');
}
```

第一次執行時，程式會自動完成以下工作。

- 建立 EchoPost 郵局試算表。
- 建立名為 Post 的工作表。
- 建立寄件及領取紀錄欄位。
- 建立 Google Drive 明信片資料夾。
- 保存試算表與資料夾的識別碼。
- 建立伺服器端的秘密金鑰。
- 設定過期郵件清理排程。

之後再次執行初始化程式時，會沿用已經保存的試算表與資料夾設定。這讓我在更新郵局版本時，能夠繼續使用原本的寄件資料。

## 04. Google Sheets｜把試算表變成一份郵件登記簿

平常使用 Google Sheets，大多是在整理成績、計算費用，或是製作各種表格。這次我嘗試讓它負責管理明信片的生命週期。

每成功寄出一封新的明信片，就會在試算表中新增一列資料。目前第四版郵局共使用十二個主要欄位。

- A　序號　提供收件人領取
- B　寄件人　記錄寄件人的署名
- C　標題　明信片名稱
- D　寄件時間　記錄建立時間
- E　到期時間　判斷郵件是否過期
- F　狀態　可領取、已領取、撤回或過期
- G　領取時間　最近一次新增領取紀錄的時間
- H　Drive ID　對應完整明信片檔案
- I　寄件識別　驗證寄件操作及重送
- J　領取裝置　記錄已使用的領取憑據摘要
- K　寄件裝置摘要　計算裝置寄送限制
- L　領取裝置上限　控制單人及多人領取

以下是簡化後的示意資料。

- EP-ABCD-EFGH-23　城市的聲音　active　 0／1
- EP-JKLM-NPQR-45　海邊的夏天　claimed　1／1
- EP-STUV-WXYZ-67　畢業快樂　active　 3／10
- EP-BCDE-FGHJ-89　去年的今天　expired　0／1

以上均為說明用的虛構紀錄。

當一張明信片被寄出、領取或撤回，Apps Script 就會更新相對應的欄位。這也讓我能夠在管理端觀察每一封信目前的狀態，方便開發期間追蹤問題。

### 只知道序號，怎麼找到那一列？

我把序號當成查件的起點。查詢從第二列開始，略過欄位名稱，並要求整格相符。即使兩封信只差最後一個字元，也不能拿錯。

```javascript
function findRow_(sheet, column, value) {
  if (sheet.getLastRow() < 2) return 0;
  const cell = sheet.getRange(2,column,sheet.getLastRow()-1,1)
    .createTextFinder(value).matchEntireCell(true).matchCase(true).findNext();
  return cell ? cell.getRow() : 0;
}
```

## 05. Google Drive & JSON｜一張照片、一段聲音和一封信，怎麼一起寄出去？

EchoPost 的明信片可能包含標題與內文、寄件人與收件人、封面及其他相簿照片、音訊檔案、聲音波形、藝術模板、字體與配色、郵票及裝飾圖層，以及照片裁切位置。

如果將這些資料全部拆成試算表欄位，圖片與音訊的保存就會變得相當麻煩。

因此，我在 App 端使用 EPArchiveDocument 將作品整理成一份可傳輸的封存資料，再交給 Apps Script 保存。

簡化後的 JSON 結構如下。

```json
{
    "format": "EchoPost",
    "version": 1,
    "card": {
        "title": "城市的聲音",
        "sender": "還在等車的我",
        "recipient": "搬離台北的你",
        "message": "今天又差一步沒搭上公車。",
        "place": "台北・老站牌",
        "duration": 12,
        "waveform": [0.12, 0.25, 0.38, 0.21]
    },
    "image": "Base64 Image Data",
    "audio": "Base64 Audio Data"
}
```

此處為結構示意，省略部分欄位及實際媒體資料。

圖片與音訊可以透過 Base64 編碼轉換成文字形式，讓它們能夠和其他資料一起放進 JSON。

Apps Script 收到封存資料後，再將它轉換成 Blob，建立 Google Drive 檔案。

*Code.gs · JAVASCRIPT*

```javascript
const json = JSON.stringify(a);
const blob = Utilities.newBlob(json, 'application/json', Utilities.getUuid()+'.json');
if (blob.getBytes().length > LIMIT) return {error:'size'};
```

目前郵局設定的封存資料大小上限為 12,000,000 Bytes，約 12 MB。

Base64 編碼通常會讓原始二進位資料增加約三分之一的大小，因此照片解析度、照片數量與音訊長度，都會影響最後能否順利寄出。

另外，Base64 屬於資料編碼，無法提供加密保護。這也是後續設計隱私機制時，需要特別注意的地方。

### 照片不到 12 MB，為什麼還是寄不出去？

App 測量的是整個請求。接近上限時，除了照片，還要算進音訊、編碼後的文字與外層欄位。遇到這種情況，我會先移除一張相似的附圖。

```swift
let tooLarge = EPFailure.message(epText("明信片超過 12 MB，請減少照片。", "Over 12 MB. Remove some photos."))
guard (request.httpBody?.count ?? 0) <= 12_000_000 else { throw tooLarge }
```

## 06. Generating a Tracking Code｜每一封信，都有自己的領取序號

我希望 EchoPost 的領取序號容易閱讀、方便輸入、不容易混淆，而且不能直接從序號推算出別人的寄件順序。

最後，我將序號設計為 EP-XXXX-XXXX-XX。

EP 代表 EchoPost，後面則由十個英文字母及數字組成。

*Code.gs · JAVASCRIPT*

```javascript
const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
```

仔細看這串字元，可以發現少了幾個容易混淆的字母與數字，像是 I 和 1、O 和 0。使用者透過手機手動輸入時，就能減少看錯字元的機會。

序號由伺服器使用 UUID、秘密金鑰與 HMAC-SHA256 產生。

*Code.gs · JAVASCRIPT*

```javascript
let code;
do {
  const bytes = Utilities.computeHmacSha256Signature(Utilities.getUuid(),cfg.POST_SECRET);
  const raw = bytes.slice(0,10).map(b=>ALPHABET[b & 31]).join('');
  code = 'EP-'+raw.slice(0,4)+'-'+raw.slice(4,8)+'-'+raw.slice(8);
} while (findRow_(sheet,1,code));
```

每一個位置有 32 種可能的字元，十個位置在理論上共有 32¹⁰ = 1,125,899,906,842,624 種組合。

即使理論上的組合數量很大，程式仍然會在建立郵件以前，查詢試算表是否已經存在相同的序號。如果發生重複，就重新產生一組。

伺服器使用的秘密金鑰則保存在 Apps Script 的 Script Properties 中，避免直接寫進 iPhone App 的程式碼。

## 07. Sending a Postcard｜按下「上傳並取得序號」之後

當使用者完成作品，並決定透過 Google 郵局寄送時，App 會先準備一份用於傳送的作品副本。

接著將副本轉換成封存資料，透過 URLSession 傳送給 Apps Script。

*EPGooglePost.swift · SWIFT*

```swift
var body: [String: Any] = ["action": action]
if action == "sendGroup" { body["recipientLimit"] = ticket?.recipientLimit }
if action != "claim" && action != "ping" {
    if key.isEmpty {
        let device = try self.ticket("device")
        body["key"] = "device-" + device.token
    } else {
        body["key"] = key
    }
}
```

### 把信封交給 URLSession

我把這次操作的憑據、序號和封存資料放進同一個請求。POST 送出的內容取決於這次要做的事，領取時就不需要再把照片傳一次。

```swift
body["token"] = ticket?.token
body["code"] = ticket?.code
if let archive { body["archive"] = try JSONSerialization.jsonObject(with: archive) }
var request = URLRequest(url: url, timeoutInterval: 60)
request.httpMethod = "POST"
request.setValue("application/json", forHTTPHeaderField: "Content-Type")
request.httpBody = try JSONSerialization.data(withJSONObject: body, options: .withoutEscapingSlashes)
```

App 會依照寄件方式選擇 send 或 sendGroup，並附上本次操作所需的識別資料。

Apps Script 收到後，會先檢查作品格式、資料大小、裝置寄送額度及私人欄位。確認資料符合條件後，才會建立 Google Drive 檔案，並將寄件紀錄寫入 Google Sheets。

*Code.gs · JAVASCRIPT*

```javascript
const expires = now + 7*DAY;
const file = DriveApp.getFolderById(cfg.FOLDER).createFile(blob);
try {
  sheet.appendRow([code,cleanText_(a.card.sender),cleanText_(a.card.title),new Date(now),
    new Date(expires),'active','',file.getId(),token,'',device,limit]);
} catch (err) {
  file.setTrashed(true);
  throw err;
}
return {code,expires,recipientLimit:limit,receivedCount:0};
```

這裡有一個我覺得很重要的細節。

假設 Google Drive 已經成功建立檔案，Google Sheets 卻因為某些原因寫入失敗，這份檔案就會失去對應的寄件紀錄。

因此，我在 catch 裡將剛建立的檔案移至垃圾桶，避免留下無法透過序號找到的作品。

完成所有步驟後，伺服器才將序號與到期時間回傳給 App。這時候，使用者才會看到寄送成功的結果。

### 公車開進地下道，寄件結果卻還沒回來

如果伺服器已經存好信，只是手機沒有收到回覆，再按一次寄出會發生什麼事？沿用原本的寄件憑據時，郵局會先找既有紀錄。只要仍可領取、尚未到期且名額設定一致，就回傳原來的序號。

```javascript
const existing = findRow_(sheet,9,token);
if (existing) {
  const row = sheet.getRange(existing,1,1,12).getValues()[0];
  if (row[5] !== 'active' || +row[4] <= now) return {error:'unavailable'};
  if ((row[11] || 1) !== limit) return {error:'mode'};
  return {code:row[0], expires:+row[4], recipientLimit:limit, receivedCount:row[9] ? row[9].split(',').length : 0};
}
```

## 08. Receiving a Postcard｜當另一個人輸入序號

收件人可以手動輸入領取序號、貼上寄件人分享的訊息，或使用相機掃描 QR Code。

這三種方式最後都會取得一組符合格式的序號，並向 Apps Script 發送 claim 請求。

伺服器收到序號後，先從試算表尋找對應的紀錄。

*Code.gs · JAVASCRIPT*

```javascript
const index = findRow_(sheet,1,req.code);
if (!index) return {error:'unavailable'};
const row = sheet.getRange(index,1,1,12).getValues()[0];
```

找到紀錄之後，還要檢查明信片是否已經過期、被寄件人撤回，或達到領取裝置上限。

通過檢查後，就能透過 Google Drive ID 讀取原本的作品。

*Code.gs · JAVASCRIPT*

```javascript
const archive = JSON.parse(DriveApp.getFileById(row[7]).getBlob().getDataAsString('UTF-8'));
```

App 收到資料後，再將照片與聲音還原成媒體檔案，建立新的本機作品識別碼，最後透過 SwiftData 存進私人收藏。

### 收到回應，還得確認信封裡裝了什麼

HTTP 200 只能說明這次網路請求收到正常回應。手機還要檢查大小和資料格式，解碼後才知道郵局有沒有回報錯誤。

```swift
let (data, response) = try await session.data(for: request)
guard (response as? HTTPURLResponse)?.statusCode == 200, data.count <= 12_004_096,
      let result = try? EPJSON.decoder().decode(Response.self, from: data) else { throw Self.invalid }
```

整個過程對使用者來說，可能只需要輸入一組序號，再按下「領取並收藏」。

但在這幾秒鐘裡，其實已經完成了網路傳輸、資料庫查詢、檔案讀取、JSON 解碼、媒體驗證與本機儲存。

## 09. Multiple Recipients｜如果想把同一封信寄給全班同學呢？

最初設計 EchoPost 時，我想到的使用情境大多是一個人寫給另一個人。

後來我想到，假如今天是畢業典禮，有人錄下全班最後一次一起喊老師名字的聲音，再拍下一張大合照，應該也會希望每個人都能收藏同一份回憶。

因此，在第四版 Google 郵局中，我加入了多人領取功能。寄件人可以選擇單人寄送，或設定 2 至 50 台裝置共同領取。所有人都使用同一組序號或 QR Code。

*Code.gs · JAVASCRIPT*

```javascript
const limit = req.action === 'send' ? 1 : req.recipientLimit;
if (!Number.isInteger(limit) || limit < 1 || limit > 50) return {error:'invalid'};
```

假設今天設定三台裝置可以領取，寄件狀態就會依照以下方式改變。

- 寄件完成　0／3　active
- 第一台裝置領取　1／3　active
- 第二台裝置領取　2／3　active
- 第三台裝置領取　3／3　claimed
- 第四台裝置嘗試領取　3／3　拒絕新增領取

不過，這裡還有一個問題。

假設第一台手機已經成功向伺服器提出領取要求，下載途中卻突然斷線。重新按一次領取，應該算第一個人，還是第二個人？

為了解決這個情況，我讓伺服器記錄已經使用過的領取憑據摘要。

*Code.gs · JAVASCRIPT*

```javascript
const limit = Number.isInteger(row[11]) && row[11] >= 2 && row[11] <= 50 ? row[11] : 1;
const receivers = row[9] ? String(row[9]).split(',') : [];
```

*Code.gs · JAVASCRIPT*

```javascript
const retry = receivers.includes(token);
if (!retry && (row[5] === 'claimed' || receivers.length >= limit)) return {error:'unavailable'};
```

如果是相同的領取憑據再次提出要求，就允許在有效期限內、郵件未被撤回時重新下載，不會額外占用一個新的領取名額。

第一次領取時，才需要更新試算表。

*Code.gs · JAVASCRIPT*

```javascript
if (!retry) {
  receivers.push(token);
  const status = receivers.length >= limit ? 'claimed' : 'active';
  sheet.getRange(index,6,1,5).setValues([[status,new Date(now),row[7],row[8],receivers.join(',')]]);
}
return {archive};
```

多人寄送還有一個好處。即使一封信要分享給五十台裝置，Google Drive 仍然只需要保存一份原始作品，再由試算表記錄不同的領取進度。

目前的領取限制依據操作憑據進行管理，無法保證每個名額都代表一位不同的自然人。

### 已領取兩份，代表兩個人都聽完了嗎？

查詢進度時，郵局會先比對寄件憑據。顯示的數字代表已登記的領取憑據數，無法證明朋友已經打開信或播放錄音。這一點，我希望寄件人看得明白。

```javascript
if (req.action === 'status') {
  if (row[8] !== token) return {error:'unavailable'};
  return {recipientLimit:limit, receivedCount:receivers.length, status:row[5] === 'revoked' ? 'revoked' : +row[4] <= now ? 'expired' : row[5]};
}
```

## 10. LockService｜如果兩個人同時領取最後一個名額呢？

這是我在實作多人領取功能時，遇到的一個很有趣的問題。

假設一封明信片最多可以讓十台裝置領取，目前已經有九台裝置取得作品。這時候 A 和 B 同時按下領取。

如果兩個請求同時讀到 9／10，兩邊都可能判斷還有一個名額，最後造成實際領取數量超過原本設定的上限。

這種情況稱為 Race Condition，競爭條件。

因此，我使用 Apps Script 提供的 LockService 管理共用資料的存取順序。

*Code.gs · JAVASCRIPT*

```javascript
const lock = LockService.getScriptLock();
```

執行需要修改郵件紀錄的操作之前，先嘗試取得鎖定。

*Code.gs · JAVASCRIPT*

```javascript
if (!lock.tryLock(12000)) return output_({error:'busy'});
const sheet = SpreadsheetApp.openById(cfg.SHEET).getSheetByName('Post');
const result = handlePost_(req, sheet, cfg, Date.now());
SpreadsheetApp.flush();
return output_(result);
```

操作結束後，再透過 finally 釋放鎖定。

*Code.gs · JAVASCRIPT*

```javascript
} finally {
  if (lock.hasLock()) lock.releaseLock();
}
```

這樣 A 取得最後一個名額並更新試算表後，B 才會讀取最新的領取狀態。

如果等待超過十二秒仍然無法取得鎖定，伺服器就會回傳忙碌訊息，讓使用者稍後重新嘗試。

這個功能讓我第一次很具體地感受到，當一個 App 開始讓多位使用者共同操作資料時，程式執行的先後順序也會直接影響結果。

## 11. Expiration & Automatic Cleanup｜一封沒有人領取的信，應該保存多久？

如果每一封寄出的明信片都永久保存在 Google Drive，隨著照片和錄音持續增加，儲存空間也會逐漸累積。

因此，我將 EchoPost 郵局設計成暫時保管作品的地方。目前每一封新的明信片都有七天的領取期限。

```javascript
const DAY = 86400000;
const expires = now + 7 * DAY;
```

一天有 86,400,000 毫秒，將目前時間加上七天，就可以取得這封信的到期時間。即使自動清理程式尚未執行，伺服器在收到領取請求時，也會先檢查是否已經超過期限。

郵件狀態主要分為四種。

- active　仍可新增領取
- claimed　 已達領取上限
- revoked　 寄件人已撤回
- expired　 已超過有效期限

另外，我使用 Apps Script 的時間觸發程序，每六小時執行一次清理工作。

*Code.gs · JAVASCRIPT*

```javascript
if (!ScriptApp.getProjectTriggers().some(t => t.getHandlerFunction() === 'cleanupEchoPost')) {
  ScriptApp.newTrigger('cleanupEchoPost').timeBased().everyHours(6).create();
}
```

清理程式會逐筆確認試算表中的寄件紀錄。

### 撤回和清理，是兩個時間點

如果剛寄出去就發現照片裡露出門牌，我會先撤回序號。程式先寫入撤回狀態，再嘗試清理雲端檔案。這樣就算移動檔案時出了問題，後續領取也會被擋下。

```javascript
if (req.action === 'revoke' && row[5] === 'revoked' && row[8] === token) return {revoked:true};
if (+row[4] <= now || !['active','claimed'].includes(row[5])) return {error:'unavailable'};
if (req.action === 'revoke') {
  if (row[8] !== token) return {error:'unavailable'};
  sheet.getRange(index,6).setValue('revoked');
  SpreadsheetApp.flush();
  trash_(sheet,index,row[7]);
  return {revoked:true};
}
```

*Code.gs · JAVASCRIPT*

```javascript
function cleanupEchoPost() {
  const lock = LockService.getScriptLock();
  if (!lock.tryLock(10000)) return;
  try {
    const sheet = SpreadsheetApp.openById(PropertiesService.getScriptProperties().getProperty('SHEET')).getSheetByName('Post');
    const rows = sheet.getDataRange().getValues();
    for (let i=1; i<rows.length; i++) {
      const row = rows[i];
      if (row[5] === 'revoked' || +row[4] <= Date.now()) {
        if (row[5] !== 'revoked' && row[5] !== 'expired') sheet.getRange(i+1,6).setValue('expired');
        trash_(sheet,i+1,row[7]);
      }
    }
    SpreadsheetApp.flush();
  } finally { lock.releaseLock(); }
}
```

過期或撤回的作品會嘗試移至 Google Drive 垃圾桶，試算表則保留相關寄件紀錄。

移至垃圾桶後，檔案仍可能在 Google Drive 保留一段時間，並非立即永久刪除。

至於收件人已經下載到手機裡的作品，則會繼續留在他的私人收藏中。

這也是我希望保留的明信片特性。當一封信真正交到對方手中之後，它就成為對方可以自行保存的回憶。

## 12. Security & Privacy｜如何避免私人回憶被不小心公開？

在製作 EchoPost 的過程中，我開始意識到，聲音明信片可能包含比一般文字訊息更多的私人資訊。

照片裡可能有家人的臉，錄音裡可能有人叫出名字，地圖上也可能保存使用者真正居住的位置。

因此，我在 Google 郵局加入了幾項資料保護機制。

### 1. 限制私人欄位上傳

伺服器會檢查封存資料中是否包含不應寄出的欄位。

*Code.gs · JAVASCRIPT*

```javascript
if (!a || a.format !== 'EchoPost' || a.version !== 1 || !a.card || !a.card.title ||
    a.card.latitude != null || a.card.longitude != null || a.card.accountId != null) return {error:'invalid'};
if (typeof a.card.title !== 'string' || a.card.title.length > 512 ||
    a.card.privateCity != null || a.card.widgetAllowed != null) return {error:'invalid'};
const device = digest_(req.key);
```

因此，使用者可以在明信片上寫下「台北・老站牌」，同時將精確的經緯度保留在自己的裝置中。

### 2. 避免將操作憑據原文寫入試算表

寄件與領取時使用的識別資料，會經過 SHA-256 摘要處理，再保存至試算表。

*Code.gs · JAVASCRIPT*

```javascript
function digest_(value) {
  return 'h_' + Utilities.base64EncodeWebSafe(Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, value));
}
```

後續再次提出操作要求時，伺服器可以比較摘要，判斷是否符合原本的寄件或領取紀錄。

### 3. 避免試算表將文字當成公式

明信片的標題與署名都是使用者可以自行輸入的內容。為了避免 Google Sheets 將某些特殊文字解讀成公式，我在寫入前加入文字處理。

*Code.gs · JAVASCRIPT*

```javascript
function cleanText_(s) {
  // Prefix user-written text so Sheets never treats it as a formula.
  return "'" + String(s || '').slice(0,100).replace(/[\r\n]/g,' ');
}
```

透過限制長度、移除換行及加入文字前綴，降低試算表誤將內容當成公式執行的風險。

### 4. 寄件額度限制

目前第四版 Google 郵局採用免申請寄件機制，並提供以下限制。

- 單一裝置每日寄件　5 封
- 全站每日寄件　100 封
- 同一裝置寄件間隔　30 秒
- 全站 30 秒內寄件　最多 10 封
- 單封封存資料大小　12 MB
- 多人領取上限　50 台裝置
- 郵件有效期限　7 天
- 自動清理頻率　每 6 小時

每日額度以台北時間午夜作為重新計算的基準。這些限制可以降低短時間內大量寄送造成的資源消耗。實際可以使用的服務容量仍受到 Google 帳號配額與雲端儲存空間影響。

### 午夜過後，為什麼還要等一下？

假設我在晚上十一點五十九分五十秒寄出一張卡，凌晨零點零五秒又想寄第二張。每日額度已經重算，兩次寄件卻只隔了十五秒，仍要等到三十秒的間隔結束。

```javascript
function sendingLimit_(sheet, device, now) {
  const count = sheet.getLastRow()-1;
  if (count < 1) return null;
  const times = sheet.getRange(2,4,count,1).getValues();
  const senders = sheet.getRange(2,11,count,1).getValues();
  const midnight = Math.floor((now + 8*3600000)/DAY)*DAY - 8*3600000;
  let total = 0, mine = 0, latest = 0, burst = 0;
  for (let i=0; i<count; i++) {
    const time = +times[i][0];
    const same = senders[i][0] === device;
    if (time >= midnight) {
      total++;
      if (same) mine++;
    }
    if (same && time > latest) latest = time;
    if (time > now - SEND_INTERVAL) burst++;
  }
  if (total >= SITE_DAILY || mine >= DEVICE_DAILY) return 'quota';
  if (burst >= 10 || (latest && now-latest < SEND_INTERVAL)) return 'slow';
  return null;
}
```

### 5. 目前的隱私限制

目前版本使用 HTTPS 傳輸資料，郵局管理者仍然可以存取 Google Drive 中的作品內容。

EchoPost 尚未提供端對端加密，持有有效領取序號的人也可能取得作品。因此，涉及高度私人資訊的照片、對話與錄音，建議只保存在本機收藏中。

這也是未來如果要將 EchoPost 發展成正式公開服務，需要繼續改善的地方。

## 13. API Testing｜如何確認 Google 郵局真的有在運作？

完成部署之後，我希望能夠在不需要實際寄出明信片的情況下，先確認郵局服務是否正常。

因此，我設計了一個簡單的 ping 操作。

App 向 Apps Script 傳送以下 JSON。

```json
{
    "action": "ping"
}
```

目前部署中的第四版郵局會回傳以下內容。

```json
{
    "service": "EchoPost/4",
    "canSend": true
}
```

這次實際連線檢查取得 HTTP 200 回應，代表服務入口可以正常回應，並回報目前支援寄件功能。

另外，我也針對 Google 郵局建立本機測試程式，使用模擬的試算表與檔案環境，確認不同操作的處理結果。

### 測試結果

- Google Apps Script 正式網址連線　通過
- EchoPost 第四版服務回應　通過
- 單人寄件邏輯　本機測試通過
- 多人寄件邏輯　本機測試通過
- 重複領取處理　本機測試通過
- 多人領取上限　本機測試通過
- 寄件撤回　本機測試通過
- Xcode 專案編譯　通過
- Swift Testing　88／88 通過
- 實體裝置跨裝置完整寄收　尚待驗證

這次測試也讓我學到，伺服器能夠回應請求、程式邏輯能夠通過測試，以及兩台實體手機真的能夠完成寄收，是三種不同層次的驗證。

### 公開原始碼和正式郵局的差別

這份紀錄對應 EchoPost 1.0.0（Build 1）候選版。GitHub 的公開專案保留郵局網址欄位，下載後要先設定自己的部署網址。上面提到的連線測試使用本機發行副本的設定。當時完成了未簽署的 Release 封存，尚未透過 TestFlight 驗證。

## 14. What I Learned｜從 SwiftUI 到後端開發

在開始製作 EchoPost 之前，我對 App 開發的想像大多集中在畫面上。

如何安排按鈕、如何切換頁面、如何讓動畫更自然，以及如何透過 SwiftUI 呈現自己想要的設計。

直到開始製作 Google 郵局，我才發現，一個看起來很簡單的「寄出」按鈕，背後其實有很多需要考慮的事情。

如果使用者連續按了兩次寄出，會不會產生兩封一模一樣的信？

如果照片已經上傳成功，試算表卻沒有寫入成功，該怎麼處理？

如果兩個人同時領取最後一個名額，應該讓誰取得作品？

如果寄件人撤回了一封信，已經收到信的人還能不能繼續保留？

這些問題讓我第一次從資料一致性、網路傳輸、並行操作、儲存空間及使用者隱私的角度，重新思考一個 App 的設計。

未來如果 EchoPost 的使用人數逐漸增加，我也希望進一步研究專用資料庫、物件儲存服務、帳號驗證與端對端加密，改善目前試算表架構在大量資料及同時請求下的限制。

不過，我最喜歡的還是整個流程最後發生的那件事。

一張在台北拍下的照片，一段只有十二秒的聲音，經過一次 JSON 編碼、一次網路傳輸、一份試算表紀錄和一組小小的領取序號，最後出現在另一個人的手機裡。

對程式來說，這是一次成功的資料傳輸。

對收到信的人來說，或許只是很久以前，有個人曾經陪自己站在公車站旁邊，慢慢收起雨傘，說過的一句話。

> 「下一班就好。」

## References｜延伸閱讀與技術文件

- [EchoPost GitHub 專案](https://github.com/b15902134/EchoPost)

- [Google Apps Script](https://developers.google.com/apps-script)

- [Google Apps Script — Web Apps](https://developers.google.com/apps-script/guides/web)

- [Google Sheets — Spreadsheet Service](https://developers.google.com/apps-script/reference/spreadsheet)

- [Google Drive — Drive Service](https://developers.google.com/apps-script/reference/drive)

- [Google Apps Script — Lock Service](https://developers.google.com/apps-script/reference/lock)

- [Google Apps Script — Properties Service](https://developers.google.com/apps-script/reference/properties)

- [Google Apps Script — Installable Triggers](https://developers.google.com/apps-script/guides/triggers/installable)

- [Apple Developer — URLSession](https://developer.apple.com/documentation/foundation/urlsession)

- [Apple Developer — Keychain Services](https://developer.apple.com/documentation/security/keychain-services)

- [Apple Developer — SwiftData](https://developer.apple.com/documentation/swiftdata)
