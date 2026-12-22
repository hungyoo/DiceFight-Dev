/* DICE FIGHT 戰鬥場景：戰鬥流程：開戰、猜拳、出牌、結算、回合切換，以及畫面總繪製 renderFight */
/* ====== 橫式戰鬥畫面（劇情戰鬥用）：第一階段猜拳 → 第二階段技能卡 ====== */
/* 戰鬥背景：劇情戰鬥沿用進入戰鬥前那一幕的場景背景（storyBgUrl），沒有時用預設深色 */
const BATTLE_BG=null;
const battleBg=()=>(G&&G.story&&typeof storyBgUrl==='function'&&storyBgUrl())||BATTLE_BG;
const RPS_ORDER=['atk','grb','def'];
let F={sel:null,anim:null,peek:false,panel:null,info:null,aiPick:null,timer:null};
const fxWait=(ms,f)=>{clearTimeout(F.timer);F.timer=setTimeout(f,FAST?0:ms);};
function fightStart(){F={sel:null,anim:null,peek:false,panel:null,info:null,aiPick:null,timer:null,obsG:HERO.start==='empty'?0:HERO_SKILLS.akabane.charge,obsRound:null,obsUntil:null,obsHide:null,intro:FAST?null:performance.now()};seq=[];fxPrep();show('fight');
  if(F.intro){const f=F;setTimeout(()=>{if(F===f){F.intro=null;renderFight();}},INTRO_MS);}}
/* 進場動畫：上底板降下、下底板升起 → 兩邊角色左右滑入 → 猜拳卡出現 */
const INTRO_MS=1900;
/* 主角輔助技能「觀察」：計量表開場全滿，用一次歸零，每過一回合回復 1/4（4 回合回滿）；只能在猜拳階段使用 */
/* 主角技能規則來自 data/heroSkills.js */
const HERO=HERO_SKILLS.akabane,OBS_MAX=HERO.charge;
const heroActive=g=>F.obsUntil!=null&&g.round<=F.obsUntil;/* 發動後的持續回合內 */
const heroLeft=g=>heroActive(g)?F.obsUntil-g.round+1:0;
function heroCanUse(g){const r=g.rep;return !F.anim&&F.obsG>=OBS_MAX&&!heroActive(g)&&HERO.use.some(u=>
  u==='rps'?g.phase==='CHOOSE':u==='play'?g.phase==='PLAY'&&r&&r.winner===0:u==='block'?g.phase==='BLOCK'&&r&&r.winner===1:false);}
function fxObsTick(g){if(F.obsRound===g.round)return;if(F.obsRound!=null&&!heroActive(g))F.obsG=Math.min(OBS_MAX,F.obsG+1);F.obsRound=g.round;}
function fxPrep(){const g=G;if(g&&g.phase==='CHOOSE'){fxObsTick(g);F.aiPick=aiChoose(g,1);choice=[null,F.aiPick];chooser=0;F.sel=null;F.anim=null;seq=[];}}
function fxRound(){if(!G)return;fxPrep();F.say=null;fxFormCheck();renderFight();}
/* 推進 AI 的部分，直到需要玩家操作 */
function fxAdvance(){const g=G;if(!g)return;const r=g.rep;
  if(g.phase==='PLAY'&&g.P[r.winner].ai){stepPlay(g,aiPlayChoice(g,r.winner));}
  if(g.phase==='BLOCK'&&g.P[1-r.winner].ai){stepBlock(g,aiBlockChoice(g,1-r.winner));}
  if(g.phase==='RESOLVE'&&!(r.winner===1&&!r.fxReady)){stepResolve(g);
    if(r.play&&r.play.ids&&r.play.ids.length){const dmg=r.damage?Math.max(...r.damage):0;MUSIC.sfx(dmg>0?'hit':'block');
      if(!FAST)F.atk={t:performance.now(),n:r.play.ids.length,by:r.winner,round:g.round};}}
  seq=[];F.info=null;
  if(g.phase==='GAME_OVER'){saveMatch(g);F.ko={t:performance.now()+(FAST?0:KO_HOLD)};renderFight();
    /* 倒下動畫＋勝利／敗北字樣，約 3 秒或點一下畫面後進入結果頁 */
    fxWait((g.winner===0?1350:4200)+KO_HOLD,()=>fxKoNext(g));return;}/* 勝利：怪物淡出（1.2 秒）結束後直接進獲勝畫面 */
  renderFight();}
function fxThrow(){const g=G;if(!g||g.phase!=='CHOOSE'||!F.sel)return;
  if(!stepChoose(g,[{stance:F.sel,sw:null},F.aiPick]))return;
  F.anim='throw';renderFight();MUSIC.sfx('dice');
  const fin=()=>{if(G!==g)return;stepMatchup(g);F.anim='result';renderFight();MUSIC.sfx('diceStop');
    fxWait(800,()=>{if(G!==g)return;F.anim='out';renderFight();
    const tie=g.rep&&g.rep.winner==null;/* 平手沒有 Attack／Defend 翻牌，不用等 */
    fxWait(tie?500:250+TAG_FLIP+200,()=>{if(G!==g)return;F.anim=null;
      if(g.phase==='ROUND_END'&&g.rep&&g.rep.winner==null){F.anim='tie';renderFight();fxWait(FAST?50:1000,()=>{if(G!==g)return;F.anim=null;fxNext();});return;}
      cardArtWait(()=>{if(G!==g)return;
        if(fxDrawStart()){renderFight();setTimeout(()=>{if(G!==g)return;F.draw=null;fxAdvance();},F.draw.total);}else fxAdvance();});});});};
  const rr=g.rep.roll.some(x=>x.rr);
  fxWait(1300,()=>{if(G!==g)return;if(!rr){fin();return;}
    F.anim='rr1';renderFight();fxWait(1000,()=>{if(G!==g)return;F.anim='rr2';renderFight();fxWait(900,fin);});});}
function fxAction(){const g=G;if(!g||F.anim)return;const r=g.rep;
  r.fxReady=true;
  if(g.phase==='PLAY'&&r.winner===0){if(!stepPlay(g,seq))return;}
  else if(g.phase==='BLOCK'&&r.winner===1){if(!stepBlock(g,seq.length?seq:null))return;}
  else if(g.phase==='RESOLVE'&&r.winner===1){}
  else return;
  fxAdvance();}
function fxNext(){const g=G;if(!g||g.phase!=='ROUND_END')return;F.rev=null;if(nextRound(g))fxRound();}
function fightAct(a,d){
  if(!G)return false;
  if(a==='fxKo'){fxKoNext();return true;}
  if(a==='fxTutX'){F.say=null;F.tutOff=true;clearTimeout(F.tutTimer);renderFight();return true;}
  if(a==='fxRev'){F.rev=F.rev&&F.rev.id===d.id&&F.rev.m===d.m?null:{id:d.id,m:d.m};renderFight();return true;}
  /* 主角技能：點一下看名稱與概述，按右下角「發動」施展 */
  if(a==='fxObs'){F.tip=F.tip==='hero'?null:'hero';renderFight();return true;}
  if(a==='fxHeroCast'){const g=G;if(!heroCanUse(g))return true;
    F.obsG=0;F.obsUntil=g.round+HERO.dur-1;F.obsHide=null;F.tip=null;renderFight();return true;}
  if(a==='fxObsX'){F.obsHide=G.round;renderFight();return true;}
  if(a==='fxTip'){F.tip=F.tip===d.k?null:d.k;renderFight();return true;}
  F.tip=null;
  if(a==='fxRps'&&G.phase==='CHOOSE'&&!F.anim){F.sel=d.s;renderFight();return true;}
  if(a==='fxThrow'){fxThrow();return true;}
  if(F.draw&&(a==='fxCard'||a==='fxAct'))return true;
  if(a==='fxCard'){const h=+d.h,k=seq.indexOf(h);fxNoHover();F.info=G.P[0].hand[h];if(k>=0)seq.splice(k,1);else seq.push(h);renderFight();return true;}
  if(a==='fxClear'){seq=[];renderFight();return true;}
  if(a==='fxAct'){fxAction();return true;}
  if(a==='fxNext'){fxNext();return true;}
  if(a==='fxPeek'){F.peek=!F.peek;renderFight();return true;}
  if(a==='fxPanel'){F.panel=F.panel===d.p?null:d.p;renderFight();return true;}
  return false;}
/* 赤羽提示：每則顯示 10 秒後自動關閉，或點一下關閉；換成新提示時重新顯示 */
/* 怪物變換型態時，赤羽出聲提醒（每場只提醒一次） */
const FORM_CHANGE={m_lord:m=>m.hp<=m.maxHp*2/3};
function fxFormCheck(){const g=G;if(!g)return;const m=g.P[1],f=FORM_CHANGE[m.char];
  if(f&&!g.formSaid&&m.hp>0&&f(m)){const old=MON_ART[m.char](g);g.formSaid=true;g.form2=true;F.fade={round:g.round,from:old,t:performance.now()};F.say='小心！牠的型態改變了，或許出拳的規則也變了。';}}
function renderFight(){if(!G||!$('#fightStage'))return;
  const st=$('#fightStage');st.classList.toggle('ended',(G.phase==='ROUND_END'&&!(G.rep&&G.rep.winner==null))||G.phase==='GAME_OVER'); /* 平手沒有結算卡，手牌留在原位 */
  st.classList.toggle('intro',!!F.intro);if(F.intro)st.style.setProperty('--it',-Math.round(performance.now()-F.intro)+'ms');st.classList.toggle('kofade',!!F.ko);st.classList.toggle('picking',!F.anim&&!F.draw&&!!G.rep&&((G.phase==='PLAY'&&G.rep.winner===0)||(G.phase==='BLOCK'&&G.rep.winner===1)));if(F.ko)st.style.setProperty('--kd',-Math.round(performance.now()-F.ko.t)+'ms');
  const flip={};if(!F.draw)st.querySelectorAll('[data-fk]').forEach(e=>{const b=e.getBoundingClientRect();flip[e.dataset.fk]={x:b.left+b.width/2,y:b.top+b.height/2,w:e.offsetWidth};});
  $('#fightStage').innerHTML=`<div class="fbg"${battleBg()?` style="background-image:url('${battleBg()}')"`:''}></div>${fxStand()}<img class="skimg skbot" src="${UIB}Frame_Bottom.webp" alt="" style="${Q(0,924,2561,513)}">${fxTop()}${fxCenter()}${fxHand()}${fxButtons()}${fxPanel()}${fxKoHTML()}`;
  if(G.rep&&G.rep.winner!=null&&!F.anim&&G.phase!=='CHOOSE')F.roleRound=G.round;
  /* 抽牌動畫：算出牌庫到每張新牌位置的水平距離 */
  if(F.draw)fxDealAnim(st);
  else{const sc=st.getBoundingClientRect().width/844;
    st.querySelectorAll('[data-fk]').forEach(e=>{const o=flip[e.dataset.fk];if(!o)return;const b=e.getBoundingClientRect(),dx=(o.x-(b.left+b.width/2))/sc,dy=(o.y-(b.top+b.height/2))/sc;
      if(Math.abs(dx)<1&&Math.abs(dy)<1)return;const fin=getComputedStyle(e).transform,M=fin==='none'?'':fin,k=o.w/e.offsetWidth;
      e.animate([{transform:`translate(${dx}px,${dy}px) scale(${k}) ${M}`},{transform:M||'none'}],{duration:260,easing:'cubic-bezier(.2,.8,.3,1)'});});}
  renderOverlay();}
