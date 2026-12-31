// Run locally only. Concatenate after Code.gs and execute with JavaScriptCore.
const rows = [[]], files = {}, cfg = {SHEET:'s',FOLDER:'f',POST_SECRET:'secret'};
let n = 0;
const sheet = {
  appendRow(row){ rows.push(row); },
  getLastRow(){ return rows.length; },
  getDataRange(){ return {getValues:()=>rows}; },
  getRange(i,c,h,w){ return {
    getValues:()=>rows.slice(i-1,i-1+(h||1)).map(r=>r.slice(c-1,c-1+(w||1))),
    setValues:v=>rows[i-1].splice(c-1,v[0].length,...v[0]),
    setValue:v=>rows[i-1][c-1]=v,
    clearContent:()=>rows[i-1][c-1]='',
    createTextFinder(value){return {
      matchEntireCell(){return this},matchCase(){return this},
      findNext(){const j=rows.findIndex(r=>r[c-1]===value);return j<0?null:{getRow:()=>j+1}}
    }}
  }}
};
const PropertiesService={getScriptProperties:()=>({getProperties:()=>cfg,getProperty:k=>cfg[k]})};
const SpreadsheetApp={openById:()=>({getSheetByName:()=>sheet}),flush(){}};
const LockService={getScriptLock:()=>({tryLock:()=>true,hasLock:()=>true,releaseLock(){}})};
const ContentService={MimeType:{JSON:1},createTextOutput:s=>({setMimeType:()=>JSON.parse(s)})};
const Utilities={getUuid:()=>String(++n),computeHmacSha256Signature:()=>Array(10).fill(n),
  DigestAlgorithm:{},computeDigest:(_,x)=>x,base64EncodeWebSafe:x=>x,
  newBlob:s=>({getBytes:()=>s,getDataAsString:()=>s})};
const DriveApp={getFileById:id=>files[id],getFolderById:()=>({createFile(blob){
  const id=String(++n);return files[id]={getId:()=>id,getBlob:()=>blob,setTrashed:()=>delete files[id]};
}})};
function post(req){const contents=JSON.stringify(req);return doPost({postData:{contents,length:contents.length}})}
function check(ok,name){if(!ok)throw Error(name)}
const key='device-'+'A'.repeat(36);
const send={action:'send',key,token:'a'.repeat(36),archive:{format:'EchoPost',version:1,card:{title:'=1',sender:'A'}}};
check(post({...send,key:'wrong'}).error==='key','key');
check(post({...send,key:cfg.POST_SECRET}).error==='key','server secret rejected');
check(post({action:'ping'}).service==='EchoPost/4','direct service');
check(post({action:'register',key}).canSend,'legacy registration');
const first=post(send), code=first.code;
check(code && post(send).code===code && rows.length===2 && rows[1][2]==="'=1",'retry');
rows[1].length=11; // legacy single-recipient row
const statusReq={...send,action:'status',code};
check(post(statusReq).status==='active','pending delivery');
check(post({...statusReq,token:'e'.repeat(36)}).error==='unavailable','private status');
const claim={action:'claim',token:'b'.repeat(36),code};
check(post(claim).archive && post(claim).archive,'claim retry');
check(post({...claim,token:'c'.repeat(36)}).error==='unavailable','second device');
check(post(statusReq).status==='claimed','pickup');
const revoke={...send,action:'revoke',code};
check(post({...revoke,token:claim.token}).error==='unavailable','owner only');
check(post(revoke).revoked && post(revoke).revoked && !post(claim).archive,'revoke');
check(post({...send,token:'d'.repeat(36)}).error==='slow','revoke does not reset cooldown');
const second=post({...send,key:'device-'+'B'.repeat(36),token:'d'.repeat(36)});
rows[2][4]=new Date(0);
check(post({...claim,code:second.code}).error==='unavailable','expiry');
cleanupEchoPost();
check(rows[2][5]==='expired' && !Object.keys(files).length,'cleanup');
const now = Date.UTC(2026,11,28,15,59,59);
const owner = digest_(key);
rows.length = 1;
function addRow(t,who) { rows.push(['','','',new Date(t),'','revoked','','','','',who]); }
for (let i=1; i<=DEVICE_DAILY; i++) addRow(now-i*60000,owner);
check(sendingLimit_(sheet,owner,now)==='quota','device daily quota');
check(!sendingLimit_(sheet,owner,now+1000),'midnight Taipei');
check(!sendingLimit_(sheet,'other',now),'other device');
for (let i=DEVICE_DAILY; i<SITE_DAILY; i++) addRow(now-60000,'other'+i);
check(sendingLimit_(sheet,'new',now)==='quota','global quota');
rows.length=1;
for(let i=0;i<10;i++) addRow(now-1000,'other'+i);
check(sendingLimit_(sheet,'new',now)==='slow','global burst');
check(!sendingLimit_(sheet,'new',now+30000),'burst recovers');
rows.length=1;
const group={...send,action:'sendGroup',recipientLimit:2};
check(post({...group,recipientLimit:51}).error==='invalid','max recipients');
const shared=post(group);
check(shared.recipientLimit===2 && shared.code,'group send');
const one={...claim,code:shared.code}, two={...one,token:'c'.repeat(36)};
const progress={...statusReq,code:shared.code};
check(post(one).archive && post(one).archive,'retry one');
check(post(progress).receivedCount===1 && post(progress).status==='active','partial');
check(post(group).code===shared.code && post(send).error==='mode','retry mode');
check(post(two).archive && post(progress).receivedCount===2 && post(progress).status==='claimed','full');
check(!post({...one,token:'d'.repeat(36)}).archive && post(one).archive,'cap and retry');
check(post({...revoke,code:shared.code}).revoked && !post(two).archive,'group revoke');
'PASS GooglePost v4'
