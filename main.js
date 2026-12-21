/* DICE FIGHT 啟動：登記各場景、測試用接口，進入主畫面。這個檔案最後載入。 */
window.__G=()=>G;window.__rf=()=>renderFight();window.__F=()=>F;window.__DICE=()=>DICE; /* 測試用 */
/* ---------- screens ---------- */
function show(name){SCENE.show(name);}
SCENE.on('chars',()=>renderChars());SCENE.on('deck',()=>renderDeck());SCENE.on('hist',()=>renderHist());SCENE.on('adv',()=>renderAdv());
SCENE.on('hub',()=>{hubUI.menu=false;renderHub();});SCENE.on('story',()=>renderStory());SCENE.on('fight',()=>renderFight());
/* 全域點擊：依 data-act 分派給各場景（劇情 st…、戰鬥 fx…、舊模式…） */
/* ---------- events ---------- */
document.addEventListener('click',e=>{
  const b=e.target.closest('[data-act]');if(!b)return;if((rolling||auto)&&b.dataset.act!=='quit')return;const a=b.dataset.act,d=b.dataset;
  if(a==='go')show(d.to);
  else if(a==='pickChar'){setup[+d.p].team=[d.c];save();renderChars();}
  else if(a==='pickStance'&&G&&G.phase==='CHOOSE'){draft.stance=d.s;renderBattle();}
  else if(a==='pickSw'&&G&&G.phase==='CHOOSE'){draft.sw=d.k===''?null:+d.k;renderBattle();}
  else if(a==='handoffGo'){handoff=false;renderBattle();}
  else if(a==='confirmChoice'&&G&&G.phase==='CHOOSE'&&chooser!=null){const P=G.P[chooser];if(!draft.stance||(P.hp<=0&&draft.sw==null))return;
    choice[chooser]={stance:draft.stance,sw:draft.sw};draft={stance:null,sw:null};const nxt=choice.findIndex(c=>c==null);chooser=nxt<0?null:nxt;handoff=chooser!=null;proceed(G);}
  else if(a==='setAI'){setup[1].ai=d.v==='1';save();renderChars();}
  else if(a==='deckTab'){deckTab=d.p;renderDeck();}
  else if(a==='qty'){const dk=decks[deckTab],v=dk[d.id]+(+d.d);if(v>=0&&v<=CONFIG.MAX_COPIES&&(+d.d<0||deckCount(dk)<CONFIG.DECK_SIZE)){dk[d.id]=v;save();}renderDeck();}
  else if(a==='deckReset'){decks[deckTab]={...okDeck(null),...DEFAULT_DECK};save();renderDeck();}
  else if(a==='startGame'||a==='rematch'){if(!teamsFull()||!usedChars().every(c=>deckValid(decks[c])))return;G=newGame(setup.map(s=>({team:s.team.slice(),decks,ai:s.ai})));G.ai=!!setup[1].ai;seq=[];sel=null;choice=[null,null];chooser=null;handoff=false;draft={stance:null,sw:null};show('battle');proceed(G);}
  else if(a==='histClear'){try{localStorage.removeItem(HIST);}catch(e){}renderHist();}
  else if(a==='advChar'){adv=adv||{status:'start'};adv.char=d.c;adv.status='start';renderAdv();}
  else if(a==='advStart'){adv=newRun(d.c);renderAdv();}
  else if(a==='advSel'){adv.sel=d.node;renderAdv();}
  else if(a==='advFight'){if(adv&&adv.sel)startAdvBattle();}
  else if(a==='advAbandon'){adv=null;renderAdv();}
  else if(a==='advPick'&&G&&G.adv){adv.owned.push(d.k);adv.hp=Math.min(ADV.HP,G.P[0].hp+ADV.HEAL_AFTER_WIN);adv.path.push(adv.node);adv.layer++;adv.sel=null;adv.reward=null;G=null;renderOverlay();show('adv');}
  else if(a==='advRetry'){const ch=adv.char;adv=newRun(ch);G=null;renderOverlay();show('adv');}
  else if(a==='advHome'){adv=null;G=null;renderOverlay();show('home');}
  else if(a==='quit'&&G&&G.story){G=null;auto=false;renderOverlay();show('hub');}
  else if(a==='quit'){G=null;auto=false;renderOverlay();show('home');}
  else if(a==='muteToggle'){MUSIC.toggle();document.querySelectorAll('.fmute').forEach(x=>{x.textContent=MUSIC.muted?'🔇':'🔊';x.setAttribute('aria-pressed',MUSIC.muted);x.title=x.ariaLabel=MUSIC.muted?'開啟音樂':'關閉音樂';});if(F&&F.panel==='menu')renderFight();}
  else if(a.startsWith('hub')&&hubAct(a,d)){}
  else if(a.startsWith('st')&&storyAct(a,d,b)){}
  else if(a.startsWith('fx')&&fightAct(a,d)){}
  else if(!G)return;
  else if(a==='seq'&&G.phase==='PLAY'){const h=+d.h,k=seq.indexOf(h);if(k>=0)seq.splice(k,1);else seq.push(h);renderHand();}
  else if(a==='clearSeq'){seq=[];renderHand();}
  else if(a==='playSeq'&&G.phase==='PLAY'){if(stepPlay(G,seq)){seq=[];proceed(G);}}
  else if(a==='playNone'&&G.phase==='PLAY'){if(stepPlay(G,[])){seq=[];proceed(G);}}
  else if(a==='bseq'&&G.phase==='BLOCK'){const h=+d.h,k=seq.indexOf(h);if(k>=0)seq.splice(k,1);else seq.push(h);renderHand();}
  else if(a==='block'&&G.phase==='BLOCK'){if(stepBlock(G,seq)){seq=[];proceed(G);}}
  else if(a==='blockNone'&&G.phase==='BLOCK'){if(stepBlock(G,null)){seq=[];proceed(G);}}
  else if(a==='next')advance();
  else if(a==='devSet'){DICE.queue=$('#devInput').value.split(/[,\s，]+/).map(Number).filter(v=>v>=1&&v<=6);renderBattle();}
  else if(a==='devClear'){DICE.queue=[];$('#devInput').value='';renderBattle();}
});
show('hub');
i18nStart();
fitStart();
