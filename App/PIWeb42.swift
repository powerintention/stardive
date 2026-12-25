enum PIWeb42 {
    static let script = #"""
;(()=>{
if(window.PIPilot42||!document.body)return
const $=id=>document.getElementById(id),norm=t=>String(t||'').normalize('NFD').replace(/[\u0300-\u036f]/g,'').toLowerCase().replace(/œ/g,'oe').replace(/[^a-z0-9]+/g,' ').trim()
const fields={base:'sjdbx',fmw:'sjframe',fonction:'sjfunction',ring:'sjry',node:'sjix',mode:'sjmx',slice:'sjsx'}
const rings=['1','2','3','4','4p5','5','6','7','8']
let nodes=[]
for(const s of document.scripts){
 const a=s.textContent
 if(!a.includes("const host='Master'"))continue
 const i=a.indexOf('list=['),j=a.indexOf('],dict=new Map(list.map',i)
 if(i<0||j<i||j-i>200000)continue
 try{nodes=JSON.parse(a.slice(i+5,j+1)).filter(n=>rings.includes(n.r)&&Number.isInteger(n.b)&&n.b>=1&&n.b<=8&&Array.isArray(n.out))}catch{}
 if(nodes.length)break
}
const dict=new Map(nodes.map(n=>[n.id,n]))
const current=()=>nodes.find(n=>n.r===rings[$('sjry')?.selectedIndex]&&n.b===$('sjix')?.selectedIndex+1)
function path(start,end){
 if(!start||!end)return []
 const q=[[start]], seen=new Set([start.id])
 for(const a of q){
  const last=a.at(-1)
  if(last===end)return a
  if(a.length>=8)continue
  for(const id of last.out){
   const n=dict.get(id)
   if(!n||seen.has(id))continue
   q.push([...a,n]);seen.add(id)
  }
 }
 return []
}
const host=document.createElement('div')
host.id='pilot42'
host.style.cssText='position:fixed;right:10px;top:max(10px,env(safe-area-inset-top));z-index:2147483646;font:15px/1.4 system-ui;text-align:left;max-width:95vw'
document.body.append(host)
const root=host.attachShadow({mode:'open'})
root.innerHTML=`<style>
*{box-sizing:border-box}button,select,input,textarea{font:inherit;font-size:16px;min-height:44px;background:#1a3347;color:#f5fbff;border:1px solid #42627c;border-radius:12px;padding:8px;min-width:0}button{cursor:pointer}button:active{background:#38607e}button:focus-visible{outline:2px solid #ffc37a}#tab,.accent{background:#89ebcd;color:#072e2c;font-weight:700}#tab{display:block;margin-left:auto;border-radius:24px;padding:7px 17px;box-shadow:0 6px 20px #0004}
article{width:min(380px,93vw);max-height:calc(90dvh - 60px);padding:15px;overflow:auto;overscroll-behavior:contain;color:#f1f8ff;background:#0b1c2b;border:1px solid #34516a;box-shadow:0 12px 40px #0005;border-radius:18px;margin-top:6px}
b,summary{color:#97f4d8}summary{cursor:pointer;padding:9px 0;font-weight:600}small{color:#aec9d9}p{overflow-wrap:anywhere;white-space:pre-line;margin:8px 0}textarea,select,input{width:100%;margin:5px 0}textarea{resize:vertical;min-height:70px}details{border-top:1px solid #2c4356;margin-top:10px}.row{display:flex;gap:6px;flex-wrap:wrap;margin:5px 0}.row>*{flex:1}#status{color:#ffe0a6}#hits button{display:block;width:100%;text-align:left;margin:5px 0}#note{height:160px}label{display:block;color:#bcd3df;font-size:14px}#trail{font-size:13px}</style>
<button id="tab" aria-expanded="false">✦ Pilote PI</button>
<article hidden><small>MASTER  /  42 · SESSION LOCALE</small>
<p><b id="where"></b></p><p id="trail"></p><p id="status" role="status">Choisis une destination ou écris une intention.</p>
<div class="row"><button id="next" class="accent">Suivant</button><button id="all">Parcours</button><button id="here">Contexte</button></div>
<label>Destination<select id="dest"><option value="">Choisir un Node</option></select></label>
<div class="row"><input id="cmd" aria-label="Commande" placeholder="Mode suivant"><button id="do">OK</button></div>
<details open><summary>4 🫐 Action · intention</summary>
<label>Pourquoi agir ?<textarea id="goal" maxlength="1600" placeholder="Mon intention…"></textarea></label>
<label>Contexte live · facultatif<input id="live" maxlength="500" placeholder="Situation, contrainte, lien vidéo…"></label>
<div class="row"><button id="action">Composer</button><button id="prompt">Créer un prompt</button></div>
</details>
<details id="fb"><summary>6 🍋 Feedback · observation</summary>
<label>Qu’as-tu constaté ?<textarea id="result" maxlength="800"></textarea></label>
<div class="row"><button id="ok">Réussi</button><button id="fail">Bloqué</button></div></details>
<details id="send"><summary>8 🟢 SHARE · brouillon</summary><small>Relis et retire les informations privées. Aucun envoi automatique.</small>
<textarea id="note" aria-label="Brouillon à relire"></textarea><div class="row"><button id="copy">Copier</button><button id="share">Partager…</button></div></details>
<details id="find"><summary>Répertoire de cette page</summary><input id="search" aria-label="Recherche" placeholder="Chercher un contrôle…"><small id="count"></small><div id="hits"></div></details>
<details><summary>Routine et journal</summary><small>La routine conserve l’intention et la destination pendant cette ouverture. Le contexte live sera effacé à la reprise.</small>
<div class="row"><button id="save">Mémoriser</button><button id="restore">Reprendre</button></div><p id="journal"></p></details>
<details><summary>Atelier PI · corrections</summary><small>Depuis la Sphère de cette copie. Vérifie le texte avant de le transférer.</small>
<button id="export">Exporter mes corrections</button><textarea id="json" readonly aria-label="Corrections"></textarea><select id="lessons" aria-label="Destinations corrigées"></select></details></article>`
const ui=id=>root.getElementById(id), box=root.querySelector('article')
function open(v=true){box.hidden=!v;ui('tab').setAttribute('aria-expanded',String(v))}
for(const n of nodes)ui('dest').add(new Option(n.key+' · '+n.label,n.id))
let route=[],step=0,routine=null,phase='préparer',receipt=null,feedback=null,history=[],stamp='',latest=''
function context(){
 const dimensions={}
 for(const [k,id] of Object.entries(fields)){
  const e=$(id);dimensions[k]=e?.selectedOptions?.[0]?.textContent?.trim()||'—'
 }
 return {node:current()?.key||'—',dimensions,goal:ui('goal').value.trim(),live:ui('live').value.trim(),dest:dict.get(ui('dest').value)?.key||''}
}
function signature(){return JSON.stringify(context())}
function render(){
 cargoView()
 const c=context()
 ui('where').textContent=c.node+' · '+(current()?.label||'HTML')+' · '+phase
 ui('trail').textContent=Object.entries(c.dimensions).map(([k,v])=>k+' '+v).join(' · ')+(route.length?'\n'+route.map((n,i)=>i===step?'['+n.key+']':n.key).join(' → '):'')
 ui('journal').textContent=history.slice(-12).reverse().join('\n')
}
function tell(t,record=false){
 latest=t;ui('status').textContent=t
 if(record){history.push(new Date().toLocaleTimeString('fr-FR')+' · '+(current()?.key||'—')+' · '+t);history=history.slice(-100)}
 render();return t
}
function reset(){receipt=null;feedback=null;ui('result').value='';ui('note').value='';phase='préparer';route=[];step=0;stamp=''}
function plan(){
 reset()
 route=path(current(),dict.get(ui('dest').value))
 if(!route.length)return tell('Destination ou graphe indisponible.')
 stamp=signature()
 phase=route.length>1?'trajet':'action'
 return tell(route.length>1?(route.length-1)+' mouvement(s) préparé(s).':'Déjà au Node demandé.',true)
}
function select(k,i){
 const e=$(fields[k])
 if(!e||e.disabled||!e.options[i]||e.options[i].disabled)return false
 e.selectedIndex=i;e.dispatchEvent(new Event('change',{bubbles:true}))
 return e.selectedIndex===i
}
function advance(){
 if(!route.length||step+1>=route.length)return tell('Choisis une destination pour le prochain Node.')
 const a=current(),b=route[step+1]
 if(stamp!==signature()||a!==route[step]||!a.out.includes(b.id)){reset();return tell('Contexte modifié. Recalcule le parcours.')}
 if(!select('ring',rings.indexOf(b.r))||!select('node',b.b-1)||current()!==b){reset();return tell('Transition non confirmée. Parcours interrompu.')}
 step++;stamp=signature();phase=step===route.length-1?'action':'trajet'
 return tell(b.key+' · '+b.label+' · '+step+'/'+(route.length-1),true)
}
function execute(kind){
 const c=context()
 if(phase==='trajet')return tell('Termine le trajet avant cette action.')
 if(!c.goal)return tell('Écris ton intention avant de lancer cette action.')
 if(receipt&&receipt.key===signature()&&receipt.kind===kind)return tell('Déjà exécuté. Donne ton feedback.')
 let evidence
 if(kind==='composer'){
  const input=$('sjgoal44'),button=$('sjask44'),target=$('sjhub44')
  if(!input||!button||button.disabled||!target)return tell('Composition indisponible dans cette variante.')
  const old=target.firstElementChild
  input.value=[c.goal,c.live].filter(Boolean).join('\n')
  input.dispatchEvent(new Event('input',{bubbles:true}));button.click()
  if(!target.firstElementChild||target.firstElementChild===old||target.hidden)return tell('Composition non confirmée. Vérifie la Master.')
  evidence='Composition affichée · '+target.textContent.trim().slice(0,120)
 }else{
  evidence='Objectif : '+c.goal+'\nContexte : '+(c.live||'à préciser')+'\nNode : '+c.node+' · '+Object.values(c.dimensions).join(' / ')+'\nPropose une action mesurable, sa preuve et le prochain Node justifié.'
  ui('note').value=evidence;ui('send').open=true
 }
 receipt={key:signature(),kind,evidence,at:new Date().toISOString(),context:c};feedback=null;phase='feedback'
 ui('fb').open=true
 return tell(kind==='composer'?'Composition affichée. Quel résultat observes-tu ?':'Prompt préparé dans SHARE.',true)
}
function report(ok){
 if(!receipt||receipt.key!==signature())return tell('Action absente ou contexte modifié. Vérifie avant de noter.')
 feedback={ok,note:ui('result').value.trim(),at:new Date().toISOString()}
 phase=ok?'partager':'réviser';ui('note').value=''
 return tell((ok?'Réussi':'Bloqué')+' · '+feedback.note,true)
}
function draft(){
 if(!receipt||!feedback||receipt.key!==signature())return tell('Il faut une action et un feedback dans le même contexte.')
 const c=receipt.context
 ui('send').open=true
 ui('note').value=['PILOES · '+receipt.at,c.goal,c.live,c.node+' · '+Object.values(c.dimensions).join(' / '),receipt.evidence,(feedback.ok?'Réussi':'Bloqué')+' · '+feedback.note,feedback.at].filter(Boolean).join('\n')
 phase='relecture';return tell('Brouillon préparé. Relis avant tout partage.',true)
}
function items(){
 return Array.from(document.querySelectorAll('button,select,textarea,input:not([type=hidden]),a[href],summary,h1,h2,h3,[role=button]')).filter(e=>!host.contains(e)).map(e=>({e,name:(e.getAttribute('aria-label')||e.labels?.[0]?.firstChild?.textContent||e.getAttribute('placeholder')||(e.matches('button,summary,h1,h2,h3,a')?e.textContent:'')||e.id||'').trim().slice(0,120)}))
}
function locate(query){
 const all=items(),key=norm(query)
 const found=all.filter(x=>x.name&&norm(x.name).includes(key))
 ui('find').open=true;ui('hits').replaceChildren()
 ui('count').textContent=found.length+' sur '+all.length+' repères · page courante, hors contenus intégrés'
 for(const x of found){
  const b=document.createElement('button');b.textContent=x.name+(x.e.id?' · '+x.e.id:'')
  b.onclick=()=>{
   for(let p=x.e.parentElement;p;p=p.parentElement)if(p.tagName==='DETAILS')p.open=true
   if(!x.e.isConnected||!x.e.getClientRects().length)return tell('Repère masqué. Ouvre son module.')
   open(false);x.e.scrollIntoView({block:'center'});x.e.animate?.([{outline:'4px solid #ffbc54'},{outline:'4px solid transparent'}],2000)
  }
  ui('hits').append(b)
 }
 if(key&&found.length===1){ui('hits').children[0].click();if(box.hidden)return tell('Repère localisé · '+found[0].name)}
 return tell(found.length+' repère(s). Touche un résultat pour le localiser.')
}
const modules={
 'memoire des paths':['pathsBtn23','paths23'],'memoire des builds':['build40','lab40'],'podcast':['cast41','pod41'],'episodes':['loop42','cycle42'],'portefeuille':['rsi43','cycle42'],'activites':['multi38','mix38'],'maintenant':['now29','focus29'],'guide':['guide28','guideView28'],'memoire collaborative':['mem21','memory21'],'conseil des 11':['board19','council'],'connexions':['reg16','registry'],'quetes':['hubBtn','hub'],'croiser les ressources':['multiBtn','multi'],'decouper une ressource':['sliceBtn','slice13'],'conjuguer les fmw':['composeBtn','compose'],'radar':['radar','pro'],'prevu et vecu':['learn33','review33'],'quatre dimensions':['go25','four25'],'historique':['history44','hub44'],'fil de l intention':['trail30','scene30']
}
let moduleName=''
function visit(key){
 const ids=modules[key]
 if(!ids)return locate(key)
 const btn=$('sj'+ids[0]),dest=$('sj'+ids[1])
 if(!btn||btn.disabled||!dest)return tell('Module indisponible sur cette page.')
 if(dest.hidden||!dest.getClientRects().length)btn.click()
 const target=$('sj'+ids[1])
 if(!target||target.hidden||!target.getClientRects().length)return tell('Ouverture non confirmée. Ouvre la section Master.')
 target.scrollIntoView({block:'start'});moduleName=key;open(false);return tell('Module visible · '+key,true)
}
const cargo=document.createElement('details')
cargo.innerHTML=`<summary>3 🍇 Resources · A → B</summary>
<small>Texte, JSON ou fichier. Les transferts restent dans cette session. Utilise Partager pour en conserver une copie.</small>
<label>Message ou données<textarea id="payload" maxlength="100000" placeholder="Colle du texte ou un objet JSON"></textarea></label>
<div class="row"><button id="take">Prendre ici</button><button id="takeGoal">Prendre l’intention</button><button id="takeNote">Prendre le brouillon</button></div>
<p id="carry"></p><div class="row"><button id="deliver">Déposer ici</button><button id="empty">Détacher</button></div>
<label>Ressources du Node<select id="inbox"></select></label>
<div class="row"><button id="relay">Reprendre</button><button id="read">Lire</button><button id="use">Vers l’intention</button><button id="resourceShare">Vers SHARE</button></div>
<small id="preview"></small>`
ui('goal').parentElement.parentElement.before(cargo)
const deposits=new Map()
let packet=null,seq=0
function cargoView(){
 const key=current()?.key||'page'
 ui('carry').textContent=packet?packet.name+' · '+packet.from+' → '+key+' · '+packet.size+' octets':'Aucune ressource en transit'
 const rows=deposits.get(key)||[],list=ui('inbox'),old=list.value
 list.replaceChildren()
 for(const p of rows)list.add(new Option(p.name+' · de '+p.from,String(p.id)))
 if(rows.length)list.value=rows.some(p=>String(p.id)===old)?old:String(rows.at(-1).id)
}
function take(text,name='Message',size=0,token=''){
 if(typeof text!=='string'||(!text.trim()&&!token)||text.length>100000)return tell('Ressource vide ou trop longue.')
 if(text.trim()&&(/^[\[{]/.test(text.trim())||name.toLowerCase().endsWith('.json'))){
  try{JSON.parse(text);if(name==='Message')name='JSON'}catch{return tell('JSON invalide. Vérifie les données.')}
 }
 if(packet)return tell('Une ressource est déjà en transit. Dépose-la ou détache-la.')
 packet={id:++seq,from:current()?.key||'page',name,text,size:size||new TextEncoder().encode(text).length,token,when:new Date().toISOString()}
 cargo.open=true;cargoView();return tell('En transit · '+name,true)
}
function deposit(){
 if(!packet)return tell('Choisis une ressource.')
 const key=current()?.key||'page',rows=deposits.get(key)||[]
 if(rows.some(p=>p.id===packet.id))return tell('Déjà présent sur ce Node.')
 if(Array.from(deposits.values()).reduce((a,r)=>a+r.length,0)>=64)return tell('Limite de 64 dépôts pour cette session.')
 rows.push({...packet,to:key,at:new Date().toISOString()});deposits.set(key,rows)
 const name=packet.name;packet=null;cargo.open=true;cargoView();ui('inbox').value=String(rows.at(-1).id)
 return tell(name+' · déposé sur '+key,true)
}
function selected(){return (deposits.get(current()?.key||'page')||[]).find(p=>String(p.id)===ui('inbox').value)}
function consume(op){
 const p=selected()
 if(!p)return tell('Aucune ressource sélectionnée sur ce Node.')
 if(op==='relay'){
  if(packet)return tell('Détache la ressource en transit avant de reprendre celle-ci.')
  return take(p.text,p.name,p.size,p.token)
 }
 if(!p.text.trim()&&p.token)return tell('Fichier original · utilise 3 Resources dans Stardive puis Partager le fichier.')
 if(op==='use'){
  if(p.text.length>1600||ui('goal').value.trim())return tell('Libère l’intention et limite le texte à 1 600 caractères.')
  ui('goal').value=p.text;ui('goal').oninput()
 }else if(op==='share'){
  ui('send').open=true;ui('note').value=p.text
 }else{ui('payload').value=p.text;cargo.open=true}
 return tell(p.name+' · '+p.from+' → '+p.to,true)
}
ui('take').onclick=()=>take(ui('payload').value)
ui('takeGoal').onclick=()=>take(ui('goal').value,'Intention')
ui('takeNote').onclick=()=>take(ui('note').value,'Brouillon')
ui('deliver').onclick=deposit
ui('empty').onclick=()=>{packet=null;cargoView();tell('Ressource détachée.')}
ui('relay').onclick=()=>consume('relay')
ui('read').onclick=()=>consume('read')
ui('use').onclick=()=>consume('use')
ui('resourceShare').onclick=()=>consume('share')
function extraction(){
 const p=selected()
 return {version:1,context:context(),actionContext:receipt?.context||null,feedback,action:receipt?.evidence||'',draft:ui('note').value,resource:p||null,transit:packet?.name||null,journal:history.slice(-12)}
}

function run(raw){
 const q=norm(raw).replace(/^pilote /,'')
 open()
 if(q.startsWith('ouvre '))return visit(q.slice(6))
 if(['prends la ressource','prends le message'].includes(q))return take(ui('payload').value)
 if(q==='prends le brouillon')return take(ui('note').value,'Brouillon')
 if(q==='prends l intention')return take(ui('goal').value,'Intention')
 if(['depose ici','depose la ressource','livre ici'].includes(q))return deposit()
 if(q==='reprends la ressource')return consume('relay')
 if(q==='lis la ressource')return consume('read')
 if(q==='prepare la ressource')return consume('share')
 if(q==='transporte la ressource'){
  if(!packet||!route.length||step+1>=route.length||stamp!==signature())return tell('Prépare le trajet et prends la ressource.')
  const target=route.at(-1)
  run('parcours master')
  if(!route.length||current()!==target)return tell('Trajet interrompu. Ressource conservée en transit.')
  return deposit()
 }
 if(['suivant','suivante','enchaine','etape suivante','passe a la suite','continue'].includes(q)){
  if(phase==='trajet')return advance()
  if(phase==='feedback'){ui('fb').open=true;return tell('Quel résultat as-tu observé ? Dis « réussi » ou « bloqué ».')}
  if(phase==='partager')return draft()
  if(phase==='action'||phase==='préparer')return execute('composer')
  return tell('Vérifie le résultat et choisis la suite.')
 }
 if(['prochain node','node suivant','va au prochain node','noeud suivant','va au prochain noeud','prochain noeud'].includes(q))return advance()
 if(q==='parcours master'||q==='deroule le parcours'){
  if(step+1>=route.length)return tell('Prépare le trajet.')
  while(step+1<route.length){const i=step;advance();if(!route.length||step===i)break}
  return latest
 }
 if(['contexte','ou suis je','pourquoi','bilan'].includes(q)){
  const c=context();return tell([new Date().toLocaleString('fr-FR'),c.node,moduleName,phase,c.goal,c.live,c.dest?'Cible '+c.dest:''].filter(Boolean).join(' · '))
 }
 if(['action','compose','composer','lance mon intention'].includes(q))return execute('composer')
 if(['prompt','cree un prompt','creer un prompt'].includes(q))return execute('prompt')
 if(['reussi','ca a marche','feedback positif'].includes(q))return report(true)
 if(['bloque','echec','feedback negatif'].includes(q))return report(false)
 if(['partage','share','prepare le partage','preparer le partage'].includes(q))return draft()
 if(q==='memorise la routine'){routine={goal:ui('goal').value,dest:ui('dest').value};return tell('Routine gardée pour cette session.')}
 if(q==='reprends la routine'&&routine){reset();ui('goal').value=routine.goal;ui('live').value='';ui('dest').value=routine.dest;return routine.dest?plan():tell('Routine reprise. Actualise le contexte.')}
 if(['descends','remonte'].includes(q)){open(false);window.scrollBy(0,innerHeight*(q==='descends'?0.7:-0.7));return q}
 if(q.startsWith('cherche ')){ui('search').value=q.slice(8);return locate(q.slice(8))}
 const m=q.match(/^(base|fmw|fonction|ring|node|mode|slice) (suivant|suivante|precedent|precedente|\d+)$/)
 if(m){
  if(m[1]==='node')return tell('Utilise une destination reliée au Node courant.')
  const el=$(fields[m[1]])
  if(!el)return tell('Sélecteur indisponible.')
  const i=/^\d+$/.test(m[2])?Number(m[2])-1:el.selectedIndex+(m[2].startsWith('s')?1:-1)
  if(!select(m[1],i))return tell('Limite ou sélection indisponible.')
  reset();return tell(m[1]+' · '+context().dimensions[m[1]],true)
 }
 const code=q.replace(/^(va a |destination |va au node )/,'').replace(/ /g,'')
 const z=nodes.find(x=>x.key===code)
 if(z){ui('dest').value=z.id;return plan()}
 return tell('Commande inconnue. Essaie « contexte », « cherche » ou « étape suivante ».')
}
ui('tab').onclick=()=>{open(box.hidden);render()}
ui('dest').onchange=plan
ui('goal').oninput=ui('live').oninput=()=>{reset();if(ui('dest').value)plan();else render()}
ui('search').oninput=()=>locate(ui('search').value)
ui('do').onclick=()=>{run(ui('cmd').value);ui('cmd').value=''}
ui('cmd').onkeydown=e=>{if(e.key==='Enter')ui('do').click()}
for(const [k,q] of Object.entries({next:'suivant',all:'parcours master',here:'contexte',action:'compose',prompt:'prompt',ok:'réussi',fail:'bloqué',save:'mémorise la routine',restore:'reprends la routine'}))ui(k).onclick=()=>run(q)

const prepare=document.createElement('button');prepare.textContent='Préparer le bilan';prepare.onclick=draft;ui('note').before(prepare)
ui('copy').onclick=async()=>{try{await navigator.clipboard.writeText(ui('note').value);tell('Copié.')}catch{ui('note').select();tell('Texte sélectionné. Copie-le manuellement.')}}
ui('share').onclick=async()=>{if(!ui('note').value.trim())return tell('Brouillon vide.');try{await navigator.share({text:ui('note').value});tell('Retour du partage.')}catch{tell('Partage annulé ou indisponible. Utilise Copier.')}}
ui('export').onclick=()=>{
 let rows=[]
 try{rows=JSON.parse(localStorage.getItem('pi.semantic911.Master')||'[]').slice(0,32).filter(x=>typeof x.text==='string'&&nodes.some(n=>n.key===x.node)).map(x=>({text:x.text.slice(0,1400),node:x.node}))}catch{}
 ui('json').value=JSON.stringify(rows);ui('json').select()
 ui('lessons').replaceChildren(new Option('Choisir une correction',''))
 for(const r of rows)ui('lessons').add(new Option(r.node+' · '+r.text.slice(0,65),r.node))
 tell(rows.length+' corrections de cette session ou de ce navigateur.')
}
ui('lessons').onchange=()=>run(ui('lessons').value)
ui('goal').value=$('sjgoal44')?.value||''
if($('sky41'))$('sky41').style.display='none'
window.PIPilot42={run,path,context,take,extraction}
render()
})()
"""#
}
