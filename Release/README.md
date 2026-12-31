# EchoPost 1.0.0（1）｜老師接手發行

這份原始碼支援 iOS 18 以上的 iPhone、iPad 和每日回憶 Widget。先確認由哪個 Apple Developer 團隊持有 App，再建立正式紀錄。程式庫中的識別碼僅為候選值，沒有附上憑證或團隊權限。

## 1　下載和設定

[下載 main ZIP](https://github.com/b15902134/EchoPost/archive/refs/heads/main.zip)，解壓縮後在專案根目錄開啟終端機。建議使用已驗證過專案格式的 Xcode 27 和 Python 3。Python 3 僅供選用工具使用。

**正式郵局已內建。** 直接開啟 final2.xcodeproj，跳到第 3 節設定 Apple 簽署即可。只有需要產生獨立副本或自訂設定時，才需執行以下指令。

```sh
python3 Release/prepare.py
```

輸入 App Bundle ID、App Group 和郵局網址。工具會在桌面建立獨立的 EchoPost-Signing- 開頭資料夾，保留下載的原始碼。請開啟工具印出的新專案路徑。郵局網址留空會沿用內建的正式郵局。網址會包含在發行 App 中，不能用作管理憑證。

## 2　Google 郵局

- 沿用既有服務時，不必重建資料表或部署。請先確認管理者、服務配額、保存期限與申訴管道。
- 自行建置時，在 [Apps Script](https://script.google.com/) 新增獨立專案，貼入 [Code.gs](../GooglePost/Code.gs)，執行 setupEchoPost 並授權。請勿貼入 Test.js。
- 新增網頁應用程式部署，執行身分選管理者。若開放匿名存取，任何人都可使用寄件配額，管理者亦可讀取內容。先以非私人資料測試。複製結尾為 /exec 的網址。
- 使用下列命令檢查服務。預期收到 EchoPost/4 與 canSend 為 true。這只驗證入口。

```sh
printf '郵局網址：'
read -r POST_URL
curl -sSL -H 'Content-Type: application/json' -d '{"action":"ping"}' "$POST_URL"
unset POST_URL
```

[郵局設定與限額](../GooglePost/安裝說明.txt) · [運作原理與程式碼](Appendix.md)

## 3　Apple 簽署

1. 在 Apple Developer 帳號確認兩個 App ID 和一個 [App Group](https://developer.apple.com/help/account/identifiers/register-an-app-group/) 均屬於發布團隊。預設分別為 com.b15902134.EchoPost、com.b15902134.EchoPost.DailyMemory、group.com.b15902134.EchoPost。更換前綴時工具會同步更新 Widget 和 App 的共用資料位置。
2. 在 Xcode 選擇 final2 及 DailyMemoryExtension 兩個 target，在 Signing & Capabilities 勾選自動簽署並選相同 Team。兩個 target 的 App Groups 都要勾選同一群組，核對簽署描述檔包含此能力。
3. 選 final2 scheme，先在實體裝置執行。更換 Bundle ID 後舊版收藏不會自動轉移，先匯出備份再驗證新版匯入，確認媒體可讀前保留舊 App。
4. 在 [App Store Connect 建立 App](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/)，選主 App 的 Bundle ID。確認版本與 Build 號，重傳新建置時同步遞增兩個 target 的 Build。
5. 選 generic iOS device，執行 Product → Archive，從 Organizer 驗證封存並透過 Distribute App → App Store Connect [上傳](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)。處理完成後加入 TestFlight 測試群組，驗收通過再送審。

## 4　交付資料與限制

- [繁中與英文名稱、介紹及關鍵字](AppStore.txt)
- [使用支援](https://b15902134.github.io/EchoPost/) · [雙語隱私政策草稿](https://b15902134.github.io/EchoPost/privacy.html)
- [素材清冊](素材授權清冊.csv) · [TestFlight 驗收紀錄](TestFlight.md)
- 送審前由發布者補上私人客服、營運者與資料刪除方式、紀錄保留期限，確認政策與 App 內文字一致，完成 App Store Connect 隱私申報。公開 Issues 僅用於非私人技術問題。
- 依 [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/) 核實使用者內容防護、檢舉與封鎖需要，逐項確認照片和錄音再散布授權。清冊不代表取得授權。
- 現有證據為本機候選版未簽署 Archive、88 項 Swift 測試及郵局模擬測試。未驗證老師團隊的簽署、實體雙機寄收、TestFlight 或 App Store 審核。
