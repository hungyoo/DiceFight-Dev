/* DICE FIGHT 劇情場景：對話、打字機、自動／快轉／紀錄、背景與立繪、戰前卡、戰鬥勝敗與獎勵三選一 */
/* ====== 劇情模式（序章） ====== */
let story=null,stUI={typing:null,shown:0,auto:false,log:false,card:false,end:false,lastI:-1};
function saveStory(){SAVE.set(STORY_KEY,story);}
const newStory=()=>({i:0,hp:STORY_HP,owned:[],uses:{},char:'akabane',cleared:(loadStory()||{}).cleared||false,fights:0});
const SL=()=>STORY.prologue;
const lineOf=i=>{const r=SL()[i];return r&&{id:r[0],scene:r[1],bg:r[2],who:r[3],face:r[4],pos:r[5],text:r[6],jump:r[7],pose:r[8]};};
const BG_KEY={'日常街道（傍晚）':'street','街道轉角（傍晚）':'corner','未知空間':'unknown','黑暗虛無空間':'void','黑暗虛無空間深處':'deep','未知空間／出口':'exit'};
/* 場景背景圖（使用者繪製）：沒有圖的場景沿用程式畫的背景 */
const STORY_BG_IMG={street:'Street',corner:'Corner',unknown:'Unknown',void:'Void',deep:'Void',exit:'Exit'};/* 深處與虛無空間共用紫色街道 */
/* 目前這一幕的背景圖網址（戰鬥畫面也用這張） */
function storyBgUrl(){const L=lineOf(story.i),k=L&&(BG_KEY[L.bg]||'void');return k&&STORY_BG_IMG[k]?`art/UI/Story/Story_BG_${STORY_BG_IMG[k]}.webp`:null;}
/* ===== 對戰前畫面（使用者繪製，設計座標 2561×1441） ===== */
const VQ=(x,y,w,h)=>{const k=844/2561;return `left:${(x*k).toFixed(1)}px;top:${(y*k).toFixed(1)}px;width:${(w*k).toFixed(1)}px;height:${(h*k).toFixed(1)}px`;};
function vsHTML(mid,n,m){const A=CHAR.akabane,bg=storyBgUrl(),V='art/UI/Story/';
  const skills=story.owned.slice(0,4).map((k,j)=>`<span class="vstag vsk" style="${VQ(112+j*228,1262,222,76)}" tabindex="0"><b>${esc(SKILL[k].name)}</b><i class="vstip"><b>輔助技能「${esc(SKILL[k].name)}」</b>${esc(SKILL[k].desc)}（本關持續生效）</i></span>`).join('');
  return `<div class="vsx" role="dialog" aria-label="${TL('對戰前：赤羽 對 ','Before battle: Red Wing vs ')}${esc(m.name)}">
  <div class="vsbg"${bg?` style="background-image:url('${bg}')"`:''}></div>
  <img class="vspor" src="art/Character/RedWind/RedWind_普通.webp" alt="赤羽" style="${VQ(80,150,1000,1360)}">
  <div class="vsmon" style="${VQ(1470,280,1040,700)}">${monsterArt(mid,true)}</div>
  <img class="vsframe" src="${V}VS_Frame.webp" alt="">
  <div class="vsbox l" style="${VQ(7,941,1249,447)}"></div>
  <div class="vsbox r" style="${VQ(1290,919,1201,421)}"></div>
  <b class="vsname l" style="${VQ(140,985,700,70)}">${esc(A.name)}<small>HP ${story.hp} / ${STORY_HP}</small></b>
  <span class="vstag tr red" style="${VQ(126,1046,222,76)}"><b>${esc(A.trait)}</b></span>
  <p class="vsdesc l" style="${VQ(372,1062,700,190)}">${esc(A.desc)}</p>
  ${skills}
  <b class="vsname r" style="${VQ(1486,985,900,70)}">${esc(m.name)}<small>HP ${m.hp}</small></b>
  <span class="vstag tr green" style="${VQ(1471,1046,222,76)}"><b>${esc(m.trait||m.cls)}</b></span>
  <p class="vsdesc r" style="${VQ(1717,1062,690,190)}">${esc(m.desc||'')}</p>
  <img class="vsemblem" src="${V}VS_Emblem.webp" alt="VS" style="${VQ(1004,240,601,601)}">
  <button class="vsgo" data-act="stFight" style="${VQ(1074,725,397,193)}"><span>開始</span></button>
  </div>`;}
function bgHTML(name){const k=BG_KEY[name]||'void';
  if(STORY_BG_IMG[k])return `<div class="bg bg-${k} bg-img" style="background-image:url('art/UI/Story/Story_BG_${STORY_BG_IMG[k]}.webp')"></div>`;
  const city=`<svg class="city" viewBox="0 0 844 180" preserveAspectRatio="none"><path fill="#1a1320" d="M0 180V70h60V40h50v60h40V20h70v80h30V60h60v40h50V30h80v90h40V50h60v70h50V10h70v110h40V60h60v120Z"/><g fill="#ffd27a" opacity=".7"><rect x="180" y="40" width="8" height="10"/><rect x="200" y="60" width="8" height="10"/><rect x="420" y="50" width="8" height="10"/><rect x="440" y="70" width="8" height="10"/><rect x="700" y="30" width="8" height="10"/><rect x="720" y="60" width="8" height="10"/></g></svg>`;
  const motes=n=>Array.from({length:n},(_,k)=>`<span class="mote" style="left:${(k*137)%844}px;top:${(k*71)%300+20}px;animation-delay:${(k%6)*.7}s"></span>`).join('');
  const inner=k==='street'||k==='corner'?city:k==='unknown'?Array.from({length:22},(_,j)=>`<i style="left:${(j*41)%844}px;height:${60+(j*13)%90}px;animation-delay:${(j%7)*.15}s"></i>`).join(''):motes(k==='exit'?6:18);
  return `<div class="bg bg-${k}">${inner}</div>`;}
function stageAt(i){const st={chars:{},mon:null};
  for(let k=0;k<=i;k++){const L=lineOf(k);for(const [n,id] of Object.entries(STORY_STAGE.enter))if(id===L.id)st.chars[n]={pose:'普通',enterAt:k};
    if(L.who in STORY_SPEAKERS){st.chars[L.who]=st.chars[L.who]||{enterAt:k};if(L.pose)st.chars[L.who].pose=L.pose;}
    if(L.id in STORY_STAGE.monster)st.mon=STORY_STAGE.monster[L.id];}
  return st;}
function battleOf(L){return L&&L.jump.startsWith('戰鬥：')?STORY_MONSTER(L.jump):null;}
function renderStory(){
  const box=$('#storyStage');if(!story)return;
  if(stUI.end){box.innerHTML=`<div class="endcard"><div><h2>序章　完</h2><p>「裂隙之境」・下一章即將開放</p><p class="thanks">感謝您的試玩，歡迎填寫遊戲問卷，<br>讓我更有開發的方向與動力！</p><div class="endbtns">${SURVEY_URL?`<a class="survey" href="${esc(SURVEY_URL)}" target="_blank" rel="noopener">填寫遊戲問卷</a>`:''}<button data-act="stHub">回到主畫面</button></div></div></div>`;return;}
  const L=lineOf(story.i),st=stageAt(story.i),fresh=stUI.lastI!==story.i;
  const sp=STORY_SPEAKERS[L.who],nar=!sp,mid=battleOf(L);
  const por=Object.entries(st.chars).map(([n,c])=>{const S=STORY_SPEAKERS[n],side=n==='赤羽'?'l':'r';const on=n===L.who;
    return `<img class="por ${side}${on?' on':''}${c.enterAt===story.i&&fresh?' enter':''}${on&&fresh&&c.pose?' v-'+c.pose:''}" src="${poseImg(S,c.pose)}" alt="${esc(S.name)}">`;}).join('');
  const mon=st.mon?`<div class="smon">${monsterArt(st.mon,false)}</div>`:'';
  const full=L.text,shown=stUI.typing===null?full:full.slice(0,stUI.shown);
  let card='';
  if(mid&&stUI.card){const m=CHAR[mid],n=SL().filter((r,k)=>k<=story.i&&r[7].startsWith('戰鬥：')).length;
    card=vsHTML(mid,n,m);}
  const log=stUI.log?`<div class="stlog"><div class="stbar"><button data-act="stLog">關閉紀錄</button></div>${SL().slice(0,story.i+1).map(r=>`<p><b>${esc(r[3]==='旁白'?'':STORY_SPEAKERS[r[3]]?STORY_SPEAKERS[r[3]].name:T(r[3]))}</b>${esc(r[6])}</p>`).join('')}</div>`:'';
  box.innerHTML=`${bgHTML(L.bg)}${mon}${por}
    <div class="sttitle">${esc(L.scene)}</div>
    <div class="stbar stbtns"><button class="sbtn" data-act="stAuto" aria-pressed="${stUI.auto}" aria-label="自動播放" title="自動播放" style="left:603.4px;top:12.5px;width:49.4px;height:34.9px"><img src="art/UI/Story/Story_Btn_Auto.webp" alt=""></button><button class="sbtn" data-act="stSkip" aria-label="快轉" title="快轉" style="left:657.1px;top:15.2px;width:54.7px;height:28.7px"><img src="art/UI/Story/Story_Btn_Skip.webp" alt=""></button><button class="sbtn" data-act="stLog" aria-label="對話紀錄" title="對話紀錄" style="left:717.4px;top:14.5px;width:54.7px;height:29.0px"><img src="art/UI/Story/Story_Btn_Log.webp" alt=""></button><button class="sbtn" data-act="stMenu" aria-label="選單" title="選單" style="left:776.4px;top:10.9px;width:49.8px;height:34.9px"><img src="art/UI/Story/Story_Btn_Settings.webp" alt=""></button></div>${stUI.menu?`<div class="stmenu" data-act="stMenu"><div class="stmbox" data-act="stNop"><h3>選單</h3><button data-act="stMute">${MUSIC.muted?'🔇 音樂與音效：關（點一下開啟）':'🔊 音樂與音效：開（點一下關閉）'}</button><button data-act="stHub">回到主畫面</button><button data-act="stMenu">關閉</button></div></div>`:''}
    <div class="tbox${nar?' nar':''}" data-act="stTap" role="button" tabindex="0" aria-label="${TL('下一句','Next line')}">${sp?`<span class="tname" style="--nc:${sp.color}"><i></i><b>${esc(sp.name)}</b></span>`:''}<div class="ttext">${esc(shown)}</div>${stUI.typing===null?`<span class="tnext${mid?' fight':''}">${mid?'<em>⚔ 點一下進入戰鬥</em>':''}<img src="art/UI/Story/Story_Next.webp" alt=""></span>`:''}</div>${card}${log}`;
  stUI.lastI=story.i;
}
function typeLine(){
  clearInterval(stUI.typing);const L=lineOf(story.i);stUI.shown=0;stUI.card=false;
  const reduce=FAST||matchMedia('(prefers-reduced-motion: reduce)').matches;
  if(reduce){stUI.typing=null;renderStory();autoNext();return;}
  stUI.typing=setInterval(()=>{stUI.shown+=2;if(stUI.shown>=L.text.length){clearInterval(stUI.typing);stUI.typing=null;renderStory();autoNext();return;}
    const t=$('#storyStage .ttext');if(t)t.textContent=L.text.slice(0,stUI.shown);},40);
  renderStory();
}
function autoNext(){if(!stUI.auto)return;const i=story.i;setTimeout(()=>{if(stUI.auto&&story&&story.i===i&&stUI.typing===null&&!stUI.log&&!stUI.card&&$('#s-story:not(.hide)'))storyTap();},1400+lineOf(i).text.length*45);}
function storyTap(){
  if(stUI.typing!==null){clearInterval(stUI.typing);stUI.typing=null;renderStory();autoNext();return;}
  const L=lineOf(story.i);
  if(battleOf(L)){stUI.auto=false;stUI.card=true;renderStory();return;}
  if(L.jump.startsWith('前往：')||story.i>=SL().length-1){story.cleared=true;story.done=true;saveStory();stUI.end=true;stUI.auto=false;renderStory();return;}
  story.i++;saveStory();typeLine();
}
function storySkip(){let i=story.i;while(i<SL().length-1&&!battleOf(lineOf(i))&&!lineOf(i).jump.startsWith('前往：'))i++;story.i=i;saveStory();stUI.auto=false;typeLine();}
function startStoryBattle(){
  const L=lineOf(story.i),mid=battleOf(L),m=CHAR[mid];
  story.fight=mid;story.hpBefore=story.hp;story.reward=null;saveStory();
  G=newGame([{char:'akabane',deck:DEFAULT_DECK,hp:story.hp,max:STORY_HP,label:'赤羽',passive:story.owned.slice()},{char:mid,deck:m.deck,hp:m.hp,ai:true,label:m.name}]);
  G.ai=true;G.adv=true;G.story=true;G.tutorial=mid==='m_cloud';G.noHowto=!['m_cloud','m_shade'].includes(mid);G.advNote=[];G.advNoteRound=0;seq=[];sel=null;choice=[null,null];chooser=null;handoff=false;draft={stance:null,sw:null};
  fightStart();
}
function tutorHTML(){
  if(!G||!G.tutorial)return '';const ph=G.phase,r=G.rep;let t='';
  if(ph==='CHOOSE'&&chooser===0)t=G.round===1?TL('牠好像很愛出 <b>✊</b>……出 <b>✋</b> 就能克制牠，成為<b>進攻方</b>！','It seems to love throwing <b>✊</b>… Throw <b>✋</b> to beat it and become the <b>attacker</b>!'):TL('看穿對手的出拳習慣，就能一直壓制牠。手上的牌也可以當作選拳參考。','Read the opponent\'s habits and you can keep it pinned down. Your hand can also help you pick a fist.');
  else if(ph==='PLAY'&&r&&r.winner===0)t=TL('點數骰決定這回合能出幾點的牌。依序點選手牌，排成 <b>1→2</b>、<b>2→3</b> 或 <b>1→2→3</b> 的升冪會觸發技能！','The point die sets how many points of cards you can play. Tap cards in order: a Chain of <b>1→2</b>, <b>2→3</b> or <b>1→2→3</b> triggers skills!');
  else if(ph==='BLOCK'&&r&&r.winner===1)t=TL('被克制了，這回合我們是<b>防守方</b>。別慌，可以依升冪順序出牌來<b>減傷</b>，減傷會累加。','We got beaten. This round we\'re the <b>defender</b>. Don\'t panic: play cards in a Chain to <b>block</b>, and Block stacks up.');
  else if(ph==='ROUND_END')t=G.rep&&G.rep.winner==null?TL('平手了！姿態和點數都一樣，這回合誰都不能出牌。下一回合再猜一次。','A tie! Same stance and points, so nobody can play cards this round. Try again next round.'):TL('看看雙方各受到多少傷害。準備好就進入下一回合。','Check how much damage each side took. When you\'re ready, go to the next round.');
  else if(ph==='PLAY'||ph==='BLOCK')t=TL('對手正在行動，看看牠會怎麼出牌。','The opponent is acting. Let\'s see what it plays.');
  return t?`<div class="tutor"><img src="${RW_HEAD}" alt=""><p><b>${esc(T('赤羽'))}</b>　${t}</p></div>`:'';
}
/* ===== 獲勝畫面（使用者繪製，設計座標 2561×1441）：選一張輔助技能卡，再按「開始」繼續 ===== */
function winHTML(m,heal){const bg=storyBgUrl(),V='art/UI/Story/',sel=stUI.pick,xs=[1150,1460,1790];
  const cards=story.reward.map((id,j)=>`<button class="wcard${sel===id?' on':''}" data-act="stSel" data-k="${id}" style="${VQ(xs[j],945,291,403)};animation-delay:${.35+j*.08}s"><i class="wci"><b>${esc(SKILL[id].name)}</b><span>${esc(SKILL[id].desc)}</span><small>被動・本關持續生效</small></i></button>`).join('');
  const first=stUI.winFor!==story.i;stUI.winFor=story.i;/* 進場動畫只播一次；選卡重畫時不再重播 */
  return `<div class="stage winx${first?' anim':''}" role="dialog" aria-label="勝利">
  <div class="vsbg"${bg?` style="background-image:url('${bg}')"`:''}></div>
  <img class="wpor" src="art/Character/RedWind/RedWind_普通.webp" alt="赤羽" style="${VQ(50,140,1060,1440)}">
  <img class="wpanel" src="${V}Win_Panel.webp" alt="WIN" style="${VQ(972,0,1301,1433)}">
  <b class="wbar1" style="${VQ(1140,600,1000,90)}">擊敗${esc(m.name)}</b>
  <b class="wbar2" style="${VQ(1150,735,1000,90)}">HP 恢復<span>${G.P[0].hp} → ${heal}</span></b>
  <b class="wpick" style="${VQ(1152,860,1000,80)}">選擇一個輔助技能</b>
  ${cards}
  <button class="vsgo wgo" data-act="stPick" data-k="${sel||''}" ${sel?'':'disabled'} style="${VQ(2113,1201,397,193)}"><span>開始</span></button>
  </div>`;}
/* ===== 擊敗魔王（關卡完成）畫面（使用者繪製） ===== */
function clearHTML(m){const bg=storyBgUrl(),V='art/UI/Story/';
  return `<div class="stage winx clearx anim" role="dialog" aria-label="關卡完成">
  <div class="vsbg"${bg?` style="background-image:url('${bg}')"`:''}></div>
  <img class="wpor" src="art/Character/RedWind/RedWind_普通.webp" alt="赤羽" style="${VQ(50,140,1060,1440)}">
  <img class="ctitle" src="${V}Clear_Title.webp" alt="STAGE CLEAR" style="${VQ(1015,27,1486,937)}">
  <div class="cbox" style="${VQ(55,966,2413,471)}"></div>
  <b class="cname" style="${VQ(172,1055,600,70)}">赤羽</b>
  <p class="cline" style="${VQ(180,1135,1900,90)}">剛剛真是千鈞一髮，不是嗎？</p>
  <button class="vsgo wgo" data-act="stWin" style="${VQ(2114,1201,397,193)}"><span>下一關</span></button>
  </div>`;}
function storyOverlayHTML(){
  const w=G.winner===0,m=CHAR[story.fight],boss=m.id==='m_lord'; /* 用編號判斷：角色類別的文字在英文版會被翻譯 */
  const reveal=`<p class="reveal">${esc(m.name)}${TL('的習性：','\'s habit: ')}${esc(m.desc)}</p>`;
  if(!w)return `<div class="ovbox">${monsterArt(m.id,true)}<h2>戰鬥失敗</h2><p>${TL(`赤羽倒在了${esc(m.name)}面前。`,`Red Wing fell before the ${esc(m.name)}.`)}</p>${reveal}<div class="row" style="justify-content:center"><button class="pri" data-act="stRetry">再挑戰一次</button><button data-act="stHub">回到主畫面</button></div></div>`;
  const heal=Math.min(STORY_HP,G.P[0].hp+STORY_HEAL);
  if(boss)return clearHTML(m);
  if(!story.reward){story.reward=SKILLS.filter(k=>!story.owned.includes(k.id)).map(k=>k.id).sort(()=>Math.random()-.5).slice(0,3);saveStory();}
  return winHTML(m,heal);
}
window.__story=()=>story&&{id:lineOf(story.i).id,typing:stUI.typing!==null}; /* 測試用 */
function storyAct(a,d){
  if(a==='stNew'){story=newStory();stUI={typing:null,shown:0,auto:false,log:false,card:false,end:false,lastI:-1};saveStory();show('story');typeLine();return true;}
  if(a==='stCont'){story=loadStory();stUI={typing:null,shown:0,auto:false,log:false,card:false,end:false,lastI:-1};show('story');typeLine();return true;}
  if(a==='stTap'){if(!stUI.card&&!stUI.log)storyTap();return true;}
  if(a==='stAuto'){stUI.auto=!stUI.auto;renderStory();if(stUI.auto)autoNext();return true;}
  if(a==='stSkip'){storySkip();return true;}
  if(a==='stLog'){stUI.log=!stUI.log;renderStory();return true;}
  if(a==='stMenu'){stUI.menu=!stUI.menu;renderStory();return true;}
  if(a==='stNop')return true;
  if(a==='stMute'){MUSIC.toggle();renderStory();return true;}
  if(a==='stHub'){stUI.menu=false;clearInterval(stUI.typing);stUI.auto=false;stUI.end=false;G=null;renderOverlay();show('hub');return true;}
  if(a==='stFight'){startStoryBattle();return true;}
  if(a==='stRetry'&&G&&G.story){story.hp=story.hpBefore;G=null;renderOverlay();startStoryBattle();return true;}
  if(a==='stSel'){stUI.pick=d.k;renderOverlay();return true;}
  if(a==='stPick'&&G&&G.story){if(!d.k)return true;stUI.pick=null;story.owned.push(d.k);story.hp=Math.min(STORY_HP,G.P[0].hp+STORY_HEAL);story.reward=null;story.i++;saveStory();G=null;renderOverlay();show('story');typeLine();return true;}
  if(a==='stWin'&&G&&G.story){story.hp=G.P[0].hp;story.i++;saveStory();G=null;renderOverlay();show('story');typeLine();return true;}
  return false;
}
document.addEventListener('keydown',e=>{if($('#s-story:not(.hide)')&&(e.key===' '||e.key==='Enter')&&!stUI.card&&!stUI.log&&!stUI.end){e.preventDefault();storyTap();}});
