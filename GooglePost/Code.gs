// EchoPost — deploy as a standalone Apps Script, executing as the owner.
const LIMIT = 12000000;
const DAY = 86400000;
const DEVICE_DAILY = 5;
const SITE_DAILY = 100;
const SEND_INTERVAL = 30000;
const ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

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

function output_(value) {
  return ContentService.createTextOutput(JSON.stringify(value)).setMimeType(ContentService.MimeType.JSON);
}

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

function findRow_(sheet, column, value) {
  if (sheet.getLastRow() < 2) return 0;
  const cell = sheet.getRange(2,column,sheet.getLastRow()-1,1)
    .createTextFinder(value).matchEntireCell(true).matchCase(true).findNext();
  return cell ? cell.getRow() : 0;
}

function digest_(value) {
  return 'h_' + Utilities.base64EncodeWebSafe(Utilities.computeDigest(Utilities.DigestAlgorithm.SHA_256, value));
}

function cleanText_(s) {
  // Prefix user-written text so Sheets never treats it as a formula.
  return "'" + String(s || '').slice(0,100).replace(/[\r\n]/g,' ');
}

// Called inside the script lock. Count accepted rows, including revoked mail.
// No persistent counter can diverge from the saved messages on retries.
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

function handlePost_(req, sheet, cfg, now) {
  const token = digest_(req.token);
  if (req.action === 'send' || req.action === 'sendGroup') {
    const limit = req.action === 'send' ? 1 : req.recipientLimit;
    if (!Number.isInteger(limit) || limit < 1 || limit > 50) return {error:'invalid'};
    const existing = findRow_(sheet,9,token);
    if (existing) {
      const row = sheet.getRange(existing,1,1,12).getValues()[0];
      if (row[5] !== 'active' || +row[4] <= now) return {error:'unavailable'};
      if ((row[11] || 1) !== limit) return {error:'mode'};
      return {code:row[0], expires:+row[4], recipientLimit:limit, receivedCount:row[9] ? row[9].split(',').length : 0};
    }
    const a = req.archive;
    if (!a || a.format !== 'EchoPost' || a.version !== 1 || !a.card || !a.card.title ||
        a.card.latitude != null || a.card.longitude != null || a.card.accountId != null) return {error:'invalid'};
    if (typeof a.card.title !== 'string' || a.card.title.length > 512 ||
        a.card.privateCity != null || a.card.widgetAllowed != null) return {error:'invalid'};
    const device = digest_(req.key);
    const blocked = sendingLimit_(sheet,device,now);
    if (blocked) return {error:blocked};
    const json = JSON.stringify(a);
    const blob = Utilities.newBlob(json, 'application/json', Utilities.getUuid()+'.json');
    if (blob.getBytes().length > LIMIT) return {error:'size'};
    let code;
    do {
      const bytes = Utilities.computeHmacSha256Signature(Utilities.getUuid(),cfg.POST_SECRET);
      const raw = bytes.slice(0,10).map(b=>ALPHABET[b & 31]).join('');
      code = 'EP-'+raw.slice(0,4)+'-'+raw.slice(4,8)+'-'+raw.slice(8);
    } while (findRow_(sheet,1,code));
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
  }
  if (typeof req.code !== 'string' || !/^EP-[A-HJ-NP-Z2-9]{4}-[A-HJ-NP-Z2-9]{4}-[A-HJ-NP-Z2-9]{2}$/.test(req.code)) return {error:'invalid'};
  const index = findRow_(sheet,1,req.code);
  if (!index) return {error:'unavailable'};
  const row = sheet.getRange(index,1,1,12).getValues()[0];
  const limit = Number.isInteger(row[11]) && row[11] >= 2 && row[11] <= 50 ? row[11] : 1;
  const receivers = row[9] ? String(row[9]).split(',') : [];
  if (req.action === 'status') {
    if (row[8] !== token) return {error:'unavailable'};
    return {recipientLimit:limit, receivedCount:receivers.length, status:row[5] === 'revoked' ? 'revoked' : +row[4] <= now ? 'expired' : row[5]};
  }
  if (req.action === 'revoke' && row[5] === 'revoked' && row[8] === token) return {revoked:true};
  if (+row[4] <= now || !['active','claimed'].includes(row[5])) return {error:'unavailable'};
  if (req.action === 'revoke') {
    if (row[8] !== token) return {error:'unavailable'};
    sheet.getRange(index,6).setValue('revoked');
    SpreadsheetApp.flush();
    trash_(sheet,index,row[7]);
    return {revoked:true};
  }
  const retry = receivers.includes(token);
  if (!retry && (row[5] === 'claimed' || receivers.length >= limit)) return {error:'unavailable'};
  const archive = JSON.parse(DriveApp.getFileById(row[7]).getBlob().getDataAsString('UTF-8'));
  if (!retry) {
    receivers.push(token);
    const status = receivers.length >= limit ? 'claimed' : 'active';
    sheet.getRange(index,6,1,5).setValues([[status,new Date(now),row[7],row[8],receivers.join(',')]]);
  }
  return {archive};
}

function trash_(sheet,index,id) {
  if (!id) return;
  try {
    DriveApp.getFileById(id).setTrashed(true);
    sheet.getRange(index,8).clearContent();
  } catch (_) { /* Expired/revoked rows stay inaccessible. Retry on next cleanup. */ }
}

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
