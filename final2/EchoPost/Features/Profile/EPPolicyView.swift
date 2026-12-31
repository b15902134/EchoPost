import SwiftUI

struct EPPolicyView: View {
    static var title: String { epText("隱私權與使用條款", "Privacy & Terms") }

    var body: some View {
        List {
            Section(epText("私人收藏", "Private collection")) {
                Text(epText("草稿、照片和錄音儲存在裝置。可從收藏刪除作品，另存的備份與匯出檔需另外刪除。相機、麥克風、定位與 Face ID 權限可在系統設定管理。", "Drafts, photos and recordings are saved on your device. Delete postcards in your collection and remove exported files and backups separately. Manage camera, microphone, location and Face ID access in Settings."))
                Text(epText("每日回憶會和小工具共用縮圖、地點與文字摘要。可在作品詳細頁關閉顯示。", "Daily Memory shares thumbnails, places and excerpts with the widget. You can exclude a postcard in its details."))
            }
            Section(epText("序號寄送", "Code delivery")) {
                Text(epText("寄件時，Google Drive 保存作品，Google 試算表記錄標題、署名、序號、時間、領取狀態與憑據摘要，以處理寄收、重試及限額。管理者可讀取內容，未提供端對端加密。私人座標欄位不隨信寄出，仍請檢查文字、影像與聲音。", "When you send a postcard, Google Drive stores the content. Google Sheets records titles, sender names, codes, dates, claim status and credential digests for delivery, retries and quotas. The operator can read the content. There is no end-to-end encryption. Private coordinate fields are excluded. Check your text, images and audio before sending."))
                Text(epText("取得序號的人可在 7 天內依名額領取。可從寄件頁撤回。過期或撤回後停止領取，郵局會嘗試將檔案移到垃圾桶，寄件紀錄仍保留。已下載的副本無法收回。", "Anyone with the code can claim within seven days while slots remain. Revoke it from the sending screen. Expiration or revocation stops claims. The service attempts to move the file to trash and retains delivery records. Downloaded copies remain."))
            }
            Section(epText("分享責任", "Sharing responsibly")) {
                Text(epText("只分享有權使用的內容。錄製人聲前請取得同意。禁止騷擾、侵權及散布他人私密資訊。HTML、影片和備份可以被轉傳。", "Share only content you have rights to use. Ask before recording others. Harassment, infringement and sharing private information without consent are prohibited. HTML files, videos and backups can be forwarded."))
                Text(epText("如需協助，請勿在公開討論區貼出序號、私人照片或錄音。", "When seeking help, never post pickup codes, private photos or recordings publicly."))
                if let url = URL(string: "https://github.com/b15902134/EchoPost/issues") {
                    Link(epText("公開技術支援", "Public technical support"), destination: url)
                }
            }
        }
        .navigationTitle(Self.title)
    }
}
