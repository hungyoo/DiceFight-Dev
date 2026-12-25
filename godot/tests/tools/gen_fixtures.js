// 用網頁版的規則引擎跑固定亂數的整場對戰，輸出每回合的完整狀態，給 Godot 版比對
const fs=require('fs'),vm=require('vm'),path=require('path'),root=path.resolve(__dirname,'../../..')+'/';
const ctx={console,Math:Object.create(Math)};vm.createContext(ctx);
for(const f of ['data/cards.js','data/characters.js','data/skills.js','data/heroSkills.js','core/rules.js','core/battle.js','core/ai.js'])vm.runInContext(fs.readFileSync(root+f,'utf8'),ctx,{filename:f});
const lcg=s=>{let x=s>>>0;return()=>{x=(Math.imul(x,1664525)+1013904223)>>>0;return x/4294967296;};};
const run=(code)=>vm.runInContext(code,ctx);
ctx.__lcg=lcg;
const games=[],N=+process.argv[2]||300;
const mons=['m_cloud','m_shade','m_lord','m_golem','m_hound','m_ghost','m_guard','m_boss'];
const passives=[[],['reroll'],['cheer'],['focus'],['reroll','cheer','focus']];
for(let n=0;n<N;n++){
  const mon=mons[n%mons.length],pas=passives[Math.floor(n/mons.length)%passives.length];
  const pchar=['akabane','hayate','rin','arashi','gou'][n%5];
  const cfg={seedA:1000+n*7,seedB:5000+n*13,mon,pas,pchar,hp:n%3===0?20:50};
  const out=run(`(()=>{const cfg=${JSON.stringify(cfg)};
    Math.random=__lcg(cfg.seedB);DICE.rand=__lcg(cfg.seedA);DICE.queue=[];
    const m=CHAR[cfg.mon];
    const g=newGame([{char:cfg.pchar,deck:DEFAULT_DECK,hp:cfg.hp,max:50,label:'赤羽',passive:cfg.pas.slice(),ai:true},{char:cfg.mon,deck:m.deck,hp:m.hp,ai:true,label:m.name}]);
    const snap=()=>({phase:g.phase,round:g.round,winner:g.winner,hp:g.P.map(p=>p.hp),hand:g.P.map(p=>p.hand.slice()),pile:g.P.map(p=>p.drawPile.length),
      discard:g.P.map(p=>p.discard.slice()),next:g.P.map(p=>({...p.next})),pend:g.P.map(p=>p.pendingDraw||0),
      rep:g.rep&&{roll:g.rep.roll.map(r=>({stance:r.stance,die:r.die,point:r.point,mod:r.mod,budget:r.budget,rr:r.rr})),winner:g.rep.winner??null,reason:g.rep.reason,
        lines:g.rep.lines.slice(),damage:g.rep.damage||null,play:g.rep.play?{ids:g.rep.play.ids,dmg:g.rep.play.dmg,draws:g.rep.play.draws,runs:g.rep.play.runs,trig:g.rep.play.trig,spent:g.rep.play.spent,budget:g.rep.play.budget}:null,
        block:g.rep.block?{ids:g.rep.block.ids,value:g.rep.block.value}:null}});
    const rounds=[snap()];
    while(g.phase!=='GAME_OVER'&&g.round<40){
      const c=[aiChoose(g,0),aiChoose(g,1)].map(x=>({stance:x.stance,sw:null}));
      stepChoose(g,c);stepMatchup(g);
      if(g.phase==='PLAY'){const w=g.rep.winner;const seq=aiPlayChoice(g,w);g.rep.aiSeq=seq;stepPlay(g,seq);}
      if(g.phase==='BLOCK'){const l=1-g.rep.winner;stepBlock(g,aiBlockChoice(g,l));}
      if(g.phase==='RESOLVE')stepResolve(g);
      rounds.push(snap());
      if(g.phase==='ROUND_END')nextRound(g);
    }
    return rounds;})()`);
  games.push({cfg,rounds:out});
}
fs.writeFileSync(process.argv[3]||path.join(__dirname,'../fixtures/battle_js.json'),JSON.stringify({games}));
console.log('games',games.length,'rounds',games.reduce((s,g)=>s+g.rounds.length,0));
