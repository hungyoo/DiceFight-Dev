/* DICE FIGHT 主畫面場景：章節面板、開始／繼續；以及卡牌資料、遊戲規則、更新紀錄頁的內容 */
/* 主畫面（使用者繪製，設計座標 2561×1441，用 VQ 換算到 844×475 舞台） */
let hubUI={menu:false,soon:false};
function renderHub(){
  const sv=loadStory(),going=sv&&!sv.done&&sv.i>0,pct=sv?Math.round((sv.done?SL().length:sv.i)/SL().length*100):0,H='art/UI/Hub/';
  const prog=sv&&sv.cleared?'✓ 已通關':going?`進度 ${pct}%・赤羽 HP ${sv.hp}/${STORY_HP}`:'';
  const menu=hubUI.menu?`<div class="stmenu" data-act="hubMenu"><div class="stmbox" data-act="hubNop"><h3>設定</h3>
    <button data-act="hubMute">${MUSIC.muted?'🔇 音樂與音效：關（點一下開啟）':'🔊 音樂與音效：開（點一下關閉）'}</button>
    ${going?'<button data-act="stNew">從頭開始序章</button>':''}
    <div class="hlang"><span>🌐</span><button data-act="hubLang" data-lang="zh" class="${LANG==='zh'?'on':''}">中文</button><button data-act="hubLang" data-lang="en" class="${LANG==='en'?'on':''}">English</button></div>
    <button data-act="go" data-to="log">更新紀錄</button><button data-act="hubMenu">關閉</button></div></div>`:'';
  $('#hubStage').innerHTML=`<div class="hub">${bgHTML('日常街道（傍晚）')}
    <img class="hubhero" src="art/Character/RedWind/RedWind_Fight.webp" alt="異我・赤羽" style="${VQ(-192,208,1918,2099)}">
    <button class="hgear" data-act="hubMenu" aria-label="設定" title="設定" style="${VQ(2394,39,151,106)}"><img src="art/UI/Story/Story_Btn_Settings.webp" alt=""></button>
    <button class="ver" data-act="go" data-to="log" title="更新紀錄" style="${VQ(36,1372,300,52)}">v${VERSION}</button>
    <img class="hframe" src="${H}Hub_ChapterFrame.webp" alt="" style="${VQ(1353,177,1185,660)}">
    <div class="hchap" style="${VQ(1353,177,1185,660)}"><div class="hpic"></div>
      <h2 style="${VQ(157,75,900,110)}">${TL('序章 裂隙之境','Prologue <small>Realm of the Rift</small>')}</h2>
      <p style="${VQ(162,200,900,60)}">平凡的傍晚，你墜入了黑暗虛無…</p>${prog?`<p class="prog" style="${VQ(162,262,900,50)}">${prog}</p>`:''}</div>
    <button class="hbtn" data-act="hubSoon" style="${VQ(1452,683,385,131)}"><img src="${H}Hub_Btn_Levels.webp" alt=""><span>其他關卡</span></button>
    <button class="hgo" data-act="${going?'stCont':'stNew'}" style="${VQ(2045,638,397,193)}"><span>${going?'繼續!':'出發!'}</span></button>
    <button class="hbtn" data-act="go" data-to="cards" style="${VQ(1600,1293,429,129)}"><img src="${H}Hub_Btn_Cards.webp" alt=""><span>卡牌資料</span></button>
    <button class="hbtn r" data-act="go" data-to="rules" style="${VQ(2048,1292,423,129)}"><img src="${H}Hub_Btn_Rules.webp" alt=""><span>規則</span></button>
    ${hubUI.soon?`<div class="hsoon" role="status">其他關卡即將開放</div>`:''}${menu}</div>`;
}
/* 主畫面按鈕：設定選單、音樂開關、「其他關卡」提示 */
function hubAct(a,d){
  if(a==='hubMenu'){hubUI.menu=!hubUI.menu;renderHub();return true;}
  if(a==='hubNop')return true;
  if(a==='hubLang'){const l=d&&d.lang;if(l&&l!==LANG)setLang(l);return true;}
  if(a==='hubMute'){MUSIC.toggle();renderHub();return true;}
  if(a==='hubSoon'){hubUI.soon=true;renderHub();clearTimeout(hubAct.t);hubAct.t=setTimeout(()=>{hubUI.soon=false;if($('#hubStage .hsoon'))renderHub();},1800);return true;}
  return false;}

/* 頁面內容（開遊戲時填入） */
$('#traitRules').innerHTML=CHARS.map(c=>TL(`<li><b>${esc(c.name)}</b>（${c.cls}）「${esc(c.trait)}」：${esc(c.desc)}</li>`,`<li><b>${esc(c.name)}</b> (${c.cls}) <i>${esc(c.trait)}</i>: ${esc(c.desc)}</li>`)).join('');
$('#verTag').textContent=`DICE FIGHT v${VERSION}`;
$('#verBtn').textContent=`v${VERSION}・更新紀錄`;
$('#clog').innerHTML=CHANGELOG.map(c=>`<article><h3>v${c.v}${c.v===VERSION?'<span class="now">目前版本</span>':''}<small>${c.date}・${c.prd}</small></h3><ul>${c.items.map(i=>`<li>${esc(i)}</li>`).join('')}</ul></article>`).join('');
$('#libGrid').innerHTML=CARDS.map(c=>`<div class="libcard" style="--gc:${ATTR[c.attr].color}">${CardView.html(c.id,{w:140})}<div class="libtxt"><div class="lname">${esc(c.name)}<span class="fgem s" title="${ATTR[c.attr].name}"></span><span class="mute">${ATTR[c.attr].name}</span></div><div class="lstat"><span>點數 ${c.pts}</span><span>傷害 ${c.dmg}</span><span>減傷 ${c.block}</span></div><div class="ctext"><span class="ascl">升冪</span>${esc(ascText(c))}</div><div class="ctext"><span class="skl sp">出牌技能</span>${esc(c.pt)}</div><div class="ctext"><span class="skl sb">減傷技能</span>${esc(c.bt)}</div></div></div>`).join('');
