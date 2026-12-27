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
window.piTutor72={user:userName132,recall:q=>tutor.recall(userName132(),q),rows:q=>tutor.rows(userName132(),q)}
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
const seat72={pending:null,last:null}
const frame72=()=>{
 const i=which,r=job.log[i]
 if(!r||r.review<0||r.ctx!==job.contexts.length-1||r.fusion72)return null
 const [node,role,query]=job.stages[i]
 const refs=r.refs.map(p=>engine.excerpt(p).slice(0,320))
 const user=window.piTutor72?.user()||''
 const personal=window.piTutor72?.recall(query)
 if(personal)refs.unshift(engine.excerpt([personal.id,personal.start]).slice(0,320))
 return {version:job.version,goal:job.goal,must:job.must,context:job.contexts[r.ctx],node,role,query,at:r.at,step:i+1,total:job.stages.length,user,refs:[...new Set(refs)],trail:r.trail,sim:job.sim}
}
const exact72=()=>JSON.stringify([frame72(),gen,job.plan,job.log.length,job.contexts,job.log[which]?.review])
window.piFusion72=(op,key,arg='')=>{
 if(typeof key!=='string'||!key||key.length>64||typeof arg!=='string'||arg.length>(op==='resume'?250000:5400))return ''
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
component('p',explain,'FloW 72 · choisis une étape lue et ouvre le volet natif FloW → Mission. Le bilan reste dans la copie compacte. Relis le texte avant toute validation.')


 job=engine.create(goal.value,must.value,'',plan.value,start.value,true)
"""#),
(#"""
⏳ Path Sequence · 7 jours
"""#,#"""
⏳ Path Sequence · 7 jours · FloW 72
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
