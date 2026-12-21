/* DICE FIGHT 舊模式（目前隱藏）：自由對戰的選角與牌組編輯、冒險模式、舊版戰鬥畫面。保留作為平衡測試與日後參考。 */
const STORE='dicefight.v5';
let saved={},old={};try{saved=JSON.parse(localStorage.getItem(STORE)||'{}')||{};old=JSON.parse(localStorage.getItem('dicefight.v4')||'{}')||{};}catch(e){}
const okDeck=d=>({...Object.fromEntries(CARDS.map(c=>[c.id,0])),...(d&&deckValid(d)?d:DEFAULT_DECK)});
/* 隊伍人數（2 或 3）、雙方隊伍（依上場順序）、每位角色各自的牌組 */
const teamSize=1; /* 每場戰鬥只帶一位角色 */
const setup=[0,1].map(i=>{const s=(saved.setup||[])[i]||{},o=(old.setup||[])[i]||{};
  let team=(s.team||[]).filter(c=>CHAR[c]);if(!team.length){const first=CHAR[o.char]?o.char:CHARS[i].id;team=[first,...CHARS.map(c=>c.id).filter(c=>c!==first)].slice(0,teamSize);}
  return{team:team.slice(0,teamSize),ai:i===1&&!!(s.ai??o.ai)};});
const decks=Object.fromEntries(CHARS.map(c=>[c.id,okDeck((saved.decks||{})[c.id])]));
const save=()=>{try{localStorage.setItem(STORE,JSON.stringify({teamSize,setup,decks}));}catch(e){}};
const teamsFull=()=>setup.every(s=>s.team.length===teamSize);
const usedChars=()=>[...new Set(setup.flatMap(s=>s.team))];

function fighter(color,flip){
  return `<svg class="ftr" viewBox="0 0 120 160" aria-hidden="true"><g ${flip?'transform="translate(120,0) scale(-1,1)"':''}>
  <ellipse cx="60" cy="153" rx="44" ry="6" fill="#0000004d"/>
  <g stroke="${color}" stroke-linecap="round" fill="none"><path d="M50 98 L36 146" stroke-width="14"/><path d="M68 98 L90 146" stroke-width="14"/>
  <path d="M46 58 L30 80 L48 88" stroke-width="11"/><path d="M72 56 L102 62" stroke-width="12"/></g>
  <path d="M40 50 Q58 40 78 50 L72 102 L44 102 Z" fill="${color}"/><path d="M58 48 L62 100" stroke="#fff" stroke-opacity=".35" stroke-width="3"/>
  <rect x="42" y="88" width="32" height="7" rx="2" fill="#141414"/>
  <circle cx="58" cy="30" r="16" fill="${color}"/><path d="M42 26 H75 L90 20" stroke="#fff" stroke-width="5" fill="none"/>
  <circle cx="106" cy="62" r="9" fill="${color}" stroke="#141414" stroke-width="2"/><path d="M34 146 H46 M84 146 H98" stroke="#141414" stroke-width="5"/></g></svg>`;
}
function dieHTML(v,big,roll){const P={1:[4],2:[0,8],3:[0,4,8],4:[0,2,6,8],5:[0,2,4,6,8],6:[0,2,3,5,6,8]}[v]||[];
  return `<div class="die${big?' big':''}${roll?' roll':''}" aria-label="${v} 點">${Array.from({length:9},(_,k)=>`<i class="${P.includes(k)?'on':''}"></i>`).join('')}</div>`;}
function sdieHTML(st,roll){return `<div class="sdie s-${st}${roll?' roll':''}" role="img" aria-label="出拳：${TYPES[st].name}"><span class="rps" aria-hidden="true">${ICON[st]}</span></div>`;}
let adv=null; /* {char, hp, layer, path:[], owned:[], uses:{}, sel:null, reward:null, status} */
const newRun=ch=>({char:ch,hp:ADV.HP,layer:0,path:[],owned:[],uses:{},sel:null,reward:null,status:'map'});
function renderAdv(){
  const box=$('#advBox');
  if(!adv||adv.status==='start'){const ch=(adv&&adv.char)||setup[0].team[0];
    box.innerHTML=`<div class="advintro"><p>帶一位異我出發，沿著路線打三場戰鬥，最後挑戰魔王。每場勝利後從 <b>3 個輔助技能中選 1 個</b>，並回復 ${ADV.HEAL_AFTER_WIN} HP；HP 會延續到下一場。怪物各有出拳習慣，看穿牠們就能贏。</p>
      <h3>選擇出戰的異我</h3><div class="cpick">${CHARS.map(c=>`<button data-act="advChar" data-c="${c.id}" aria-pressed="${c.id===ch}">${esc(c.name)}<small>${c.cls}・${esc(c.trait)}</small><small class="tdesc">${esc(c.desc)}</small></button>`).join('')}</div>
      <div class="row" style="justify-content:flex-end;margin-top:14px"><button class="pri" data-act="advStart" data-c="${ch}">出發</button></div></div>`;return;}
  const c=CHAR[adv.char];
  const X=[70,250,430,610],Y={0:[150],1:[70,230],2:[70,230],3:[150]};
  const nodes=[{id:'s',x:X[0],y:150,label:'起點',done:true}];
  ADV_MAP.forEach((layer,li)=>layer.forEach((n,k)=>{const y=layer.length===1?150:Y[li+1][k];
    const done=adv.path.includes(n.id),avail=li===adv.layer&&adv.status==='map',m=CHAR[n.m];
    nodes.push({id:n.id,x:X[li+1],y,label:m.name,tag:m.cls,done,avail,lock:li>adv.layer||(li<adv.layer&&!done),m:n.m});}));
  const last=adv.path.length?adv.path[adv.path.length-1]:'s',edges=[];
  const prev=li=>li===0?['s']:ADV_MAP[li-1].map(n=>n.id);
  ADV_MAP.forEach((layer,li)=>layer.forEach(n=>prev(li).forEach(f=>edges.push({f,t:n.id,on:(adv.path.includes(n.id)&&(f===('s')&&li===0||adv.path.includes(f)))||(li===adv.layer&&f===last)}))));
  const P=id=>nodes.find(n=>n.id===id);
  const svg=`<svg class="advmap" viewBox="0 0 680 300" role="img" aria-label="冒險路線圖">${edges.map(e=>`<line x1="${P(e.f).x}" y1="${P(e.f).y}" x2="${P(e.t).x}" y2="${P(e.t).y}" class="${e.on?'on':''}"/>`).join('')}
    ${nodes.map(n=>`<g class="node${n.done?' done':''}${n.avail?' avail':''}${n.lock?' lock':''}${adv.sel===n.id?' sel':''}" ${n.avail?`data-act="advSel" data-node="${n.id}" tabindex="0" role="button" aria-label="${esc(n.label)}"`:''}>
      <circle cx="${n.x}" cy="${n.y}" r="${n.tag==='魔王'?40:32}"/>${n.m?`<svg x="${n.x-24}" y="${n.y-32}" width="48" height="64" viewBox="0 0 120 160">${monsterArt(n.m).replace(/^<svg[^>]*>/,'').replace(/<\/svg>$/,'')}</svg>`:`<text x="${n.x}" y="${n.y+6}" class="st">出發</text>`}
      ${n.done&&n.m?`<text x="${n.x+24}" y="${n.y-22}" class="ck">✓</text>`:''}
      <text x="${n.x}" y="${n.y+(n.tag==='魔王'?58:50)}" class="lb">${esc(n.label)}${n.tag&&n.tag!=='怪物'?`（${n.tag}）`:''}</text></g>`).join('')}</svg>`;
  const sel=adv.sel&&ADV_MAP.flat().find(n=>n.id===adv.sel),sm=sel&&CHAR[sel.m];
  box.innerHTML=`<div class="advhead" style="--pc:var(--p1)"><div>${fighter(c.color,false)}</div><div><b>${esc(c.name)}</b>（${c.cls}・特性「${esc(c.trait)}」）<div class="hpbar" style="max-width:320px"><i style="width:${adv.hp/ADV.HP*100}%"></i></div><div>HP ${adv.hp} / ${ADV.HP}</div>
     <div class="skrow">${adv.owned.length?adv.owned.map(id=>`<span class="skchip" title="${esc(SKILL[id].desc)}">${esc(SKILL[id].name)}</span>`).join(''):'<span class="mute">尚未取得輔助技能</span>'}</div></div></div>
    <p class="mute" style="margin:8px 0">第 ${Math.min(adv.layer+1,3)} / 3 場${adv.layer<2?'：從亮起的節點中選一條路線':'：魔王戰'}。</p>
    ${svg}
    <div class="advinfo">${sm?`<div class="row" style="align-items:center;gap:14px">${monsterArt(sm.id,true)}<div><h3 style="margin:0">${esc(sm.name)}<small class="mute">（${sm.cls}・HP ${sm.hp}）</small></h3><p style="margin:4px 0">${esc(monTraitText(sm))}</p><button class="pri" data-act="advFight">進入戰鬥</button></div></div>`:'<p class="mute">點選路線上亮起的節點，查看怪物並進入戰鬥。</p>'}</div>
    <div class="row" style="justify-content:flex-end;margin-top:10px"><button data-act="advAbandon">放棄這輪冒險</button></div>`;
}
function startAdvBattle(){
  const node=ADV_MAP.flat().find(n=>n.id===adv.sel),m=CHAR[node.m];if(!node)return;
  CHAR.m_boss.as=adv.char;
  adv.node=node.id;
  G=newGame([{char:adv.char,deck:decks[adv.char],hp:adv.hp,max:ADV.HP,label:'你',passive:adv.owned.slice()},{char:m.id,deck:m.deck,hp:m.hp,ai:true,label:m.name}]);
  G.ai=true;G.adv=true;G.advNote=[];G.advNoteRound=0;seq=[];sel=null;choice=[null,null];chooser=null;handoff=false;draft={stance:null,sw:null};
  show('battle');proceed(G);
}
function advSkillHTML(){
  const R=G&&G.story?story:adv;if(!G||!G.adv||!R||!R.owned.length)return '';
  if(G.passRound!==G.round){G.passRound=G.round;G.passNote=[];const foe=G.P[1],own=R.owned;
    if(own.includes('peek')&&foe.hand.length){const c=foe.hand[Math.floor(Math.random()*foe.hand.length)];G.passNote.push(TL(`「洞悉」：${foe.label} 手上有「${CARD[c].name}」（${CARD[c].pts} 點，傷害 ${CARD[c].dmg}，減傷 ${CARD[c].block}）`,`Insight: ${foe.label} holds "${CARD[c].name}" (${CARD[c].pts} pts, DMG ${CARD[c].dmg}, Block ${CARD[c].block})`));}
    if(own.includes('predict')&&choice[1]){const no=['atk','grb','def'].filter(t=>t!==choice[1].stance);G.passNote.push(TL('「預判」：'+foe.label+' 本回合不會出 ','Foresight: '+foe.label+' won\'t throw ')+ICON[no[Math.floor(Math.random()*no.length)]]+TL('',' this round'));}}
  return `<div class="advsk"><b>輔助技能（持續生效）</b>${R.owned.map(id=>`<span class="skchip" title="${esc(SKILL[id].desc)}">${esc(SKILL[id].name)}</span>`).join('')}</div>${G.passNote.map(n=>`<p class="advnote">${esc(n)}</p>`).join('')}`;
}
function advOverlayHTML(){
  const w=G.winner===0,node=ADV_MAP.flat().find(n=>n.id===adv.node),m=CHAR[node.m],boss=node.m==='m_boss';
  const reveal=`<p class="reveal">${esc(m.name)}的習性：${esc(m.id==='m_boss'?monTraitText(m):m.desc)}</p>`;
  if(!w)return `<div class="ovbox">${monsterArt(m.id,true)}<h2>冒險失敗</h2><p>${esc(CHAR[adv.char].name)} 倒在了${esc(m.name)}面前（第 ${adv.layer+1} 場）。</p>${reveal}<div class="row" style="justify-content:center"><button class="pri" data-act="advRetry">再挑戰一次</button><button data-act="advHome">回到首頁</button></div></div>`;
  if(boss)return `<div class="ovbox">${fighter('#ffffff',false)}<h2>冒險通關！</h2><p>${esc(CHAR[adv.char].name)} 擊敗了崩壞的自己，剩餘 ${G.P[0].hp} HP，共取得 ${adv.owned.length} 個輔助技能。</p>${reveal}<div class="row" style="justify-content:center"><button class="pri" data-act="advRetry">再冒險一次</button><button data-act="advHome">回到首頁</button></div></div>`;
  if(!adv.reward){const pool=SKILLS.filter(k=>!adv.owned.includes(k.id)).map(k=>k.id).sort(()=>Math.random()-.5);adv.reward=pool.slice(0,3);}
  return `<div class="ovbox"><h2>勝利！</h2><p>擊敗${esc(m.name)}，HP 回復 ${ADV.HEAL_AFTER_WIN}（${G.P[0].hp} → ${Math.min(ADV.HP,G.P[0].hp+ADV.HEAL_AFTER_WIN)}）。</p>${reveal}<h3>選擇一個輔助技能</h3><div class="rewards">${adv.reward.map(id=>`<button data-act="advPick" data-k="${id}"><b>${esc(SKILL[id].name)}</b><span>${esc(SKILL[id].desc)}</span><small>被動・本關持續生效</small></button>`).join('')}</div></div>`;
}






$('#homeF1').innerHTML=fighter('#ffffff',false);$('#homeF2').innerHTML=fighter('#141414',true);
{const ty=t=>`<span class="ty t-${t}" role="img" aria-label="${TYPES[t].name}"><span class="rps" aria-hidden="true">${ICON[t]}</span></span>`;
 $('#cycle').innerHTML=`<span class="lb">姿態相剋</span>${ty('atk')}<span class="ar">克 →</span>${ty('grb')}<span class="ar">克 →</span>${ty('def')}<span class="ar">克 →</span>${ty('atk')}`;}

function renderChars(){
  $('#teamBar').innerHTML='';
  $('#charsBox').innerHTML=setup.map((s,i)=>{const c=charOf(s.team[0]);return `<div class="cside p${i+1}"><h3>玩家 ${i+1}${s.ai?'（電腦）':''}</h3>${i===1?`<div class="cpick" style="grid-template-columns:repeat(2,minmax(0,1fr));margin:0 0 8px">${[['0','真人操作'],['1','電腦 AI']].map(([v,t])=>`<button data-act="setAI" data-v="${v}" aria-pressed="${(s.ai?'1':'0')===v}">${t}</button>`).join('')}</div>`:''}${fighter(c.color==='#e02434'&&i===0||c.color==='#1f5fd6'&&i===1?'#ffffff':c.color,i===1)}
    <div class="cname-big">${esc(c.name)}</div><div style="text-align:center;font-weight:700">${c.cls}・HP ${CONFIG.HP}</div>
    <div class="trait"><b>特性「${esc(c.trait)}」</b>${esc(c.desc)}</div>
    <div class="cpick">${CHARS.map(ch=>`<button data-act="pickChar" data-p="${i}" data-c="${ch.id}" aria-pressed="${ch.id===c.id}">${esc(ch.name)}<small>${ch.cls}</small></button>`).join('')}</div></div>`;}).join('');
  const nb=$('#s-chars [data-to=deck]');nb.disabled=false;nb.title='';
}
function renderDeck(){
  const used=usedChars();if(!CHAR[deckTab])deckTab=used[0];
  $('#deckTabs').innerHTML=CHARS.map(c=>{const v=deckValid(decks[c.id]);return `<button data-act="deckTab" data-p="${c.id}" aria-pressed="${deckTab===c.id}">${esc(c.name)} 牌組 ${v?'✓':'（未完成）'}${used.includes(c.id)?'':'<small class="mute">（未上場）</small>'}</button>`;}).join('');
  const d=decks[deckTab],n=deckCount(d),v=deckValid(d);
  const byPts=p=>CARDS.filter(c=>c.pts===p).reduce((s,c)=>s+d[c.id],0);
  $('#deckHead').innerHTML=`<div><div class="count ${v?'ok':'bad'}">${n} / ${CONFIG.DECK_SIZE}</div><div class="mute">${esc(CHAR[deckTab].name)} 專屬牌組（雙方使用同一角色時共用）・1 點 ${byPts(1)}・2 點 ${byPts(2)}・3 點 ${byPts(3)}　｜　同名卡上限 ${CONFIG.MAX_COPIES} 張</div></div>
   <div class="row">${v?'<span class="ok"><b>牌組完成</b></span>':`<span class="bad"><b>${n<CONFIG.DECK_SIZE?'還差 '+(CONFIG.DECK_SIZE-n)+' 張':'多了 '+(n-CONFIG.DECK_SIZE)+' 張'}</b></span>`}<button data-act="deckReset">恢復預設牌組</button></div>`;
  $('#deckGrid').innerHTML=CARDS.map(c=>`<div class="card k${c.pts}">${CardView.text(c.id,`<div class="qty"><button data-act="qty" data-id="${c.id}" data-d="-1" ${d[c.id]<=0?'disabled':''} aria-label="減少">−</button><output>${d[c.id]}</output><button data-act="qty" data-id="${c.id}" data-d="1" ${d[c.id]>=CONFIG.MAX_COPIES||n>=CONFIG.DECK_SIZE?'disabled':''} aria-label="增加">+</button></div>`)}</div>`).join('');
  const ok=teamsFull()&&used.every(c=>deckValid(decks[c]));$('#startBtn').disabled=!ok;$('#startBtn').title=ok?'':'上場角色的牌組都必須剛好 30 張才能開始';
}

/* ---------- battle render ---------- */
const PH_LABEL={CHOOSE:'選拳',ROLL:'擲骰',ROLLED:'擲骰',PLAY:'出牌',BLOCK:'減傷',RESOLVE:'結算',ROUND_END:'回合結束',GAME_OVER:'遊戲結束',ROUND_START:'回合開始'};
function renderHud(){
  $('#hud').innerHTML=G.P.map((p,i)=>{const c=charOf(p.char);return `<div class="pl${i?' r':''}" style="--pc:var(--p${i+1})">${isMon(c)?monsterArt(c.id,i===1):c.img?`<img class="ftr pimg" src="${c.img}" alt="">`:fighter(c.color,i===1)}<div style="flex:1"><div class="row" style="justify-content:space-between;${i?'flex-direction:row-reverse':''}"><span class="pname" title="特性「${esc(c.trait)}」：${esc(c.desc)}">${p.label===c.name?esc(c.name):`${p.label}｜${esc(c.name)}`}<span class="cls">${c.cls}・${esc(c.trait)}</span></span><span class="hpn">${p.hp}</span></div>
    <div class="hpbar"><i style="width:${p.hp/p.maxHp*100}%"></i></div><div class="tline"><b>${isMon(c)?'習性':'特性'}「${esc(c.trait)}」</b>${esc(isMon(c)?monTraitText(c):c.desc)}</div><div class="pilecount">牌庫 ${p.drawPile.length}・手牌 ${p.hand.length}・棄牌 ${p.discard.length}</div>${p.team.length>1?`<div class="bench">${p.team.map((m,k)=>`<span class="bm${k===p.active?' on':''}${m.hp<=0?' ko':''}" style="--cc:${CHAR[m.char].color}">${esc(CHAR[m.char].name)} ${m.hp<=0?'倒下':m.hp}${k===p.active?'・上場中':''}</span>`).join('')}</div>`:''}</div></div>`;}).join(`<div class="round">R${G.round}<small>${PH_LABEL[G.phase]||''}</small></div>`);
}
function playedHTML(ids,trig){return `<div class="played">${ids.map((id,k)=>`<div class="pc k${CARD[id].pts}${trig&&trig[k]?' asc':''}"><b>${CARD[id].pts}</b>${esc(CARD[id].name)}${trig&&trig[k]?'<small>升冪</small>':''}</div>`).join('<span class="arr">→</span>')}</div>`;}
function sideHTML(i){
  const r=G.rep;let h='';
  if(!r||!r.roll)return G.phase==='CHOOSE'?`<div class="slot">${G.P[i].ai||choice[i]?'已選好，等待揭曉':'選擇中…'}</div>`:`<div class="slot">等待選拳</div>`;
  const q=r.roll[i],roll=rolling==='roll';
  h+=`<div class="dicepair">${sdieHTML(q.stance,false)}${dieHTML(q.die||q.point,true,roll)}</div>`;
  if(!roll){
    h+=`<div class="mute" style="font-size:13px;text-align:center">點數 ${q.mod?`${q.die} ${q.mod>0?'+':'−'} ${Math.abs(q.mod)} = ${q.point}`:q.point}${r.rinBonus&&r.winner===i?`・預算 ${q.budget}（連擊 +${CONFIG.RIN_BUDGET_BONUS}）`:''}${r.reason==='point'&&G.P[i].tr==='arashi'?`・比點數 ${r.tie[i]}（洞察 +${CONFIG.ARASHI_TIE_BONUS}）`:''}</div>`;
    if(r.reason){const w=r.winner===i,l=r.winner===1-i;h+=`<div class="verdict ${w?'up':l?'down':''}">${r.reason==='tie'?'平手':w?(r.reason==='stance'?'克制・進攻方':'點數勝・進攻方'):(r.reason==='stance'?'被克制・防守方':'點數輸・防守方')}</div>`;}
    if(r.play&&r.winner===i&&!r.revealed&&G.phase==='BLOCK')h+=`<div class="fxbox next" style="text-align:center"><b>出牌</b><div class="mute">已蓋牌，結算時揭露</div></div>`;
    if(r.revealed&&r.play&&r.winner===i&&r.play.ids.length)h+=`<div class="fxbox next" style="text-align:center"><b>出牌</b>${playedHTML(r.play.ids,r.play.trig)}<div>傷害 ${r.play.dmg}${r.play.active?'・升冪成立':''}</div></div>`;
    {const nx=G.P[i].next;if(r.revealed&&(nx.point||nx.blockMinus))h+=`<div class="fxbox next" style="text-align:center"><b>下回合影響</b><div>${[nx.point?`點數骰 ${nx.point>0?'+':'−'}${Math.abs(nx.point)}`:'',nx.blockMinus?`減傷合計 −${nx.blockMinus}`:''].filter(Boolean).join('・')}</div></div>`;}
    if(r.revealed&&r.block&&r.winner===1-i)h+=`<div class="fxbox next" style="text-align:center"><b>減傷</b>${playedHTML(r.block.ids)}<div>減傷 ${r.block.value}</div></div>`;
  }
  return h;
}
function linesHTML(r){return `<div class="calc" style="font-size:14px">${r.lines.map(l=>`<p style="margin:2px 0">${esc(l)}</p>`).join('')}</div>`;}
function centerHTML(){return tutorHTML()+centerCore();}
function centerCore(){
  const r=G.rep,ph=G.phase;
  if(rolling)return `<div class="msg">擲骰中…</div>`;
  if(ph==='CHOOSE'){
    if(handoff)return `<div class="msg">換 ${G.P[chooser].label} 選拳</div><p>請把裝置交給 ${G.P[chooser].label}，${G.P[1-chooser].label} 不要偷看。</p><button class="pri" data-act="handoffGo">我是 ${G.P[chooser].label}，開始選擇</button>`;
    if(chooser==null)return `<div class="msg">第 ${G.round} 回合</div><p class="mute">揭曉中…</p>`;
    const P=G.P[chooser],ko=P.hp<=0,bench=P.team.map((m,k)=>k).filter(k=>canSwitchTo(P,k));
    return `<div class="msg">第 ${G.round} 回合・${P.label} 出拳</div>
      ${ko?`<p><b>${esc(CHAR[P.char].name)} 已倒下</b>，請先派出下一位（不算換人，可以正常出牌）。</p>`:''}
      <div class="rpsrow">${['atk','grb','def'].map(t=>`<button class="rpsbtn" data-act="pickStance" data-s="${t}" aria-pressed="${draft.stance===t}" aria-label="${TYPES[t].name}"><span class="rps">${ICON[t]}</span></button>`).join('')}</div>
      <p class="mute" style="font-size:13px;margin:4px 0">✌️ 克 ✋，✋ 克 ✊，✊ 克 ✌️。雙方暗中選好後一起揭曉，再擲點數骰。</p>
      ${bench.length?`<div class="swrow"><b>${ko?'派出':'換人'}</b>${ko?'':`<button data-act="pickSw" data-k="" aria-pressed="${draft.sw==null}">不換人</button>`}${bench.map(k=>`<button data-act="pickSw" data-k="${k}" aria-pressed="${draft.sw===k}">${esc(CHAR[P.team[k].char].name)}（HP ${P.team[k].hp}）</button>`).join('')}</div>${!ko&&draft.sw!=null?'<p class="warn" style="margin:4px 0">換人的這回合不能出牌（輸了仍可以減傷）。</p>':''}`:''}
      ${advSkillHTML()}
      <button class="pri" data-act="confirmChoice" ${draft.stance&&(!ko||draft.sw!=null)?'':'disabled'}>確定出拳</button>`;}
  if(ph==='ROLLED')return `<div class="msg">第 ${G.round} 回合</div><p class="mute">揭曉出拳，擲點數骰…</p>`;
  if(ph==='PLAY'){const W=G.P[r.winner];return `<div class="msg">${W.label} 是進攻方！</div>${linesHTML(r)}<p>${W.ai?'電腦出牌中…':`點數預算 <b>${r.roll[r.winner].budget}</b>：從下方手牌依序點選要打出的卡。出牌順序中連續的 1→2、2→3 或 1→2→3 會觸發升冪技能（例如 1→1→2，後面的 1→2 觸發）。出的牌先蓋著，和對手的減傷牌一起揭露。`}</p>`;}
  if(ph==='BLOCK'){const L=G.P[1-r.winner];return `<div class="msg">${L.label} 是防守方：減傷</div>${linesHTML(r)}<p>${L.ai?'電腦選擇中…':`${G.P[r.winner].label} 已蓋牌（點數預算 ${r.roll[r.winner].budget}）。在看不到攻擊牌的情況下選擇減傷：出 1 張，或依升冪順序 1→2、2→3、1→2→3 出多張（點數合計 ≤ ${r.roll[L.idx].budget}，減傷累加），或不減傷。雙方的牌會在結算時一起揭露。`}</p>`;}
  if(ph==='RESOLVE')return `<div class="msg">結算中…</div>`;
  if(ph==='ROUND_END'||ph==='GAME_OVER'){const dm=r.damage||[0,0];
    return `<div class="msg">${r.winner==null?'平手，雙方都沒有出牌':G.P[r.winner].label+' 是本回合的進攻方'}</div><div class="row" style="justify-content:center;gap:24px">${[0,1].map(i=>`<div><div class="mute" style="font-size:13px">${G.P[i].label} 受到</div><div class="dmg" style="color:var(--p${i+1})">${dm[i]}</div></div>`).join('')}</div>${linesHTML(r)}
      <div class="nextbar"><i style="animation-duration:${ph==='ROUND_END'?CONFIG.NEXT_ROUND_MS:CONFIG.GAME_OVER_MS}ms"></i></div>${ph==='ROUND_END'?`<button class="pri" data-act="next">繼續下一回合</button><p class="mute" style="margin:0;font-size:14px">${CONFIG.NEXT_ROUND_MS/1000} 秒後自動進入下一回合</p>`:'<p class="mute" style="margin:0;font-size:14px">即將顯示勝負結果…</p>'}`;}
  return '';
}
function renderHand(){
  const ph=G.phase,r=G.rep;
  if(ph==='PLAY'&&!G.P[r.winner].ai){const w=r.winner,p=G.P[w],ev=evalPlay(G,w,seq);
    $('#hand').innerHTML=`<div class="handinfo"><b>${p.label} 出牌（手牌 ${p.hand.length}）</b>
      <div class="budget ${ev.ok?'':'over'}">點數 <b>${ev.spent}</b> / ${ev.budget}${ev.budget>ev.base?`（含加點數 +${ev.budget-ev.base}）`:''}</div>
      <div class="row"><button data-act="clearSeq" ${seq.length?'':'disabled'}>清除</button><button data-act="playNone">不出牌</button><button class="pri" data-act="playSeq" ${seq.length&&ev.ok?'':'disabled'}>出牌${seq.length?`（傷害 ${ev.dmg}）`:''}</button></div></div>
      <div class="seqbar">${seq.length?playedHTML(ev.ids,ev.trig):'<span class="mute">依序點選手牌加入出牌順序，再點一次可取消</span>'}${ev.active?`<span class="ascok">升冪 ${runText(ev)} 成立${ev.draws?`・抽 ${ev.draws} 張`:''}</span>`:''}${!ev.ok?`<span class="warn">${esc(ev.reason)}</span>`:''}</div>
      <div class="handcards">${p.hand.map((id,h)=>{const k=seq.indexOf(h);return `<button class="card k${CARD[id].pts}" data-act="seq" data-h="${h}" aria-pressed="${k>=0}">${k>=0?`<span class="ord">${k+1}</span>`:''}${CardView.text(id)}</button>`;}).join('')}</div>`;return;}
  if(ph==='BLOCK'&&!G.P[1-r.winner].ai){const l=1-r.winner,p=G.P[l],ev=evalBlock(G,l,seq);
    $('#hand').innerHTML=`<div class="handinfo"><b>${p.label} 減傷（手牌 ${p.hand.length}）</b>
      <div class="budget ${ev.ok?'':'over'}">點數 <b>${ev.spent}</b> / ${ev.budget}</div>
      <div class="row"><button data-act="clearSeq" ${seq.length?'':'disabled'}>清除</button><button data-act="blockNone">不減傷</button><button class="pri" data-act="block" ${seq.length&&ev.ok?'':'disabled'}>減傷${seq.length&&ev.ok?`（${ev.block}）`:''}</button></div></div>
      <div class="seqbar">${seq.length?playedHTML(ev.ids):'<span class="mute">可出 1 張，或依升冪順序 1→2、2→3、1→2→3 出多張，減傷會累加（不觸發升冪技能）</span>'}${seq.length&&ev.ok?`<span class="ascok">減傷合計 ${ev.block}${p.tr==='gou'?`（含鐵壁 +${CONFIG.GOU_BLOCK_BONUS}）`:''}</span>`:''}${!ev.ok?`<span class="warn">${esc(ev.reason)}</span>`:''}</div>
      <div class="handcards">${p.hand.map((id,h)=>{const k=seq.indexOf(h);return `<button class="card k${CARD[id].pts}" data-act="bseq" data-h="${h}" aria-pressed="${k>=0}" ${CARD[id].pts<=ev.budget?'':'disabled style="opacity:.35"'}>${k>=0?`<span class="ord">${k+1}</span>`:''}${CardView.text(id)}</button>`;}).join('')}</div>`;return;}
  if(ph==='CHOOSE'&&chooser!=null&&!handoff){const P=G.P[chooser],k=draft.sw!=null?draft.sw:P.active,m=P.team[k];
    $('#hand').innerHTML=`<div class="handinfo"><b>${P.label}・${esc(CHAR[m.char].name)} 的手牌（${m.hand.length}）</b><span class="mute">選拳時可以參考手牌，例如手上有抱摔就適合出 ✋。</span></div><div class="handcards">${m.hand.map(id=>`<div class="card k${CARD[id].pts}">${CardView.text(id)}</div>`).join('')}</div>`;return;}
  $('#hand').innerHTML=`<div class="handinfo"><b>手牌</b><span class="mute">${G.ai?`你的手牌 ${G.P[0].hand.length} 張，成為進攻方或防守方時會顯示。`:'進攻方或防守方的玩家，手牌會在這裡顯示。'}</span></div>`;
}
function roundHTML(e,labels,open){
  const st=i=>`<span class="lgside p${i+1}"><b>${esc(labels[i])}</b> 攻擊 ${e.atk?e.atk[i]:0}／減傷 ${e.blk?e.blk[i]:0}／受到 <b class="hit">${e.dmg?e.dmg[i]:0}</b></span>`;
  return `<details class="lg"${open?' open':''}><summary><span class="lgr">R${e.round}</span>${st(0)}${st(1)}</summary><div class="lgbody"><div class="mute">${e.roll.map(q=>TYPES[q.stance].label+' '+q.point).join(' vs ')}・${e.team?e.team.map(t=>t.map(m=>`${CHAR[m.char].name} ${m.hp}`).join('、')).join(' ｜ '):'HP '+e.hp.join(' : ')}</div>${e.lines.map(l=>`<p>${esc(l)}</p>`).join('')}</div></details>`;
}
function renderLog(){
  const notes=G.log.filter(e=>typeof e==='string');G.log=G.log.filter(e=>typeof e==='object');
  G.notes=(G.notes||[]).concat(notes).slice(-3);
  const labels=G.P.map(p=>p.label);
  $('#log').innerHTML=G.notes.map(n=>`<p class="mute" style="margin:0 0 6px">${esc(n)}</p>`).join('')+(G.log.map(e=>roundHTML(e,labels,false)).join('')||'<p class="mute">尚無紀錄。</p>');
}
function renderHist(){
  const h=loadHist();
  $('#histList').innerHTML=h.length?h.map((m,k)=>{const d=new Date(m.at),labels=m.P.map(p=>`${p.label}・${(p.team||[{char:p.char}]).map(t=>charOf(t.char).name).join('＋')}`);
    const res=m.winner==null?'平手':`${esc(labels[m.winner])} 勝`;
    return `<details class="hmatch"><summary><b>${d.toLocaleDateString('zh-TW')} ${d.toLocaleTimeString('zh-TW',{hour:'2-digit',minute:'2-digit'})}</b><span>${esc(labels[0])} vs ${esc(labels[1])}</span><span class="hres">${res}・${m.rounds} 回合・剩餘 HP ${m.P.map(p=>(p.team||[p]).reduce((a,t)=>a+t.hp,0)).join(' : ')}</span></summary><div class="hrounds">${m.log.map(e=>roundHTML(e,m.P.map(p=>p.label),false)).join('')}</div></details>`;}).join(''):'<p class="mute">還沒有對戰紀錄。打完一場對戰後，會自動記錄在這裡（最多保留 20 場）。</p>';
  $('#histClear').disabled=!h.length;
}
function renderRpsHist(){
  const rs=G.log.filter(e=>typeof e==='object'&&e.roll).slice().reverse();
  const why={stance:'克制',point:'比點',tie:'平手'};
  $('#rpsHist').innerHTML=`<div class="lb"><span></span><span style="color:var(--p1)">${esc(G.P[0].label)}</span><span style="color:var(--p2)">${esc(G.P[1].label)}</span><span></span></div>`+
    (rs.length?rs.map((e,k)=>`<div class="rc${k===rs.length-1?' cur':''}" title="第 ${e.round} 回合：${why[e.reason]||''}"><b>R${e.round}</b>${[0,1].map(i=>`<i class="${e.winner===i?'w':''}" aria-label="${esc(G.P[i].label)} 出${TYPES[e.roll[i].stance].name}${e.winner===i?'，進攻方':e.winner===1-i?'，防守方':''}">${ICON[e.roll[i].stance]}</i>`).join('')}<small>${why[e.reason]||''}</small></div>`).join(''):'<span class="none">猜拳歷程：每回合雙方出的拳會記在這裡，黃底是進攻方，另一方是防守方。</span>');
  const h=$('#rpsHist');h.scrollLeft=h.scrollWidth;
}
function renderBattle(){if(!G)return;renderHud();renderRpsHist();$('#arena').innerHTML=`<div class="side">${sideHTML(0)}</div><div class="center">${centerHTML()}</div><div class="side">${sideHTML(1)}</div>`;renderHand();renderLog();renderOverlay();$('#devQ').textContent=DICE.queue.length?`待用：${DICE.queue.join(',')}`:'目前為隨機';}

function animate(done){
  const reduce=FAST||matchMedia('(prefers-reduced-motion: reduce)').matches;if(reduce){renderBattle();done&&done();return;}
  rolling='roll';renderBattle();
  const st=['atk','grb','def'];
  const t=setInterval(()=>{document.querySelectorAll('.die.roll').forEach(d=>{d.outerHTML=dieHTML(1+Math.floor(Math.random()*6),true,true);});
},90);
  setTimeout(()=>{clearInterval(t);rolling=false;renderBattle();done&&done();},750);
}
/* 依階段自動推進；需要真人操作時停下來 */
function proceed(g){
  if(G!==g){auto=false;return;}
  const wait=(ms,f)=>setTimeout(()=>{if(G!==g){auto=false;return;}f();},FAST?0:ms);
  const r=g.rep;
  if(g.phase==='CHOOSE'){
    if(chooser==null&&!handoff&&choice.every(c=>c==null)){choice=g.P.map((p,i)=>p.ai?aiChoose(g,i):null);draft={stance:null,sw:null};chooser=choice.findIndex(c=>c==null);if(chooser<0)chooser=null;handoff=chooser===1&&!g.ai;}
    if(chooser!=null){auto=false;renderBattle();return;}
    auto=true;const ch=choice;choice=[null,null];if(!stepChoose(g,ch)){auto=false;return;}
    animate(()=>wait(400,()=>{stepMatchup(g);if(g.phase==='PLAY'&&!g.P[g.rep.winner].ai){proceed(g);return;}renderBattle();wait(900,()=>proceed(g));}));return;}
  if(g.phase==='PLAY'){seq=[];if(g.P[r.winner].ai){auto=true;renderBattle();wait(1100,()=>{stepPlay(g,aiPlayChoice(g,r.winner));proceed(g);});}else{auto=false;renderBattle();}return;}
  if(g.phase==='BLOCK'){sel=null;seq=[];const l=1-r.winner;if(g.P[l].ai){auto=true;renderBattle();wait(1000,()=>{stepBlock(g,aiBlockChoice(g,l));proceed(g);});}else{auto=false;renderBattle();}return;}
  if(g.phase==='RESOLVE'){auto=true;stepResolve(g);proceed(g);return;}
  if(g.phase==='ROUND_END'){auto=false;renderBattle();const rd=g.round;setTimeout(()=>{if(G===g&&g.round===rd)advance();},CONFIG.NEXT_ROUND_MS);return;}
  if(g.phase==='GAME_OVER'){auto=true;saveMatch(g);renderBattle();wait(CONFIG.GAME_OVER_MS,()=>{auto=false;g.showOver=true;renderBattle();});return;}
}
function advance(){if(!G||G.phase!=='ROUND_END')return;if(nextRound(G)){window.scrollTo(0,0);proceed(G);}}
