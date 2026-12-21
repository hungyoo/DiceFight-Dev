/* DICE FIGHT 多語系：語言判斷、介面文字翻譯
   - 語言：先看存檔（設定選單切換的結果），沒有就看瀏覽器語言（zh 開頭用中文，其他用英文）
   - 遊戲資料（卡牌、角色、劇情…）的英文寫在 data/lang/en.js，載入時直接替換
   - 介面文字：畫面畫好後自動把中文換成 data/lang/en.js 的 I18N.en.text（整句對照）與 I18N.en.re（含數字的句型）
   這個檔案要最先載入。 */
const LANG_KEY='dicefight.lang';
const LANG=(()=>{try{const s=localStorage.getItem(LANG_KEY);if(s==='zh'||s==='en')return s;}catch(e){}
  return /^zh/i.test((navigator.languages&&navigator.languages[0])||navigator.language||'')?'zh':'en';})();
const I18N={en:{text:{},re:[]}};
if(LANG==='en')document.documentElement.lang='en';
const CJK=/[\u3000-\u303f\u4e00-\u9fff\uff00-\uffef]/;
/* 翻譯一段字：完全相同的句子 → 句型（正規表示式）→ 找不到就原樣 */
function T(s){if(LANG==='zh'||s==null)return s;const D=I18N.en;s=String(s);if(!CJK.test(s))return s;
  const m=s.match(/^(\s*)([\s\S]*?)(\s*)$/),core=m[2];
  if(Object.prototype.hasOwnProperty.call(D.text,core))return m[1]+D.text[core]+m[3];
  for(const [re,to] of D.re){if(re.test(core))return m[1]+core.replace(re,to)+m[3];}
  return s;}
/* 程式裡的組合句（含 HTML、變數）：直接給中英兩個版本 */
const TL=(zh,en)=>LANG==='en'?en:zh;
function setLang(l){try{localStorage.setItem(LANG_KEY,l);}catch(e){}location.reload();}
/* 自動翻譯畫面上的文字與提示屬性 */
const I18N_ATTRS=['title','aria-label','alt','placeholder'];
function i18nNode(n){
  if(n.nodeType===3){const v=n.nodeValue;if(v&&CJK.test(v)){const t=T(v);if(t!==v)n.nodeValue=t;}return;}
  if(n.nodeType!==1)return;
  for(const a of I18N_ATTRS){const v=n.getAttribute&&n.getAttribute(a);if(v&&CJK.test(v)){const t=T(v);if(t!==v)n.setAttribute(a,t);}}
  if(n.tagName==='SCRIPT'||n.tagName==='STYLE')return;
  for(let c=n.firstChild;c;c=c.nextSibling)i18nNode(c);}
function i18nStart(){if(LANG==='zh')return;
  document.documentElement.lang='en';document.title=T(document.title);i18nNode(document.body);
  new MutationObserver(ms=>{for(const m of ms){
    if(m.type==='characterData')i18nNode(m.target);
    else if(m.type==='attributes')i18nNode(m.target);
    else m.addedNodes.forEach(i18nNode);}})
  .observe(document.body,{subtree:true,childList:true,characterData:true,attributes:true,attributeFilter:I18N_ATTRS});}
/* 文字自動縮小：標籤、按鈕的字超出框時，縮小字級到剛好一行（中英文都適用）
   [選擇器, 量寬度用的框（self=自己、parent=上一層）, 可用寬度比例] */
const FIT_RULES=[['.sktrait','self',.86],['.vstag>b','parent',.8],['.hub .hbtn span','parent',.72],['.hub .hgo span','parent',.7],
  ['.hub .hchap h2','parent',.8],['.hub .hchap p','parent',.8],['.skact span','self',.92]];
function fitOne(el,box,k){el.style.fontSize='';el.style.whiteSpace='nowrap';
  const r=document.createRange();r.selectNodeContents(el);
  for(let n=0;n<6;n++){const w=r.getBoundingClientRect().width,max=box.getBoundingClientRect().width*k;
    if(!w||!max||w<=max)return;
    const fs=parseFloat(getComputedStyle(el).fontSize);el.style.fontSize=Math.max(8,Math.floor(fs*max/w*10-1)/10)+'px';}}
function fitAll(){for(const [sel,b,k] of FIT_RULES)document.querySelectorAll(sel).forEach(el=>{if(el.getClientRects().length)fitOne(el,b==='parent'?el.parentElement:el,k);});}
let fitQ=0;function fitSoon(){if(fitQ)return;fitQ=requestAnimationFrame(()=>{fitQ=0;fitAll();});}
function fitStart(){fitSoon();new MutationObserver(fitSoon).observe(document.body,{subtree:true,childList:true,characterData:true});
  addEventListener('resize',fitSoon);document.fonts&&document.fonts.ready.then(fitSoon);}
