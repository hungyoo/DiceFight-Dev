/* DICE FIGHT 資料檔：角色與魔物：異我（舊版對戰用的四位）、基礎攻防、魔物資料、觀察說明
   這裡只放資料，規則與畫面程式不寫在這裡。 */
const CHARS=[
 {id:'hayate',name:'赤羽 隼',color:'#e02434',cls:'力量',trait:'豪腕',desc:'升冪成立時，這一串攻擊額外 +5 傷害'},
 {id:'rin',name:'蒼牙 凜',color:'#1f5fd6',cls:'敏捷',trait:'連擊',desc:'靠姿態克制成為進攻方時，出牌預算 +2'},
 {id:'arashi',name:'翠嵐',color:'#14946b',cls:'技巧',trait:'洞察',desc:'姿態相同比點數時，點數骰 +2'},
 {id:'gou',name:'橙鐵 剛',color:'#e07a1f',cls:'力量',trait:'鐵壁',desc:'減傷時，減傷合計 +3（每回合一次）'}];
const BASE_STATS={akabane:{atk:5,def:5},m_cloud:{atk:2,def:1},m_shade:{atk:2,def:1},m_lord:{atk:3,def:3}};
/* ====== 冒險模式：怪物、出拳習慣、本體輔助技能 ====== */
const MONSTERS=[
 {id:'m_golem',name:'碎石魔像',color:'#7b6a56',cls:'怪物',trait:'岩之習慣',desc:'有一半機率出 ✊',hp:30,habit:'rock',deck:{k01:2,k02:3,k04:3,k05:3,k08:3,k09:2,k12:2}},
 {id:'m_hound',name:'裂隙獵犬',color:'#b8371f',cls:'怪物',trait:'獵犬步調',desc:'大多依序出 ✌️ → ✋ → ✊，不斷循環',hp:24,habit:'cycle',deck:{k01:3,k04:3,k05:3,k07:3,k06:2,k11:1,k02:2}},
 {id:'m_ghost',name:'鏡面幽靈',color:'#6b5bd6',cls:'怪物',trait:'鏡像',desc:'常常模仿你上一回合出的拳',hp:26,habit:'mirror',deck:{k01:3,k02:3,k03:2,k05:3,k06:3,k10:2}},
 {id:'m_guard',name:'無面守衛',color:'#3b4a5a',cls:'菁英',trait:'鐵壁守勢',desc:'擁有「鐵壁」（減傷 +3）；HP 剩一半以下時只出 ✊',hp:36,habit:'guard',as:'gou',deck:{k02:3,k05:2,k08:3,k09:2,k12:2,k06:3,k04:2}},
 {id:'m_cloud',name:'黑雲魔物',color:'#2b2733',cls:'怪物',trait:'堅定',desc:'有 90% 機率出 ✊',hp:20,habit:'rock90',deck:{k01:4,k02:4,k03:4,k08:3}},
 {id:'m_shade',name:'影觸',color:'#3a2f4a',cls:'怪物',trait:'分裂/聚合',desc:'每回合交替：分裂時出 ✌️、聚合時出 ✊（約 80% 照規律）',hp:26,habit:'alt',deck:{k04:3,k05:3,k07:3,k06:3,k01:2,k02:2}},
 {id:'m_lord',name:'黑暗魔王',color:'#14111a',cls:'魔王',trait:'層疊之軀',desc:'減傷時合計 +3；HP 剩 2/3 以下時，改出能克制你上一回合的拳',hp:48,habit:'lord',as:'gou',deck:{k01:2,k03:2,k05:3,k07:2,k08:2,k09:2,k10:2,k12:2,k06:2}},
 {id:'m_boss',name:'崩壞的自己',color:'#1d1d24',cls:'魔王',trait:'崩壞',desc:'使用你的異我的特性；HP 剩一半以下時會讀你的手牌出拳',hp:46,habit:'boss',deck:{k01:3,k03:2,k04:2,k05:3,k07:3,k09:2,k10:2,k11:1,k12:1,k08:2}}];
const OBS_TEXT={m_cloud:'大多出 ✊（約 90%），偶爾亂出。',m_shade:'每回合交替：分裂時出 ✌️、聚合時出 ✊（約 80% 照規律）。',m_lord:'HP 在 2/3 以上時隨機出拳；降到 2/3 以下後，改出能克制你上一回合的拳。'};
