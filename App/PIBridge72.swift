import Foundation
// Apply only to the temporary local copy. No paths, index entries or user tasks are bundled.
enum PIBridge72 {
    static func prepare(_ original:Data)->Data {
        guard let tail=original.range(of:Data("function createFlow130(adapter){".utf8),options:.backwards),
              original.range(of:Data("window.piFusion72=".utf8),in:tail.lowerBound..<original.endIndex)==nil else{return original}
        let changes:[(String,String)]=[
(#"""
const userName132=()=>user132.value.trim()
"""#,#"""
const userName132=()=>user132.value.trim()
window.piTutor72={user:userName132,recall:q=>tutor.recall(userName132(),q),rows:(q,n=0,u=userName132())=>tutor.rows(u,q,n)}
"""#),
(#"""
p.log.push({ctx:r.ctx,refs:r.refs,at:r.at,trail:r.trail,review:r.review})
"""#,#"""
p.log.push({ctx:r.ctx,refs:r.refs,at:r.at,trail:r.trail,review:r.review})
   if(r.fusion72!==undefined){
    const t=r.fusion72
    if(!t||typeof t.key!=='string'||!t.key||t.key.length>64||typeof t.body!=='string'||!t.body.trim()||t.body.length>5400||p.log.some(x=>x.fusion72?.key===t.key))throw Error('Bilan invalide ou dupliqué.')
    p.log.at(-1).fusion72={key:t.key,body:t.body}
   }
"""#),
(#"""
  for(const ref of row.refs){
"""#,#"""
  if(row.fusion72){
   const f=component('section',report)
   component('small',f,'FloW · bilan local déclaré · à vérifier')
   component('p',f,row.fusion72.body)
   makeButton(f,'Copier le bilan au fil',()=>send('FloW · '+step[0],row.fusion72.body.slice(0,780)))
   makeButton(f,'Retirer ce bilan',()=>{if(confirm('Retirer ce bilan du parcours ?')){pause();delete row.fusion72;draw(i);save()}})
  }
  for(const ref of row.refs){
"""#),
(#"""
 job=engine.create(goal.value,must.value,'',plan.value,start.value,true)
"""#,#"""
// Bind the native loop to one exact revision. Screen text never selects a device action.
// Local exercise. The two actors are filled exclusively by the user.
function draftActors73(text) {
 const t=text.trim().normalize('NFC').replace(/^pilote[,\s]+/iu,'').replace(/^brouillon[,\s]+/iu,'')
 const a=t.match(/^([\p{L}][\p{L}'’-]{1,39})\s+(?:doit\s+rembourser|rembourse)\s+([\p{L}][\p{L}'’-]{1,39})(?:[.,!]\s*|$)/iu)
 if(!a||a[1].toLowerCase()===a[2].toLowerCase()||/(?:rembours|annul|corrig|inverse|finalement|plutôt|erreur|sauf|condition|sauf|autorise|sinon|contredi)/iu.test(t.slice(a[0].length)))return null
 return {payer:a[1],payee:a[2]}
}
const offer73=text=>{
 const a=draftActors73(text)
 if(!a||text.length>700||text.includes('\0'))return ''
 goal.value=text;must.value='E03 · Brouillon local uniquement. Aucun paiement, aucune communication externe. Vérifier les deux rôles et interrompre au moindre doute.'
 plan.value='r1b1 | FarMa | conservation du Sens\nr4b4 | FloW | '+a.payer+' rembourse '+a.payee+'\nr6b6 | FarM | vérification preuve source'
 live.value='procédure remboursement'
 config.open=true;holder.hidden=false;main.scrollTop=0
 banner.textContent='Proposition à confirmer · '+a.payer+' → '+a.payee
 return 'OK'
}
makeButton(configNav,'Préparer E03',()=>{
 if(!offer73(goal.value))throw Error('Écris une relation unique, de la forme A doit rembourser B, avec deux prénoms. Relis toute la consigne.')
 const a=draftActors73(goal.value)
 if(!confirm('Sens vérifié ? Débiteur · '+a.payer+' → Bénéficiaire · '+a.payee+'. Brouillon privé sans paiement ni envoi.'))return
 if(job.log.length&&!confirm('Nouvelle mission E03 ? Copie le parcours en cours avant de le remplacer.'))return
 pause();job=engine.create(goal.value,must.value,live.value,plan.value,start.value,true)
 job.exercise73=true;saveOn=false
 engine.tick(job);engine.tick(job)
 draw(1);config.open=false
 banner.textContent='E03 · utilise une carte de test dans Labo ou une capture iCTRL autorisée, puis FloW → Mission.'
})
component('p',config,'E03 · Dans Intention permanente, saisis la phrase « A doit rembourser B » avec deux prénoms. Préparer E03 propose un brouillon privé. L’image de test doit porter une seule phrase du même type. Revois chaque sens toi-même.')
window.piOffer73=offer73


makeButton(configNav,'Nouvelle révision',()=>{
 if(!confirm('Repartir des champs actuels avec un numéro de révision supérieur et sans validation héritée ?'))return
 pause()
 const next=engine.create(goal.value,must.value,live.value,plan.value,start.value,job.sim)
 next.uid=job.uid;next.rev=job.rev+1
 if(job.exercise73)throw Error('Pour cet exercice, utilise Préparer E03 afin de revérifier les deux rôles.')
 job=next;saveOn=false;draw()
})
const seat72={pending:null,last:null}
const frame72=()=>{
 const i=which,r=job.log[i]
 if(!r||r.review<0||r.ctx!==job.contexts.length-1||r.fusion72)return null
 const [node,role,query]=job.stages[i]
 const refs=r.refs.map(p=>engine.excerpt(p).slice(0,320))
 const user=window.piTutor72?.user()||''
 const personal=window.piTutor72?.recall(query)
 if(personal)refs.unshift(engine.excerpt([personal.id,personal.start]).slice(0,320))
 const party=job.exercise73&&i===1?draftActors73(job.goal):null
 if(job.exercise73&&(i!==1||!party||query!==party.payer+' rembourse '+party.payee))return null
 return {uid:job.uid,rev:job.rev,revision:r.ctx,payer:party?.payer,payee:party?.payee,version:job.version,goal:job.goal,must:job.must,context:job.contexts[r.ctx],node,role,query,at:r.at,step:i+1,total:job.stages.length,user,refs:[...new Set(refs)],trail:r.trail,sim:job.sim}
}
const exact72=()=>JSON.stringify([frame72(),gen,job.plan,job.log.length,job.contexts,job.log[which]?.review])
window.piFusion72=(op,key,arg='')=>{
 if(typeof key!=='string'||!key||key.length>64||typeof arg!=='string'||arg.length>(op==='resume'?250000:5400))return ''
 if(op==='offer')return offer73(arg)
 if(op==='resume' && key==='restore' && arg){
  if(job.log.length)return ''
  return engine.decode(arg).then(p=>{if(job.log.length)return '';load(p);return 'OK'}).catch(()=>'')
 }
 if(op==='checkpoint'){
  const p=seat72.last
  if(p?.key!==key||p.job!==job||p.text!==engine.pack(job))return ''
  return engine.encode(job)
 }
 if(op==='peek'){
  if(job.log[which]?.fusion72 && !running && which+1<job.stages.length){
   if(job.log[which+1]||engine.tick(job)){draw(which+1);save()}
  }
  return JSON.stringify(frame72()||{})
 }
 if(op==='start'||op==='next'){
  if(op==='next'){
   const prev=seat72.last
   if(!prev||prev.key!==arg||prev.job!==job||prev.gen!==gen||which!==prev.i||job.log[which]?.fusion72?.key!==arg||prev.text!==engine.pack(job)||prev.user!==window.piTutor72?.user())return ''
   if(which+1>=job.stages.length)return 'END'
   if(!job.log[which+1]&&!engine.tick(job))return engine.due(job)==='Échéance passée'?'END':'WAIT'
   seat72.last=null
   draw(which+1);save()
  }
  pause('FloW · analyse de cette étape')
  const frame=frame72()
  if(!frame)return ''
  seat72.pending={key,job,text:exact72(),i:which}
  return JSON.stringify(frame)
 }
 if(op==='read'){
  const p=seat72.last
  return p?.key===key&&p.job===job&&p.gen===gen?job.log[p.i]?.fusion72?.body||'':''
 }
 if(op==='confirm'){
  const p=seat72.last
  return p?.key===key&&p.job===job&&job.log[p.i]?.fusion72?.body===arg?'OK':''
 }
 const p=seat72.pending
 if(!p||key!==p.key||p.job!==job||p.i!==which||p.text!==exact72()||!frame72())return ''
 if(op==='search'){
  if(!arg.trim()||arg.length>260)return ''
  const rows=window.piTutor72?.rows(arg)||index131.scan(arg,0)
  return JSON.stringify(rows.slice(0,3).map(x=>engine.excerpt([x.id,x.start]).slice(0,310)))
 }
 if(op!=='commit'||!arg.trim())return ''
 if(job.exercise73){
  const names=draftActors73(job.goal)
  if(!names||!arg.includes('Débiteur · '+names.payer+'\nBénéficiaire · '+names.payee+'\nAucun paiement ni envoi.'))return ''
 }
 const r=job.log[which]
 if(job.log.some(x=>x.fusion72?.key===key))return ''
 r.fusion72={key,body:arg}
 if(engine.pack(job).length>248000){delete r.fusion72;return ''}
 seat72.pending=null
 seat72.last={key,job,gen,i:which,text:engine.pack(job),user:window.piTutor72?.user()}
 draw(which);save()
 banner.textContent='FloW · bilan à relire sur cette étape.'
 return 'OK'
}
component('p',explain,'FloW 76 · choisis une étape lue et ouvre le volet natif FloW → Mission. Le bilan reste dans la copie compacte. Relis le texte avant toute validation.')


 job=engine.create(goal.value,must.value,'',plan.value,start.value,true)
"""#),
(#"""
⏳ Path Sequence · 7 jours
"""#,#"""
⏳ Path Sequence · 7 jours · FloW 76
"""#),
(#"""
window.piRead131=function(q,doc){
"""#,#"""
window.piRead131=function(q,doc,u){
"""#),
(#"""
 const rows=index131.scan(q,n,3)
"""#,#"""
 const rows=window.piTutor72?window.piTutor72.rows(q,n,u).slice(0,3):index131.scan(q,n,3)
"""#),
(#"""
 const key=q=>(ordered(q)?words(q):words(q).sort()).join(' ')+guard(q)
"""#,#"""
 const key=q=>JSON.stringify([tokens76(q),guard(q)])
"""#),
(#"""
   if(substitution132(a,b))continue
"""#,#"""
   if(substitution132(a,b)||crossed76(q,x.q))continue
"""#),
(#"""
 function ordered(q){
"""#,#"""
 // A pair exchanging places across a stable pivot can invert roles even with an unseen verb.
 // Mere rotation of phrases is not enough.
 function tokens76(q){
  return [...new Set(q.toLowerCase().normalize('NFC').split(/[^\p{L}\p{N}]+/u).filter(w=>w.length>=2&&!/^(le|la|les|de|du|un|une|des|pour|au|aux|en|sur|et|merci)$/.test(w)))]
 }
 function crossed76(a,b){
  const left=tokens76(a),right=tokens76(b)
  const l=left.filter(x=>right.includes(x)),r=right.filter(x=>left.includes(x))
  const diff=l.map((x,i)=>x===r[i]?-1:i).filter(i=>i>=0)
  return diff.length===2&&diff[1]-diff[0]>1
 }
 function ordered(q){
  if(/(?:→|<-|->|⇄)|\b(?:via|paie|paye|payer|donne|donner|prete|prête|prêter|recoit|reçoit|rend|doit(?!-il)|doivent(?!-ils)|recevoir|vire|verser|verse|vend|achete|achète|soutient|emmene|accompagne|invite|délègue|dirige|aide|confie|transmet|partage|envoie|finance|livre|prend|autorise|interdit|autoriser|rembours\w*|h[ée]berg\w*)\b/iu.test(q))return true
"""#),
(#"""
  return {format:'Path132',version,goal,must,
"""#,#"""
  const uid=globalThis.crypto?.randomUUID?.()||Date.now().toString(36)+'-'+Math.random().toString(36).slice(2)
  return {format:'Path132',uid,rev:1,exercise73:false,version,goal,must,
"""#),
(#"""
 function pack(p){return JSON.stringify(p,(key,x)=>key==='stages'||key==='slots'?undefined:x)}
"""#,#"""
 // Guard against accidental edits in portable exports. This checksum is NOT authentication.
 function check73(raw){
  let a=1,b=0
  for(let i=0;i<raw.length;i++){a=(a+raw.charCodeAt(i))%65521;b=(b+a)%65521}
  return b.toString(36)+'.'+a.toString(36)
 }
 const canonical73=p=>JSON.stringify(p,(key,x)=>['stages','slots','check73'].includes(key)?undefined:x)
 function pack(p){
  const payload=canonical73(p)
  return payload.slice(0,-1)+',"check73":"'+check73(payload)+'"}'
 }
 const known73=new Map()
 function expected73(p,i,r){
  const idx=JSON.stringify([version,p.stages[i][2],p.contexts[r.ctx]])
  let value=known73.get(idx)
  if(!value){
   const check={...p,sim:true,contexts:p.contexts.slice(0,r.ctx+1),log:p.log.slice(0,i)}
   tick(check,new Date(r.at));value=JSON.stringify(check.log[i].refs)
   if(known73.size>=128)known73.delete(known73.keys().next().value)
   known73.set(idx,value)
  }
  if(JSON.stringify(r.refs)!==value)throw Error('Références incompatibles avec la recherche historique.')
 }

"""#),
(#"""
  const x=JSON.parse(raw)
  if(x?.format!=='Path132'
"""#,#"""
  const x=JSON.parse(raw)
  if(!x||!x.check73||x.check73!==check73(canonical73(x)))throw Error('Copie modifiée ou ancien format. Utilise une nouvelle version sans réutiliser les avis.')
  if(typeof x.uid!=='string'||!x.uid||x.uid.length>80||!Number.isSafeInteger(x.rev)||x.rev<1||typeof x.exercise73!=='boolean')throw Error('Identité de mission invalide.')
  if(x?.format!=='Path132'
"""#),
(#"""
  const p=create(x.goal,x.must,x.contexts[0],x.plan,x.start,x.sim)
"""#,#"""
  const p=create(x.goal,x.must,x.contexts[0],x.plan,x.start,x.sim)
  p.uid=x.uid;p.rev=x.rev;p.exercise73=x.exercise73
"""#),
(#"""
   for(const ref of r.refs)excerpt(ref)
"""#,#"""
   for(const ref of r.refs)excerpt(ref)
   expected73(p,i,r)
"""#),
(#"""
pi.path132.
"""#,#"""
pi.path73.
"""#),
(#"""
const p=await engine.decode(transfer.value.trim());if(token===gen&&(!job.log.length||confirm('Remplacer la mission à l’écran ?')))load(p)
"""#,#"""
const p=await engine.decode(transfer.value.trim());if(token===gen&&confirm('Copie externe non authentifiée. Relis le but, les preuves et les contraintes. Les avis importés vont être annulés. Continuer ?')){for(const r of p.log)r.review=0;load(p)}
"""#),
(#"""
load(engine.resume(raw))
"""#,#"""
{const copy=engine.resume(raw);for(const r of copy.log)r.review=0;load(copy)}
"""#),
(#"""
title.textContent=job.goal;rules.textContent=job.must
"""#,#"""
title.textContent=job.goal;rules.textContent=job.must+' · '+job.uid.slice(0,10)+' · v'+job.rev
"""#)
        ]
        var table=[(Range<Data.Index>,Data)]()
        for (src,dst) in changes {
            let from=Data(src.utf8)
            guard let r=original.range(of:from,in:tail.lowerBound..<original.endIndex),
                  original.range(of:from,in:r.upperBound..<original.endIndex)==nil else{return original}
            table.append((r,Data(dst.utf8)))
        }
        var copy=original
        for (range,to) in table.sorted(by:{$0.0.lowerBound>$1.0.lowerBound}) {copy.replaceSubrange(range,with:to)}
        return copy
    }
}
