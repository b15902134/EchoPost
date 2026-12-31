# EchoPost・聲音明信片

用 SwiftUI 記錄生活裡的聲音與畫面，把一段日常寄給想念的人，也留一份給未來的自己。

**老師接手上架**　[從這裡開始](Release/README.md) · [下載 Xcode 專案](https://github.com/b15902134/EchoPost/archive/refs/heads/main.zip) · [TestFlight 清單](Release/TestFlight.md)

[支援網頁](https://b15902134.github.io/EchoPost/) · [隱私政策草稿](https://b15902134.github.io/EchoPost/privacy.html) · [Google 郵局技術附錄](Release/Appendix.md)

[操作實錄 · 1 分 37 秒](media/operation-guide.mp4) · [有聲成品 · 12 秒](media/city.mp4) · [互動明信片原檔](media/city.html)

![《城市的聲音》明信片正反面，雨後街口的黃傘與即將離站的公車](media/05-card.png)

## 《城市的聲音》

> 給搬離台北的你
>
> 今天又差一步沒搭上公車。  
> 聽到最後那兩聲了嗎？以前你總說，下一班就好。  
> 今天我也沒追，沿著騎樓，多走了兩站。
>
> 還在等車的我

這是我的 SwiftUI 期末專題。照片裡看得到公車，卻看不到以前陪我等車的人。於是我把那兩聲短音留在第 9.48 秒和第 10.14 秒，讓朋友讀完信，可以回頭聽一次。

街景以 AI 生成，環境聲由程式合成。單張成品使用「復古旅行」模板。無聲操作影片則在 iPhone 模擬器中使用三張照片示範換圖。若 GitHub 沒有直接播放影片，請下載檔案。互動版請先下載 city.html，再用支援 JavaScript 的瀏覽器開啟。

## 從製作到拆信

| 調整紙飛機 | 打開信封 | 翻到背面 |
| --- | --- | --- |
| ![縮放並移動貼紙](media/studio.gif) | ![在 Safari 點擊封蠟拆信](media/seal.gif) | ![將海景翻到信件背面](media/turn.gif) |

1. **內容**　最多選取 12 張照片，錄下最長 60 秒的聲音、匯入音檔或選擇蕭邦夜曲。第一次打開聲音頁時，TipKit 會問「現在，你聽見了什麼？」
2. **設計**　在藝術工作室調整字體、配色、郵票和圖層。音波由實際音訊的 120 個分段計算而來。移錯位置可以復原。
3. **完成**　預覽正反面後存進收藏，也可以設定時光膠囊。分享 HTML 時，收件人可用照片兩側的箭頭換圖，左右滑動翻面，或開啟全文閱讀。
4. **重逢**　用「臺北 兩站」搜尋不同欄位的文字，或從每日回憶 Widget 回到作品詳細頁。

## 1.0.0（Build 1）發行候選版

App 和每日回憶 Widget 的最低部署版本均為 iOS 18.0。iOS 26 以上可搭配相容的裝置端語音模型產生字幕，舊版可手動輸入。設定頁新增隱私權與使用條款，寄件前需確認上傳同意。

此版更換了 Bundle ID 與 App Group。舊開發版的收藏不會自動轉移，請先保留舊 App 並匯出備份，再於新版匯入核對。

本機候選版已完成未簽署的 Release 封存，88 項 Swift 測試通過。尚未上架，真機跨裝置寄收仍待驗證。公開原始碼保留自訂郵局設定。

[商店文案](Release/AppStore.txt) · [隱私政策草稿](Release/Privacy-DRAFT.html) · [素材授權待核清冊](Release/素材授權清冊.csv)

## 在 Xcode 執行

1. 使用支援 project.xcproj 格式的 Xcode 27，開啟 [final2.xcodeproj](final2.xcodeproj)。
2. 選擇 final2 scheme 和符合部署版本的 iPhone 或 iPad 模擬器，按 ⌘R。可先用相簿、文字及音訊匯入體驗本機流程。
3. 真機執行時，替 App 和 DailyMemoryExtension 選擇開發團隊，設定可用的 Bundle ID。兩個 target 須共用同一個 App Group，並同步更新 [entitlements](DailyMemory.entitlements) 和程式中的群組識別碼。
4. 錄音、拍攝與定位需要對應權限。麥克風收音、藍牙與背景中斷請在實體裝置測試。

## Google 郵局（選用）

這份程式碼已移除個人部署網址。建立自己的 Apps Script 專案，依照[安裝說明](GooglePost/安裝說明.txt)部署 [Code.gs](GooglePost/Code.gs)，再將 [EPGooglePost.swift](final2/EchoPost/Infrastructure/Cloud/EPGooglePost.swift) 的 YOUR_APPS_SCRIPT_EXEC_URL 換成部署網址。未設定郵局仍可本機收藏及匯出 HTML。

第四版支援單人或 2 至 50 台裝置共用序號。雙方須連到同一個郵局。寄件人從詳細頁取得序號或 QR Code，收件人在郵局輸入或掃描後領取。這份示範未驗證正式後端的跨裝置寄收。

**隱私**　第四版允許公開寄送，管理者可讀取上傳內容。撤回無法刪除已下載的副本。HTML 內含照片、文字和聲音，分享前請確認內容與授權。

## 專案導覽

| 目錄 | 主要內容 |
| --- | --- |
| [App](final2/EchoPost/App) | 啟動、分頁、Router 與 Widget 深層連結 |
| [DesignSystem](final2/EchoPost/DesignSystem) | 外觀、字型、語言與明信片動畫 |
| [Features](final2/EchoPost/Features) | 創作、圖層編輯、收藏及郵局介面 |
| [Domain](final2/EchoPost/Domain) | EPCard、搜尋、寄送與封存規則 |
| [Infrastructure](final2/EchoPost/Infrastructure) | AVFoundation、SwiftData、網路及匯出 |
| [DailyMemory](DailyMemory) | WidgetKit 時間軸與主畫面小工具 |
| [EchoPostChecks](EchoPostChecks) | Swift Testing 測試與 WebKit 檢查 |

在 macOS 專案根目錄執行 `swift test --package-path EchoPostChecks`。郵局本機測試需依序將 GooglePost/Code.gs 和 GooglePost/Test.js 放入同一個 JavaScriptCore 環境執行。本機測試無法驗證實際 Google 部署或真機收音。

## 素材與授權

字型授權文件見 [Fonts](final2/EchoPost/Fonts)。夜曲的曲目和演奏者資訊可在選曲介面查看。錄音、圖片及字型各有其授權條件，公開再散布前須逐項確認。
