/* DICE FIGHT 畫面內容：主畫面延伸頁：遊戲規則、更新紀錄、卡牌圖鑑。載入時由 VIEW() 填進 index.html 裡同 id 的空容器。 */
VIEW('s-rules',LANG==='en'?`<div class="wrap">
  <div class="topbar"><h2>Game Rules</h2><button data-act="go" data-to="hub">Back to Home</button></div>
  <div class="rules">
    <div><h3>How to Win</h3><p>Bring the opponent's HP to 0 to win. After the RPS result each round, both sides draw cards (no hand limit).</p>
      <h3>Fists and Dice</h3><p>Each round, both sides <b>secretly pick a fist</b> (✌️ / ✊ / ✋). After they're revealed, each side rolls a <b>point die</b> (1–6).</p></div>
    <div><h3>Stance Duel</h3><p>Just like rock-paper-scissors: ✌️ beats ✋, ✋ beats ✊, ✊ beats ✌️. The winner becomes the <b>attacker</b> and the loser becomes the <b>defender</b>.</p><p>If the stances match, compare point dice: the higher one attacks. If the points also match, it's a tie and neither side plays cards.</p></div>
    <div><h3>Playing Cards</h3><p>The attacker uses their <b>Action Points as a budget</b>: play any number of skill cards as long as their total points stay within the budget. You choose the order, or play nothing. Each card deals its damage.</p>
      <h3>Chain Skills</h3><p>Play <b>1→2</b>, <b>2→3</b> or <b>1→2→3</b> in a row anywhere in your play order (it doesn't have to start with the first card). After a Chain reaches 3, playing a 1 continues it (e.g. 2→3→1), but 3→1 alone doesn't count. Every card in the Chain triggers its Chain skill. For 1→1→2, only the last 1→2 triggers: extra damage, extra draws, or extra points (more budget this round, so you can keep playing). Cards outside a Chain only deal their base damage.</p></div>
    <div><h3>Card Skills</h3><p>Each card has two skills: the <b>Attack Skill</b> triggers when it's played to attack, and the <b>Block Skill</b> triggers when it's used to block. Some skills affect the next round (Action Points ±1, Block −3), shown when the next round's dice are rolled. Card skills and Chain skills are separate and can trigger together.</p></div>
    <div><h3>Blocking</h3><p>The defender chooses block cards without seeing the attacker's cards (both are revealed together): play 1 card, or several in a Chain (1→2, 2→3, 1→2→3) whose total points stay within your Action Points. Block values stack and cancel damage (min 0). Chain skills don't trigger when blocking. You may also choose not to block.</p></div>
    <div><h3>Characters and Traits</h3><p>Characters come in three types, <b>Strength</b>, <b>Agility</b> and <b>Technique</b>, and each has one trait:</p><ul id="traitRules"></ul></div>
    <div><h3>Deck</h3><p>A deck holds 30 cards, with at most 3 copies of each. You start with 5 cards in hand. Used cards (block cards included) go to the discard pile, which is shuffled back into the deck when the deck runs out.</p></div>
  </div>
</div>`:`<div class="wrap">
  <div class="topbar"><h2>遊戲規則</h2><button data-act="go" data-to="hub">返回主畫面</button></div>
  <div class="rules">
    <div><h3>勝利條件</h3><p>雙方各 50 HP，對手 HP 歸零即獲勝。每回合猜拳結果出來後，雙方各抽 2 張牌（手牌沒有上限）。</p>
      <h3>出拳與擲骰</h3><p>每回合雙方先<b>暗中選擇出拳</b>（✌️／✊／✋），一起揭曉後，再各擲一顆<b>點數骰</b>（1~6）。兩人同機對戰時，畫面會提示換人選拳。</p></div>
    <div><h3>姿態對決</h3><p>就像猜拳：✌️ 克 ✋，✋ 克 ✊，✊ 克 ✌️。贏的一方成為<b>進攻方</b>，輸的一方成為<b>防守方</b>。</p><p>姿態相同時比點數骰，高者為進攻方；點數也相同則平手，雙方都不出牌。</p></div>
    <div><h3>出牌</h3><p>進攻方用自己的<b>點數骰當預算</b>出牌：可以打出多張技能卡，技能點數加總不能超過預算，出牌順序自己決定，也可以不出。每張卡造成它的傷害。</p>
      <h3>升冪技能</h3><p>在出牌順序中連續打出 <b>1→2</b>、<b>2→3</b> 或 <b>1→2→3</b>（不一定要第一張就出）；升冪到 3 之後再出 1 也算延續（例如 2→3→1），但單獨 3→1 不算，這一串卡的升冪技能全部觸發；例如 1→1→2，只有後面的 1→2 觸發：加傷害、抽卡，或加點數（本回合預算增加，可以接著出更多卡）。沒有形成升冪的卡只造成基本傷害。</p></div>
    <div><h3>卡片技能</h3><p>每張卡有兩個技能：<b>出牌技能</b>在當攻擊牌打出時觸發，<b>減傷技能</b>在拿來減傷時觸發。有些技能會影響下回合（點數骰 ±1、減傷 −3），下回合擲骰時會顯示。卡片技能和升冪技能是分開的，可以同時觸發。</p></div>
    <div><h3>減傷</h3><p>輸家在看不到贏家出牌的情況下選擇減傷（雙方的牌在結算時一起揭露）：出 1 張，或依升冪順序出 1→2、2→3、1→2→3 多張，點數加總不能超過自己的點數骰。每張卡的「減傷」值會累加，抵銷傷害（最低 0）；減傷時不觸發升冪技能。也可以不減傷。</p></div>
    <div><h3>角色與特性</h3><p>角色分為<b>力量</b>、<b>敏捷</b>、<b>技巧</b>三類，每位角色有一個特性：</p><ul id="traitRules"></ul></div>
    <div><h3>牌組</h3><p>牌組 30 張，同名卡最多 3 張。起始手牌 5 張。使用過的牌（含減傷卡）進棄牌堆，牌庫抽完時洗回棄牌堆。</p></div>
  </div>
</div>`);
VIEW('s-log',`<div class="wrap">
  <div class="topbar"><h2>${TL('更新紀錄','Update Notes')}</h2><button data-act="go" data-to="hub">${TL('返回主畫面','Back to Home')}</button></div>${LANG==='en'?'<p class="mute">Update notes are written in Chinese.</p>':''}
  <div class="clog" id="clog"></div>
</div>`);
VIEW('s-cards',`<div class="wrap">
  <div class="topbar"><h2>${TL('卡牌資料','Cards')}</h2><button data-act="go" data-to="hub">${TL('返回主畫面','Back to Home')}</button></div>
  ${TL(`<p class="mute">v4.0 卡池共 12 種。卡面左上角數字是技能點數，左下紅色是傷害、藍色是減傷，右下寶石是屬性（紅＝力量、黃＝敏捷、藍＝技巧）；升冪是在出牌順序中連續打出 1→2、2→3 或 1→2→3 時觸發的技能；每張卡另有出牌技能與減傷技能。</p>`,`<p class="mute">The v4.0 card pool has 12 cards. The top-left number is the card's skill points, red at bottom-left is damage, blue is Block, and the gem at bottom-right is its attribute (red = Strength, yellow = Agility, blue = Technique). A Chain skill triggers when you play 1→2, 2→3 or 1→2→3 in a row. Every card also has an Attack Skill and a Block Skill.</p>`)}
  <div class="libgrid" id="libGrid"></div>
</div>`);
