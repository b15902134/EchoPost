# EchoPost 本機資料檢查

使用 Swift Testing，透過 `Sources/EPModelCore` 的相對符號連結編譯實際 App 的 `EPModels.swift` 與 `EPCode.swift`，不是另外複製一份實作。

一般環境在本目錄執行 `swift test`。

若開發沙盒無法寫入系統模組快取，可以先建立 `.build/ModuleCache`，再將 `CLANG_MODULE_CACHE_PATH` 與 `SWIFTPM_MODULECACHE_OVERRIDE` 指到該目錄，使用本地 module cache 編譯。受控環境可能需要停用 SwiftPM 自己的額外 sandbox。

涵蓋：

- 分享編號本體以 EP 開頭時，不會被當作前綴誤刪。
- SwiftData 寫入後，以另一個收藏庫實例重新開啟仍保留私人回憶及媒體路徑。
- 原稿修改不會改變已建立的寄出版本副本。
- 共用媒體仍被另一張明信片引用時，不會提早刪除。
- 同一身分儲存更新不會重複建立，時間膠囊維持封存狀態。
- 本機媒體檔案路徑不可逃離收藏目錄。
- 非有限、過短或過長的錄音不能通過寄出驗證。

通知取消由 App 注入收藏庫的移除回呼執行，資料層不會在無 App bundle 的測試程序中啟動通知中心。

## HTML 明信片

在 iOS 模擬器的 Xcode RunCodeSnippet 中，以 EPCardExport.swift 為來源檔，執行 WebKit/HTMLPostcardRegression.swift 的完整內容。成功時會印出 PASS HTML regression。此檢查需要 App 內的圖片與 WebKit，獨立於 swift test。

檢查單張無聲卡、封蠟、翻面、長文安全顯示、關閉動態、窄螢幕、延遲換圖、快速切換及模擬背景恢復。預覽環境可能忽略系統外觀覆寫，因此測試會分別強制套用深色與淺色 CSS。系統外觀即時切換仍需另外驗證。

## 影音與創作工具

在 iOS 模擬器使用 EPCardExport.swift 作為 Xcode RunCodeSnippet 的來源，分別執行 WebKit/StudioRegression.swift 和 WebKit/FilmRegression.swift。兩者使用暫存資料。檢查 Ink、QR、trace 均為 true，影片應包含一條視訊、一條音訊，時長 12 秒且畫面為 720 × 960。這兩項檢查獨立於 SwiftPM 測試。

真機驗收入口

- 在藝術工作室的模板、色彩及新增工具中，分別檢查依照片推薦版面、聲音配色、手寫、地圖描線與去背。手寫及描線以透明圖片加入，需有可用的照片圖層。確認 Apple Pencil、手指繪圖、復原與草稿恢復。
- 收藏中的回憶探索可切換年鑑、日曆、唱片機、電台、地球儀及展間。確認播放完成才換曲、切換頁面會停播，並驗證未解鎖卡片不會出現。地球儀需要具備地點座標的作品與地圖服務。
- 在作品詳細頁的更多選單匯出 MP4。Google 郵局產生有效領取碼後可列印 QR 明信片，測試紙本掃描與有效期限。
- 匯出 HTML 時可選短片或字幕。辨識需裝置支援並已安裝對應語言模型。自行輸入的字幕按行等分音檔長度。字幕與影片會寫入分享檔，應在寄送前核對。檢查有聲播放權限、雙指縮放、減少動態效果和橫向顯示。
