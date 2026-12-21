/* DICE FIGHT 技能卡元件：所有畫面的卡都從這裡畫，改卡面只要改這個檔和 ui/card.css
   CardView.html(id,{mini,w})  完整卡面（手牌、出牌區、卡牌圖鑑）；w 指定寬度（px），高度依 458×640 比例
   CardView.chip(id)            戰鬥結果的小卡
   CardView.text(id,extra)      文字版卡片（舊模式用） */
const CardView={
  html(id,opt={}){const c=CARD[id],art=CARD_ART[id],at=ATTR[c.attr];
    const size=opt.w?`width:${opt.w}px;height:${Math.round(opt.w*640/458)}px;--s:calc(${opt.w}/458);`:'';
    return `<div class="fcard p${c.pts}${opt.mini?' mini':''}" style="${size}--gc:${at.color}"><div class="fci">
    <div class="fart">${art?`<img src="${art}" alt="">`:`<span class="ficon">${CARD_ICON[id]||'✦'}</span>`}</div>
    <img class="ffr" src="${CARD_FRAME}" alt="">
    <span class="fpts">${c.pts}</span><span class="fname"${c.name.length>10?` style="font-size:${Math.max(26,Math.floor(42*11/c.name.length))}px"`:''}>${esc(c.name)}</span>
    <span class="fnum fa" title="傷害">${c.dmg}</span><span class="fnum fd" title="減傷">${c.block}</span>
    <img class="fgemi" src="${CARD_GEM[c.attr]}" alt="${at.name}" title="${at.name}"></div></div>`;},
  chip(id){const c=CARD[id];
    return `<span class="fmic p${c.pts}"><span class="fmt"><b>${c.pts}</b>${esc(c.name)}</span><span class="fma">${CARD_ART[id]?`<img src="${CARD_ART[id]}" alt="">`:`<em>${CARD_ICON[id]||'✦'}</em>`}</span></span>`;},
  text(id,extra=''){const c=CARD[id];
  return `<div class="ptsb">${c.pts}</div><div class="cname">${esc(c.name)}</div>
  <div class="cstat"><b>傷害 ${c.dmg}</b><b>減傷 ${c.block}</b></div><div class="ctext"><span class="ascl">升冪</span>${esc(ascText(c))}</div><div class="ctext"><span class="skl sp">出牌技能</span>${esc(c.pt)}</div><div class="ctext"><span class="skl sb">減傷技能</span>${esc(c.bt)}</div>${extra}`;
  },
};
