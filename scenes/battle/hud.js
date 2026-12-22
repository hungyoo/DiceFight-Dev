/* DICE FIGHT 戰鬥場景：戰鬥介面：上方血條與猜拳結果、觀察技能、按鈕、中央說明、提示與說明列 */
function fxRole(i){const r=G.rep;if(!r||r.winner==null||F.anim==='throw'||G.phase==='CHOOSE')return '';
  const fresh=F.roleRound!==G.round;return r.winner===i?`<span class="frole atk${fresh?' new':''}">攻擊</span>`:`<span class="frole def${fresh?' new':''}">防守</span>`;}
/* 回合數下方顯示本回合雙方姿態（揭曉後才顯示） */
function fxStanceHTML(){return '';const r=G.rep;if(!r||!r.roll||G.phase==='CHOOSE'||F.anim==='throw'||F.anim==='rr1'||F.anim==='rr2'||r.winner===undefined)return '';
  const c=i=>`<i class="${r.winner===i?'w':''}" title="${esc(G.P[i].label)}：${TYPES[r.roll[i].stance].name}">${ICON[r.roll[i].stance]}</i>`;
  const d=i=>`<b class="fdie s" title="點數骰">${r.roll[i].point}</b>`;
  const side=(i,inner)=>`<div class="fsd">${fxRole(i)||'<span class="frole none"></span>'}<div class="fsr">${inner}</div></div>`;
  /* 只在本回合第一次出現時播放進場動畫，之後重繪（點卡片等）不再重播 */
  const fresh=F.stanceRound!==G.round;F.stanceRound=G.round;
  return `<div class="fstance${fresh?' new':''}" aria-label="本回合姿態與點數">${side(0,c(0)+d(0))}<span class="fvs2">VS</span>${side(1,d(1)+c(1))}</div>`;}
/* ====== 戰鬥介面（使用者繪製的素材，設計稿 2561×1440，依比例放進 844×475 的畫面） ====== */
const SK=844/2561,UIB='art/UI/Battle/Battle_';
const Q=(x,y,w,h)=>`left:${(x*SK).toFixed(1)}px;top:${(y*SK).toFixed(1)}px;width:${(w*SK).toFixed(1)}px;height:${(h*SK).toFixed(1)}px`;
/* 猜拳結果演出：骰子在中間轉 → 猜拳卡翻開，骰子換成擲骰結果 → 猜拳卡與點數往上淡出，上方猜拳結果與點數由下往上淡入 → Attack／Defend 原地翻牌 */
/* 骰子圖：擲骰連續圖 Battle_Dice_Roll（6 格橫排）與點數面 Battle_Dice_1~6 */
const DIE_FACE=n=>`background-image:url('${UIB}Dice_${n}.webp')`;
[UIB+'Dice_Roll.webp',...[1,2,3,4,5,6].map(n=>`${UIB}Dice_${n}.webp`)].forEach(u=>{const im=new Image();im.src=u;});
const TAG_FLIP=450,GO_MS=400,GO_OUT=300,GO_DELAY=600;
const RPS_IMG={atk:'Scissors',grb:'Paper',def:'Rock'};
const two=n=>String(n).padStart(2,'0');
function fxTop(){const p=G.P[0],m=G.P[1],mc=CHAR[m.char],R=story,r=G.rep;
  const hp=(P,i,box)=>`<div class="skhp${i?' r':''}" style="${box}"><i style="width:${Math.max(0,P.hp/P.maxHp*100)}%"></i><b>${P.hp}/${P.maxHp}</b></div>`;
  const pop=i=>{const d=r&&r.damage&&(G.phase==='ROUND_END'||G.phase==='GAME_OVER')?r.damage[i]:0;return d?`<span class="fpop${i?' r':''}">-${d}</span>`:'';};
  const known=r&&r.roll&&G.phase!=='CHOOSE'&&!['throw','rr1','rr2','result'].includes(F.anim)&&r.winner!==undefined;
  const fresh=known&&F.stanceRound!==G.round;if(known)F.stanceRound=G.round;
  const ico=(i,box)=>known?`<img class="skico${fresh?' new':''}" src="${UIB}Stance_${RPS_IMG[r.roll[i].stance]}.webp" alt="${TYPES[r.roll[i].stance].name}" style="${box}">`:'';
  const tag=(i,box)=>known&&r.winner!=null?`<img class="sktag${fresh?' new':''}" src="${UIB}Tag_${r.winner===i?'Attack':'Defend'}.webp" alt="${r.winner===i?'攻擊':'防守'}" style="${box};--td:250ms">`:'';
  const g=F.obsG/OBS_MAX,full=F.obsG>=OBS_MAX&&!heroActive(G),canObs=heroCanUse(G);
  /* GO 標籤：關卡開始（上方底板降下後）與計量表回滿時，以六角形右側尖角為圓心由下往上旋轉出現；用掉時反方向轉回去 */
  if(full&&!F.goOn){F.goOn=true;F.goT=F.intro?F.intro+GO_DELAY:performance.now();}
  if(!full&&F.goOn){F.goOn=false;F.goHT=performance.now();}/* 用掉時反方向轉回去收起 */
  const goE=performance.now()-(F.goT||0),goHE=performance.now()-(F.goHT||-1e9);
  const goPop=FAST?'" style="':full&&goE<GO_MS+80?` pop" style="animation-delay:${Math.round(-goE)}ms;`:!full&&goHE<GO_OUT+80?` back" style="animation-delay:${Math.round(-goHE)}ms;`:'" style="';
  return `<div class="sk">
    <div class="skpor" style="${Q(31,34,225,196)}"><img src="${RW_HEAD}" alt="赤羽"></div>
    <div class="skpor r" style="${Q(2312,52,226,196)}">${monsterArt(m.char,false)}</div>
    ${hp(p,0,Q(267,126,705,56))}${hp(m,1,Q(1575,126,725,56))}
    <div class="skgauge" style="${Q(590,211,416,12)}"><i style="width:${(1-g)*100}%"></i></div>
    <img class="skimg" src="${UIB}Frame_Top.webp" alt="" style="${Q(0,0,2561,276)}">
    <div class="skname" style="${Q(272,44,460,66)}">赤羽</div><div class="skname r" style="${Q(1835,44,460,66)}">${esc(mc.name)}</div>
    <span class="sknum" title="基礎攻擊" style="${Q(812,40,72,60)}">${two(baseAtk(p))}</span><span class="sknum" title="基礎防禦" style="${Q(916,40,72,60)}">${two(baseDef(p))}</span>
    <span class="sknum" title="基礎攻擊" style="${Q(1648,42,72,60)}">${two(baseAtk(m))}</span><span class="sknum" title="基礎防禦" style="${Q(1753,42,72,60)}">${two(baseDef(m))}</span>
    <button class="sktrait${F.tip==='me'?' on':''}" data-act="fxTip" data-k="me" style="${Q(262,208,190,54)}">豪腕</button>
    <button class="sktrait r${F.tip==='mon'?' on':''}" data-act="fxTip" data-k="mon" style="${Q(2130,210,165,54)}">${esc(mc.trait)}</button>
    ${R?R.owned.map((k,j)=>`<button class="skstage${F.tip===k?' on':''}" data-act="fxTip" data-k="${k}" style="${Q(0,282+j*74,265,81)}">${esc(SKILL[k].name)}</button>`).join(''):''}
    <button class="fobs skobs${full?' full':''}${heroActive(G)?' on':''}" data-act="fxObs" ${canObs||heroActive(G)?'':'aria-disabled="true"'} aria-label="主角技能：${HERO.name}（點一下看說明）" style="${Q(450,195,181,129)}"><span>${HERO.icon}</span></button>
    <img class="skgo${full?' show':''}${goPop}${Q(610,192,401,113)}" src="${UIB}Skill_Go.webp" alt="" data-act="fxObs">
    <div class="skround" style="${Q(1196,44,170,80)}"><small>ROUND</small><b>${G.round}</b></div>
    ${ico(0,Q(1038,43,169,169))}${ico(1,Q(1350,39,169,169))}
    <img class="skimg" src="${UIB}Stance_Bracket.webp" alt="" style="${Q(1199,128,77,77)};z-index:3"><img class="skimg" src="${UIB}Stance_Bracket.webp" alt="" style="${Q(1283,132,77,77)};z-index:3">
    <b class="skdie${fresh?' new':''}" style="${Q(1199,122,66,77)}">${known?r.roll[0].die:'?'}</b><b class="skdie${fresh?' new':''}" style="${Q(1283,126,66,77)}">${known?r.roll[1].die:'?'}</b>
    ${tag(0,(w=>Q(1287-w,211,w,81))(r&&r.winner===0?265:283))}${tag(1,Q(1281,210,r&&r.winner===1?265:283,81))}
    ${pop(0)}${pop(1)}</div>${fxHsk()}${fxTipHTML()}`;}/* 說明框放在 .sk 外面，才能蓋過手牌與所有畫面元素 */
document.addEventListener('click',e=>{if(F.tip&&!e.target.closest('[data-act]')&&e.target.closest('#fightStage')){F.tip=null;renderFight();}});
/* 主角技能框只在第一次出現時播放彈出動畫；之後點猜拳卡等重畫時不再重播（避免抖動） */
function fxHsk(){const info=fxHeroInfoHTML(),obs=info?'':fxObsHTML(),key=info?'info':obs?'obs'+G.round:null;
  const pop=key&&key!==F.hskLast;F.hskLast=key;const h=info||obs;return pop?h.replace('class="ftip obs hsk','class="ftip obs hsk pop'):h;}
/* 主角技能：點一下顯示名稱、概述與「發動」按鈕 */
function fxHeroInfoHTML(){if(F.tip!=='hero')return '';const can=heroCanUse(G),act=heroActive(G);
  const why=act?`發動中，還剩 ${heroLeft(G)} 回合`:F.obsG<OBS_MAX?`計量表回復中（${F.obsG}/${OBS_MAX}）`:can?'':`${HERO.use.map(u=>HERO_USE_TEXT[u]).join('、')}才能發動`;
  return `<div class="ftip obs hsk" role="dialog" aria-label="主角技能說明"><b>${esc(HERO.name)}</b><p>${esc(HERO.summary)}</p>
    <div class="hfoot"><small>${esc(why)}</small><button class="hcast" data-act="fxHeroCast" ${can?'':'disabled'}>發動</button></div></div>`;}
/* 觀察發動中：每回合猜拳階段顯示對手這回合會出的拳，右下角是剩餘回合；點一下收起 */
function fxObsHTML(){if(F.tip==='hero'||!heroActive(G)||G.phase!=='CHOOSE'||F.anim||F.obsHide===G.round||!F.aiPick)return '';
  const s=F.aiPick.stance;
  return `<div class="ftip obs hsk" role="status" data-act="fxObsX"><b>${esc(HERO.name)}</b><p>這回合牠會出「${TYPES[s].name}」 <span class="obsfist">${ICON[s]}</span></p>
    <div class="hfoot"><small></small><span class="hleft">剩 ${heroLeft(G)} 回合</span></div></div>`;}
/* 被動技能說明：點特性或輔助技能標籤後，在標籤旁邊顯示說明，再點一次或點空白處收起 */
function fxTipHTML(){const k=F.tip;if(!k||k==='hero')return '';
  const mc=CHAR[G.P[1].char],R=story,j=R?R.owned.indexOf(k):-1;
  if(k!=='me'&&k!=='mon'&&!SKILL[k])return '';
  const [t,d]=k==='me'?['特性「豪腕」',CHAR.akabane.desc]:k==='mon'?[`特性「${mc.trait}」`,monTraitText(mc)]:[`輔助技能「${SKILL[k].name}」`,SKILL[k].desc+'（本關持續生效）'];
  const pos=k==='me'?`left:${(262*SK).toFixed(1)}px;top:${(272*SK).toFixed(1)}px`:k==='mon'?`right:${((2561-2295)*SK).toFixed(1)}px;top:${(274*SK).toFixed(1)}px`:`left:${(275*SK).toFixed(1)}px;top:${((282+Math.max(0,j)*74)*SK).toFixed(1)}px`;
  return `<div class="ftip sktip" role="tooltip" style="${pos}"><b>${esc(t)}</b>${esc(d)}</div>`;}
function fxStand(){const r=G.rep,end=G.phase==='ROUND_END'||G.phase==='GAME_OVER';
  const pose=end&&r.damage?(r.damage[0]>0?'嚴肅':r.damage[1]>0?'笑':'普通'):'普通';
  const ko=i=>G.phase==='GAME_OVER'&&G.P[i].hp<=0?' ko':'';
  const hit=i=>(end&&r.damage&&r.damage[i]>0&&!ko(i)?' hit':'')+ko(i);
  /* 型態改變：舊圖淡出、新圖淡入（用負的 animation-delay 讓重繪時動畫不會重來） */
  const fd=F.fade&&F.fade.round===G.round?F.fade:null,el=fd?Math.round(performance.now()-fd.t):0;
  const fade=fd&&el<2400?`<img class="ftr mimg fold" src="${fd.from}" alt="" style="animation-delay:-${el}ms">`:'';
  return `<img class="fstand${hit(0)}" src="art/Character/RedWind/RedWind_${pose}.webp" alt="赤羽"><div class="fmon${hit(1)}${fade?' fading':''}">${fade}${monsterArt(G.P[1].char,false).replace('<img ',fade?`<img style="animation-delay:-${el}ms" `:'<img ')}</div>${fxAtkHTML()}`;}
/* 攻擊特效：依攻擊方出牌數選特效，在防守方的位置播放；敵人攻擊時水平反轉
   2 張以下 Comic、3～5 張 Ultimate、6 張以上 Heavy；每組 8 格連續圖 */
const FX_ATK_MS=760,FX_ATK_OUT=220;
const FX_ATK_ART=['Comic','Ultimate','Heavy'].map(k=>`art/Effect/Fx_${k}.webp`);
FX_ATK_ART.forEach(u=>{const i=new Image();i.src=u;});
function fxAtkHTML(){const A=F.atk;if(!A||!G||A.round!==G.round)return '';const el=Math.round(performance.now()-A.t);
  if(el>FX_ATK_MS+FX_ATK_OUT)return '';const k=A.n<=2?0:A.n<=5?1:2;
  return `<div class="fatk ${A.by?'onme flip':'onmon'}" style="background-image:url('${FX_ATK_ART[k]}');--d:-${el}ms" aria-hidden="true"></div>`;}
function fxSayHTML(){return F.say?`<div class="tutor say"><img src="${RW_HEAD}" alt=""><p><b>赤羽</b>　${esc(F.say)}</p></div>`:'';}
function fxTut(){const t=F.say?fxSayHTML():tutorHTML();if(!t||F.anim)return '';
  if(F.tutText!==t){F.tutText=t;F.tutOff=false;clearTimeout(F.tutTimer);F.tutTimer=setTimeout(()=>{if(F.tutText===t){F.tutOff=true;if(G)renderFight();}},10000);}
  return F.tutOff?'':`<div class="ftut" data-act="fxTutX" role="button" tabindex="0" aria-label="關閉提示">${t}</div>`;}
function fxCenter(){const g=G,r=g.rep,ph=g.phase,tut=fxTut();let h='';
  const note=ph==='CHOOSE'&&G.adv?advSkillHTML():'';
  const first=g.round===1&&!g.noHowto;/* 操作說明只在第 1 回合顯示；劇情第 3 場（第二場戰鬥之後）起不再顯示 */
  if(ph==='CHOOSE')h=`${note}${first?'<p class="fmsg">選一張猜拳卡，再按「出拳」</p>':''}`;
  else if(F.anim){const res=F.anim==='result'||F.anim==='out'||F.anim==='tie',rrs=F.anim==='rr1'||F.anim==='rr2';
    const card=(i)=>`<div class="frps big${res||rrs?' done':''}${F.anim==='out'?' out':''} ${res&&r.winner===i?'win':''} ${res&&r.winner===1-i?'lose':''} ${i?'flip':''}"><span class="back">?</span><span class="face"><img class="rpsimg" src="${UIB}RPS_${RPS_IMG[r.roll[i].stance]}.webp" alt="${TYPES[r.roll[i].stance].name}"></span></div>`;
    const die=i=>{const x=r.roll[i];
      if(rrs&&x.rr){const hi=x.rr[0]>=x.rr[1]?0:1;return `<div class="frr"><small>重擲</small>${x.rr.map((v,k)=>`<div class="fdie img mini${F.anim==='rr2'?(k===hi?' pick':' drop'):''}" style="${DIE_FACE(v)}" aria-label="${v} 點"></div>`).join('')}</div>`;}
      if(rrs)return `<div class="fdie img" style="${DIE_FACE(x.die)}" aria-label="${x.die} 點"></div>`;
      return F.anim==='throw'?'<div class="fdie img roll" aria-label="擲骰中"></div>':`<div class="fdie img${F.anim==='out'?' out':''}" style="${DIE_FACE(x.die)}" aria-label="${x.die} 點"></div>`;};/* 出拳時播放擲骰連續圖；翻牌後換成點數面（卡牌效果只加在左下角行動點數） */
    h=(F.anim==='tie'?'':`<div class="fthrow">${card(0)}${die(0)}<span class="fvs${F.anim==='out'?' out':''}">VS</span>${die(1)}${card(1)}</div>`)+
      (res?`<p class="fmsg big">${r.winner==null?'平手！雙方都不能出牌':r.winner===0?(r.reason==='stance'?'克制！赤羽進攻':'比點勝！赤羽進攻'):(r.reason==='stance'?'被克制！赤羽防守':'比點輸！赤羽防守')}</p>`:'');}
  else if(ph==='PLAY'&&r.winner===0){const ev=evalPlay(g,0,seq);
    h=`${first?'<p class="fmsg">進攻：依序點選手牌，按「行動」</p>':''}<p class="fsub">${seq.length?`傷害 <b>${ev.dmg}</b>${ev.active?`・升冪 ${runText(ev)} 成立`:''}`:''}</p>${!ev.ok&&seq.length?`<p class="fwarn">${esc(ev.reason)}</p>`:''}`;}
  else if(ph==='BLOCK'&&r.winner===1){const ev=evalBlock(g,0,seq);
    h=`${first?'<p class="fmsg">防守：對手已蓋牌，選擇減傷牌</p>':''}<p class="fsub">${seq.length&&ev.ok?`減傷 <b>${ev.block}</b>`:!first?'':'可出 1 張，或依升冪（1→2、2→3、1→2→3）出多張，減傷累加'}</p>${!ev.ok&&seq.length?`<p class="fwarn">${esc(ev.reason)}</p>`:''}`;}
  else if(ph==='RESOLVE'&&r.winner===1)h=`<p class="fmsg">防守：沒有點數 ≤ ${r.roll[0].budget} 的牌，無法減傷</p><p class="fsub">按「行動」承受這一擊</p>`;
  else if(ph==='ROUND_END'||ph==='GAME_OVER'){
    if(r.winner==null)h=`<p class="fmsg big">平手</p><p class="fsub">姿態和點數都相同，這回合雙方都不出牌</p>`;
    else{const atk=r.play?r.play.ids:[],blk=r.block?r.block.ids:[],W=r.winner;
      const grp=(i)=>{const isAtk=W===i,ids=isAtk?atk:blk,md=isAtk?'atk':'def',val=isAtk?`⚔ ${r.play?r.play.dmg:0}`:`🛡 ${r.block?r.block.value:0}`;
        return `<div class="fgrp ${i?'r':'l'}"><div class="flab">${i===0?'赤羽':esc(G.P[1].label)}　<b>${val}</b></div><div class="frow" style="--cols:${Math.max(1,Math.min(4,ids.length))}">${ids.length?ids.map(id=>`<button class="frev${F.rev&&F.rev.id===id&&F.rev.m===md?' on':''}" data-act="fxRev" data-id="${id}" data-m="${md}" aria-label="${esc(CARD[id].name)} 詳細資訊">${CardView.chip(id)}</button>`).join(''):'<span class="fnone">沒有出牌</span>'}</div><span class="frtag ${md}">${isAtk?'攻擊方':'防守方'}</span></div>`;};
      h=`<div class="freveal">${grp(0)}<span class="fvs">VS</span>${grp(1)}</div>
        <p class="fsub">${TL('本回合損血：赤羽','Damage taken this round: Red Wing')} <b>${r.damage?r.damage[0]:0}</b>・${esc(G.P[1].label)} <b>${r.damage?r.damage[1]:0}</b></p><div class="finfo revi${F.rev?'':' empty'}" aria-live="polite">${F.rev?fxInfo(F.rev.id,F.rev.m):''}</div>`;}}
  return `${tut}<div class="fcenter${F.anim?' anim':''}">${h}</div>`;}
function fxRpsInfo(s){const lose=RPS_ORDER.find(t=>TYPES[t].beats===s);return `<b>${ICON[s]} ${TYPES[s].name}</b>　克制 ${ICON[TYPES[s].beats]}（贏了成為進攻方）　｜　被 ${ICON[lose]} 克制（輸了成為防守方）　｜　出一樣的拳就比點數骰`;}
/* 技能說明依身分顯示：進攻方看升冪與出牌技能，防守方只看減傷技能 */
function fxInfo(id,m){const c=CARD[id],def=m?m==='def':G&&G.rep&&G.rep.winner===1;
  const at=`<span class="fattr" style="--gc:${ATTR[c.attr].color}">${ATTR[c.attr].name}</span>`;
  return def?`<b>${esc(c.name)}</b>${at}　${TL('減傷','Block')} ${c.block}　｜　${TL('減傷技能','Block Skill')}：${esc(c.bt)}`
    :`<b>${esc(c.name)}</b>${at}　${TL('傷害','DMG')} ${c.dmg}　｜　${TL('升冪','Chain')}：${esc(ascText(c))}　｜　${TL('出牌技能','Attack Skill')}：${esc(c.pt)}`;}
/* 滑鼠移到卡牌上：卡牌發光浮起，上方顯示技能說明；移開後回到最後點選那張的說明 */
document.addEventListener('mouseover',e=>{const box=document.querySelector('#fightStage .finfo');if(!box||!G||!e.target.closest)return;
  if(box.classList.contains('revi')){const b=e.target.closest('#fightStage .frev');const rv=b?{id:b.dataset.id,m:b.dataset.m}:F.rev;box.innerHTML=rv?fxInfo(rv.id,rv.m):'';box.classList.toggle('empty',!rv);return;}
  const sl=e.target.closest('#fightStage .fslot[data-h]');
  const id=sl?G.P[0].hand[+sl.dataset.h]:F.info;box.innerHTML=id?fxInfo(id):'';box.classList.toggle('empty',!id);});
function fxButtons(){const g=G,r=g.rep,ph=g.phase;let b='';
  const act=(a,t,dis)=>`<button class="skact" data-act="${a}" ${dis?'disabled':''} style="${Q(2165,1043,391,181)}"><span${t.length>2?' class="long"':''}>${t}</span></button>`;
  if(F.anim||F.draw)b='';
  else if(ph==='CHOOSE')b=act('fxThrow','出拳',!F.sel);
  else if(ph==='PLAY'&&r.winner===0){const ev=evalPlay(g,0,seq);b=act('fxAct','行動',!ev.ok);}
  else if(ph==='BLOCK'&&r.winner===1){const ev=evalBlock(g,0,seq);b=act('fxAct','行動',!(!seq.length||ev.ok));}
  else if(ph==='RESOLVE'&&r.winner===1)b=act('fxAct','行動',false);
  else if(ph==='ROUND_END')b=act('fxNext','下一回合',false);
  const bud=r&&r.roll&&ph!=='CHOOSE'&&F.anim!=='throw'&&r.winner!=null?r.roll[0].budget:null;
  const pev=bud!=null&&ph==='PLAY'?evalPlay(g,0,seq):null;
  const used=bud!=null?(pev?pev.spent:ph==='BLOCK'?evalBlock(g,0,seq).spent:0):null;
  const total=pev?pev.budget:bud,extra=total!=null&&bud!=null?total-bud:0;
  const side=(y,inner)=>`<div class="skside" style="${Q(2377,y,153,107)}">${inner}</div>`;
  return `<div class="sk skb">
    ${extra>0?`<div class="skbonus" style="${Q(43,1036,237,111)}"><span>+${extra}</span></div>`:''}
    <div class="fbud skbud" title="點數：已用 / 預算" style="${Q(46,1098,403,155)}"><b style="${Q(55,14,297,111)}">${bud==null?'?':`${used}/${total}`}</b></div>
    <div class="skpile fpile" title="牌庫" style="${Q(37,1277,193,101)}"><b style="${Q(88,5,100,90)}">${g.P[0].drawPile.length}</b></div>
    <div class="skpile dis" title="棄牌" style="${Q(229,1247,193,103)}"><b style="${Q(85,4,95,93)}">${two(g.P[0].discard.length)}</b></div>
    <button class="skbtn set" data-act="fxPanel" data-p="menu" aria-label="選單" style="${Q(2376,311,153,107)}"></button>
    <button class="skbtn hist" data-act="fxPanel" data-p="hist" aria-label="戰鬥歷程" title="戰鬥歷程" style="${Q(2377,425,153,107)}"></button>
    ${b}${seq.length&&(ph==='PLAY'||ph==='BLOCK')?`<button class="skclear" data-act="fxClear" style="${Q(2262,1235,251,121)}"><span>清除</span></button>`:''}</div>`;}
function fxPanel(){if(!F.panel)return '';
  if(F.panel==='menu')return `<div class="fpanel"><div class="fpbox small"><h3>選單</h3><button class="fbtn" data-act="muteToggle">${MUSIC.muted?'🔇 音樂與音效：關（點一下開啟）':'🔊 音樂與音效：開（點一下關閉）'}</button><button class="fbtn" data-act="quit">放棄戰鬥，回到主畫面</button><button class="fbtn sm" data-act="fxPanel" data-p="menu">繼續戰鬥</button></div></div>`;
  const rs=G.log.filter(e=>typeof e==='object'&&e.roll).slice().reverse(),labels=G.P.map(p=>p.label);
  const why={stance:'克制',point:'比點',tie:'平手'};
  const strip=rs.length?`<div class="fstrip">${rs.map(e=>`<div><b>R${e.round}</b>${[0,1].map(i=>`<i class="${e.winner===i?'w':''}">${ICON[e.roll[i].stance]}</i>`).join('')}<small>${why[e.reason]||''}</small></div>`).join('')}</div>`:'';
  return `<div class="fpanel"><div class="fpbox"><div class="fphead"><h3>戰鬥歷程</h3><button class="fbtn sm" data-act="fxPanel" data-p="hist">關閉</button></div>
    <p class="fsub">猜拳歷程（上：赤羽／下：${esc(G.P[1].label)}，黃底為進攻方）</p>${strip||'<p class="fsub">還沒有紀錄。</p>'}
    <div class="flog">${G.log.filter(e=>typeof e==='object').map(e=>roundHTML(e,labels,false)).join('')}</div></div></div>`;}
