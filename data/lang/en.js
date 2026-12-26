/* DICE FIGHT 英文版：遊戲資料的英文與介面文字對照表
   - 資料（卡牌、角色、劇情…）：英文模式時直接替換對應欄位（劇情與技能卡的英文同步在表格的英文欄）
   - 介面文字：I18N.en.text 是整句對照（中文 → 英文），I18N.en.re 是含數字或名稱的句型
   這個檔案在 data/ 與 core/ 之後載入。 */
if(typeof LANG!=='undefined'&&LANG==='en'){
/* ---------- 技能卡 ---------- */
const CARD_EN={
 k01:['Jab','Probe','The first card played this round: DMG +1','Parry','If this is your only block card this round: Block +2'],
 k02:['Step','Footwork','If you play 3+ cards this round: DMG +2','Sidestep','Block +2'],
 k03:['Focus','Gather','Your Action Points next round +1','Breathe','Recover 2 HP'],
 k04:['Sweep','Trip','If it deals damage: opponent\'s Action Points next round −1 (min 1)','Low Guard','If the opponent\'s stance is ✋: Block +3'],
 k05:['Straight','Breakthrough','If your stance is ✌️: DMG +2','Counterpunch','If the opponent\'s stance is ✌️: Block +2'],
 k06:['Side Kick','Mid Kick','If a Chain forms this round: DMG +2','Back Off','Draw 1 extra card next round'],
 k07:['Takedown','Grapple','If your stance is ✋: DMG +3','Clinch','Opponent\'s Action Points next round −1 (min 1)'],
 k08:['Guard','Steady','Recover 2 HP','Riposte','Opponent takes 2 damage'],
 k09:['Haymaker','Heavy Blow','This attack deals at least 4 damage (blocks can\'t push it below 4)','Best Defense','Opponent takes 4 damage'],
 k10:['Spin Kick','Momentum','If you won the attack by stance: DMG +2','Whirl','Draw 1 extra card next round'],
 k11:['Shoulder Throw','Throw','If it deals damage: opponent discards 1 random card','Reversal','Opponent\'s Action Points next round −1 (min 1)'],
 k12:['Iron Shoulder','Impact','Opponent\'s total Block next round −3','Rebound','Half of the blocked damage (rounded down) bounces back to the opponent']};
CARDS.forEach(c=>{const e=CARD_EN[c.id];if(e)[c.name,c.ps,c.pt,c.bs,c.bt]=e;});
ATTR.str.name='Strength';ATTR.agi.name='Agility';ATTR.tec.name='Technique';
/* ---------- 拳與升冪 ---------- */
TYPES.atk.name='Scissors';TYPES.grb.name='Paper';TYPES.def.name='Rock';
ascText=function(c){return c.asc==='none'?'None':c.asc==='draw'?`Draw ${c.av} extra card${c.av>1?'s':''} next round`:c.asc==='dmg'?`DMG +${c.av}`:`Point budget +${c.av}`;};
/* ---------- 角色與怪物 ---------- */
const CHAR_EN={
 hayate:['Hayate Akaba','Strength','Power Fist','When a Chain forms, that attack deals +5 extra damage'],
 rin:['Rin Aoga','Agility','Combo','When you win the attack by stance: point budget +2'],
 arashi:['Arashi','Technique','Insight','When stances tie and points are compared: point die +2'],
 gou:['Go Toutetsu','Strength','Iron Wall','When blocking: total Block +3 (once per round)'],
 akabane:['Red Wing','Strength','Power Fist','When a Chain forms, that attack deals +5 extra damage'],
 m_golem:['Rubble Golem','Monster','Rock Habit','Plays ✊ half the time'],
 m_hound:['Rift Hound','Monster','Hound\'s Pace','Mostly cycles ✌️ → ✋ → ✊'],
 m_ghost:['Mirror Ghost','Monster','Mirror','Often copies the fist you played last round'],
 m_guard:['Faceless Guard','Elite','Iron Guard','Has "Iron Wall" (Block +3); plays only ✊ below half HP'],
 m_cloud:['Dark Cloud','Monster','Steadfast','Plays ✊ 90% of the time'],
 m_shade:['Shade','Monster','Shifting','Alternates every round: ✌️ when split, ✊ when merged (follows the pattern about 80% of the time)'],
 m_lord:['Dark Lord','Boss','Layers','Total Block +3 when blocking; below 2/3 HP, plays the fist that beats your last one'],
 m_boss:['Broken Self','Boss','Collapse','Uses your Other Self\'s trait; below half HP it reads your hand']};
Object.entries(CHAR_EN).forEach(([id,[n,c,t,d]])=>{const o=CHAR[id];if(o){o.name=n;o.cls=c;o.trait=t;o.desc=d;}});
const OBS_EN={m_cloud:'Mostly plays ✊ (about 90%), sometimes random.',m_shade:'Alternates every round: ✌️ when split, ✊ when merged (about 80%).',m_lord:'Random above 2/3 HP; below 2/3 HP, plays the fist that beats your last one.'};
Object.assign(OBS_TEXT,OBS_EN);
/* ---------- 輔助技能、主角技能 ---------- */
const SKILL_EN={reroll:['Reroll','Roll the point die twice each round and keep the higher'],peek:['Insight','Each round, reveal 1 random card in the enemy\'s hand'],
 cheer:['Rally','Recover 2 HP at the end of each round'],predict:['Foresight','Each round, learn one fist the enemy won\'t throw'],
 focus:['Focus','Win the attack by stance: point budget +1']};
SKILLS.forEach(s=>{const e=SKILL_EN[s.id];if(e)[s.name,s.desc]=e;});
HERO_SKILLS.akabane.name='Observe';HERO_SKILLS.akabane.summary='See through the opponent\'s fist strategy for 3 rounds';
Object.assign(HERO_USE_TEXT,{rps:'during the RPS phase (before throwing)',play:'when attacking',block:'when blocking'});
/* ---------- 劇情 ---------- */
STORY_SPEAKERS['[主角]'].name='[Hero]';STORY_SPEAKERS['赤羽'].name='Red Wing';
const STORY_EN={
 P01:'The evening street looked the same as always. Crowds heading home, traffic lights at the crossing, ad jingles from the convenience store. Everything felt familiar.',
 P02:'…That\'s weird.',
 P03:'I stopped. The sign on the shop I had just passed didn\'t look the way I remembered. When I looked closer, it seemed like I had just remembered it wrong.',
 P04:'I\'ve been getting this feeling a lot lately. I walk the same road every day, but something always feels off.',
 P05:'The street was as busy as ever. Music spilled out of the shops, yet it sounded half a beat too slow.',
 P06:'Am I just tired…?',
 P07:'The sky slowly darkened. When I reached the street corner, the scene in front of me suddenly rippled like the surface of water.',
 P08:'!!!??????',
 P09:'I thought my eyes were playing tricks on me, but what I saw was real.',
 P10:'In an instant, darkness swallowed the street. The noise around me went silent, and it wasn\'t just the sound that was erased. The colors were stolen too.',
 P11:'All I could see was darkness, and eerie purple specks of light that looked like they could devour me.',
 P12:'Where… am I?',
 P13:'Not far away, the darkness churned. A strange black mass rose out of the void, shaped like a constantly shifting dark cloud. It had no clear face, but it radiated a suffocating malice, as if it were staring right at me.',
 P14:'What is that thing?',
 P15:'The black mass surged forward like a giant curtain, lunging at me. I wanted to run, but the darkness held my feet in place. Only one thought was left: I don\'t want to die!!!',
 P16:'Deep in my chest, something suddenly resonated. As if answering that desperate wish, a figure wrapped in light appeared in front of me and blocked the black mass just in time.',
 P17:'Get back!',
 P18:'Who… are you?',
 P19:'I could ask you the same. But more importantly, are you okay?',
 P20:'I\'m fine. It didn\'t touch me.',
 P21:'Good, you\'re not hurt. But that thing isn\'t letting us go yet.',
 P22:'Listen. I\'ll find a way to attack it. You back me up.',
 P23:'I have no idea what to do!',
 P24:'That\'s okay. Go with your gut. Let\'s survive this first move!',
 P25:'Don\'t be scared. Follow my lead and throw!',
 P26:'The black mass churned violently, then scattered as if it had lost its shape, melting into the surrounding darkness. Silence returned, leaving only my ragged breathing and the faint light of the figure beside me.',
 P27:'What was that?! Thank you.',
 P28:'I don\'t know either, but at least we\'re both alive.',
 P29:'So what do we do now? I want to go home.',
 P30:'I don\'t know where the exit is either. But the darkness here seems to be flowing in one direction. Let\'s follow it and see if we can find a way out.',
 P31:'The two of us followed the flow of the darkness. I realized this was actually a street I knew, only now it was ruined and crumbling.',
 P32:'Can we really get out? This darkness seems endless.',
 P33:'At least it\'s flowing forward. Careful. Looks like another one is coming!',
 P34:'Ahead, the darkness suddenly gathered into a long, thin shadow. It slid along the ground, splitting into several black tendrils, then merging back together the next moment, blocking our way.',
 P35:'Here it comes again… At least this time I know how to face it.',
 P36:'Don\'t let its movements fool you. Read its pattern and attack hard!',
 P37:'(Second battle)',
 P38:'After the black monster faded, the darkness ahead parted like a tide. An even deeper space slowly came into view, and in its center, a huge silhouette was writhing.',
 P39:'That thing up ahead… it\'s different from before.',
 P40:'Yeah. Much stronger. Careful! Looks like they won\'t give us a moment to breathe!',
 P41:'The flowing darkness slowly condensed into an enormous form. Unlike the monsters before, it didn\'t just gather and scatter. It looked like countless layers of darkness stacked together, and its devouring malice was far stronger than the last two.',
 P42:'Looks like if we beat it, we can get out of here!',
 P43:'(Boss battle)',
 P44:'The Dark Lord\'s form finally collapsed, and the vast darkness sank into the void as if its power had been drained. Not far away, a light appeared.',
 P45:'Is that… the exit?',
 P46:'Looks like it. Go, before it disappears!',
 P47:'I stepped into the light. The darkness closed quickly behind me, and the familiar sounds of the street returned. Before my vision cleared, I thought I saw a thin crack still hanging in the distant air.',
 P48:'Is all of that… really over?',
 P49:'For now, let\'s just get out of here. We\'ll figure out the rest later.',
 P50:'End of the Prologue: "Realm of the Rift".'};
STORY.prologue.forEach(r=>{if(STORY_EN[r[0]])r[6]=STORY_EN[r[0]];});
Object.assign(STORY_TIPS,{m_cloud:'It seems to love throwing ✊… play ✋ to beat it!',m_shade:'It keeps splitting and merging. Watch the pattern each round.',m_lord:'Its layers make it tough. Once it\'s hurt, watch out: it starts targeting you.'});
}
/* ---------- 介面文字（整句對照） ---------- */
if(typeof I18N!=='undefined'){
I18N.en.text={
 /* 共用 */
 '建議將手機橫放遊玩':'Rotate your phone to landscape for the best experience',
 '設定':'Settings','選單':'Menu','關閉':'Close','回到主畫面':'Back to Home','返回':'Back','開始':'Start','下一關':'Next',
 '🔇 音樂與音效：關（點一下開啟）':'🔇 Music & SFX: Off (tap to turn on)','🔊 音樂與音效：開（點一下關閉）':'🔊 Music & SFX: On (tap to turn off)',
 '音樂開關':'Music','靜音':'Mute',
 /* 主畫面 */
 '序章 裂隙之境':'Prologue: Realm of the Rift','平凡的傍晚，你墜入了黑暗虛無…':'An ordinary evening. You fall into a dark void…',
 '其他關卡':'Stages','出發!':'Go!','繼續!':'Continue!','卡牌資料':'Cards','規則':'Rules','更新紀錄':'Update Notes',
 '其他關卡即將開放':'More stages coming soon','從頭開始序章':'Restart the Prologue','✓ 已通關':'✓ Cleared',
 '異我・赤羽':'Other Self: Red Wing','要跟我並肩作戰嗎？':'Will you fight by my side?',
 '目前版本':'Current',
 /* 劇情 */
 '自動播放':'Auto','快轉':'Skip','對話紀錄':'Log','紀錄':'Log','關閉紀錄':'Close Log','自動':'Auto',
 '⚔ 點一下進入戰鬥':'⚔ Tap to start the battle','序章　完':'Prologue — End','「裂隙之境」・下一章即將開放':'"Realm of the Rift" · Next chapter coming soon',
 '感謝您的試玩，歡迎填寫遊戲問卷，':'Thank you for playing! Please fill out our survey —','讓我更有開發的方向與動力！':'it gives me direction and motivation to keep developing!',
 '填寫遊戲問卷':'Take the Survey','旁白':'Narrator',
 '擊敗魔王':'Defeat the boss','選擇一個輔助技能':'Choose a support skill','被動・本關持續生效':'Passive',
 '戰鬥失敗':'Battle Lost','下一句':'Next line',
 'HP 恢復':'HP Restored','剛剛真是千鈞一髮，不是嗎？':'That was a close call, wasn\'t it?','再挑戰一次':'Try Again','失敗':'Defeat','勝利':'Victory','敗北':'Defeat','點一下繼續':'Tap to continue',
 '赤羽':'Red Wing','赤羽 隼':'Hayate Akaba',
 /* 戰鬥 */
 '出拳':'Throw','行動':'Act','下一回合':'Next Round','清除':'Clear','發動':'Activate','戰鬥歷程':'Battle History',
 '攻擊':'Attack','防守':'Defend','攻擊方':'Attacker','防守方':'Defender','基礎攻擊':'Base ATK','基礎防禦':'Base DEF','點數骰':'Point die',
 '牌庫':'Deck','棄牌':'Discard','點數：已用 / 預算':'Points: used / budget','本回合姿態與點數':'This round\'s stance and points',
 '沒有手牌':'No cards in hand','沒有出牌':'No cards played','重擲':'Reroll','擲骰中':'Rolling','平手':'Tie','關閉提示':'Close tip',
 '選一張猜拳卡，再按「出拳」':'Pick a hand card, then press "Throw"','進攻：依序點選手牌，按「行動」':'Attack: tap cards in order, then press "Act"',
 '防守：對手已蓋牌，選擇減傷牌':'Defend: the opponent has played face-down. Choose block cards',
 '可出 1 張，或依升冪（1→2、2→3、1→2→3）出多張，減傷累加':'Play 1 card, or several in a Chain (1→2, 2→3, 1→2→3) to stack Block',
 '按「行動」承受這一擊':'Press "Act" to take the hit','平手！雙方都不能出牌':'Tie! Neither side can play cards',
 '克制！赤羽進攻':'Win by stance! Red Wing attacks','比點勝！赤羽進攻':'Higher points! Red Wing attacks','被克制！赤羽防守':'Beaten by stance! Red Wing defends','比點輸！赤羽防守':'Lower points! Red Wing defends',
 '姿態和點數都相同，這回合雙方都不出牌':'Same stance and points. Neither side plays this round',
 '放棄戰鬥，回到主畫面':'Give up and return to Home','繼續戰鬥':'Resume Battle','還沒有紀錄。':'No history yet.',
 '小心！牠的型態改變了，或許出拳的規則也變了。':'Careful! Its form changed. Its fist pattern may have changed too.',
 '主角技能說明':'Hero skill info','選牌不正確':'Invalid card selection',
 '多張減傷必須依升冪順序：1→2、2→3、1→2→3（到 3 之後可再接 1）':'Multiple block cards must form a Chain: 1→2, 2→3, 1→2→3 (after 3 you may follow with 1)',
 '特性「豪腕」':'Trait: Power Fist','豪腕':'Power Fist',
 /* 對戰前、獲勝畫面 */
 'VS':'VS','WIN':'WIN','STAGE CLEAR':'STAGE CLEAR',
 /* 卡牌資料 */
 '升冪':'Chain','出牌技能':'Attack Skill','減傷技能':'Block Skill','傷害':'DMG','減傷':'Block','點數':'Points',
 '剪刀':'Scissors','布':'Paper','石頭':'Rock'
};
/* ---------- 介面文字（含數字、名稱的句型） ---------- */
I18N.en.re=[
 [/^序章-(\d+)$/,'Prologue-$1'],
 [/^進度 (\d+)%・(.+) HP (\d+)\/(\d+)$/,'Progress $1% · $2 HP $3/$4'],
 [/^擊敗(.+)$/,'Defeated $1'],
 [/^發動中，還剩 (\d+) 回合$/,'Active: $1 round(s) left'],
 [/^計量表回復中（(\d+)\/(\d+)）$/,'Gauge recharging ($1/$2)'],
 [/^(.+)才能發動$/,'Can only be used $1'],
 [/^剩 (\d+) 回合$/,'$1 round(s) left'],
 [/^這回合牠會出「(.+)」$/,'This round it will throw "$1"'],
 [/^特性「(.+)」$/,'Trait: $1'],
 [/^輔助技能「(.+)」$/,'Support skill: $1'],
 [/^(.+)（本關持續生效）$/,'$1 (lasts for this stage)'],
 [/^主角技能：(.+)（點一下看說明）$/,'Hero skill: $1 (tap for details)'],
 [/^點數不足：已用 (\d+)，預算 (\d+)$/,'Not enough points: used $1, budget $2'],
 [/^防守：沒有點數 ≤ (\d+) 的牌，無法減傷$/,'Defend: no card with points ≤ $1. You can\'t block'],
 [/^・升冪 (.+) 成立$/,' · Chain $1 formed'],
 [/^本回合損血：(.+)$/,'Damage taken this round: $1'],
 [/^猜拳歷程（上：(.+)／下：(.+)，黃底為進攻方）$/,'RPS history (top: $1 / bottom: $2, yellow = attacker)'],
 [/^(.+) 詳細資訊$/,'$1 details'],
 [/^(\d+) 點$/,'$1'],
 [/^克 (.+)$/,'beats $1'],
 [/^(.+)　克制 (.+)（贏了成為進攻方）　｜　被 (.+) 克制（輸了成為防守方）　｜　出一樣的拳就比點數骰$/,'$1　beats $2 (win to attack)　|　loses to $3 (lose to defend)　|　same fist: compare point dice'],
 [/^　減傷 (\d+)　｜　減傷技能：(.+)$/,'　Block $1　|　Block Skill: $2'],
 [/^　傷害 (\d+)　｜　升冪：(.+)　｜　出牌技能：(.+)$/,'　DMG $1　|　Chain: $2　|　Attack Skill: $3'],
 [/^赤羽：「(.+)」$/,'Red Wing: "$1"'],
 [/^HP (\d+) \/ (\d+)$/,'HP $1 / $2'],
 [/^戰鬥 (\d+) \/ 3(.*)$/,'Battle $1 / 3$2'],
 [/^點數 (\d+)$/,'Points $1'],[/^傷害 (\d+)$/,'DMG $1'],[/^減傷 (\d+)$/,'Block $1'],
 [/^v([\d.]+)・更新紀錄$/,'v$1 · Update Notes']
];
}
