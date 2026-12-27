// Local lab. Non-executable model output. Captures are opt-in, single-frame and transient.
import SwiftUI
import UniformTypeIdentifiers
import ImageIO
import RunnerClient

struct PIStudioView69:View {
    @EnvironmentObject var session:SessionController
    @ObservedObject var flow:NativeFlow67
    @State private var intent=""
    @State private var role=4
    @State private var choose=false
    @State private var history=false
    @State private var app="Safari"
    @State private var arm=false
    @State private var alias=""
    @State private var permission=Set<String>()
    private var locked:Bool {flow.active || flow.analyzing}
    private func importFrame(_ url:URL)->Data? {
        let open=url.startAccessingSecurityScopedResource()
        defer {if open {url.stopAccessingSecurityScopedResource()}}
        guard let meta=try? url.resourceValues(forKeys:[.fileSizeKey,.isRegularFileKey,.isSymbolicLinkKey]),
              meta.isRegularFile==true,meta.isSymbolicLink != true,let bytes=meta.fileSize,bytes>0,bytes<=16_000_000,
              let src=CGImageSourceCreateWithURL(url as CFURL,nil) else{return nil}
        let opts:[CFString:Any]=[kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceCreateThumbnailWithTransform:true,kCGImageSourceThumbnailMaxPixelSize:640]
        guard let cg=CGImageSourceCreateThumbnailAtIndex(src,0,opts as CFDictionary) else{return nil}
        return UIImage(cgImage:cg).jpegData(compressionQuality:0.85)
    }
    var body:some View {
        Group {
            Section("Voir · une image"){
                Button("Choisir une image dans Fichiers"){choose=true}.disabled(locked)
                    .fileImporter(isPresented:$choose,allowedContentTypes:[.image]){answer in
                        if case let .success(url)=answer {flow.replaceFrame69(importFrame(url),name:"Fichier local")}
                    }
                if session.linked57 {
                    Picker("Cible",selection:$app){
                        ForEach(PIFlow67.sources.keys.sorted(),id:\.self){name in Text(name).tag(name)}
                    }
                    Button("Armer une capture · 7 s"){arm=true}.disabled(locked)
                        .confirmationDialog("Une capture de tout l’écran peut contenir des notifications ou d’autres fenêtres. Affiche uniquement la cible.",isPresented:$arm){
                            Button("Capturer une fois · "+app){session.studio69(target:app,allowed:[])}
                        }
                }
                if let data=flow.image69,let img=UIImage(data:data){
                    Image(uiImage:img).resizable().scaledToFit().frame(maxHeight:210)
                }
                Text("Aperçu en mémoire vive. Vérifie les données visibles. Aucune commande ne peut partir de cette image.").font(.caption)
            }
            Section("Interroger le modèle local"){
                Picker("Point de vue",selection:$role){
                    ForEach(PIStudio69.roles.indices,id:\.self){i in Text(PIStudio69.roles[i]).tag(i)}
                }
                Text(PIStudio69.aims[role]).font(.caption)
                TextField("Ton intention ou ta question",text:$intent,axis:.vertical)
                Toggle("Joindre la fin du dernier tour · 360 caractères",isOn:$history)
                Toggle("Garder le modèle chargé",isOn:$flow.keepWarm69).disabled(locked)
                    .onChange(of:flow.keepWarm69){_,on in if !on {flow.unload69()}}
                Button("Analyser · GGUF + mmproj"){flow.ask69(intent,role:role,warm:flow.keepWarm69,useContext:history)}
                    .disabled(locked || intent.isEmpty || flow.image69==nil)
                if !flow.metrics69.isEmpty {
                    Text(flow.metrics69).font(.caption).textSelection(.enabled)
                    ShareLink(item:flow.metrics69){Text("Exporter la mesure seule")}
                }
                if !flow.answer69.isEmpty {
                    Text(flow.answer69).textSelection(.enabled)
                    Button("Mémoriser le texte seul"){flow.note("Avis à vérifier · "+flow.metrics69+"\n"+flow.answer69)}
                    ShareLink(item:flow.metrics69+"\n"+flow.answer69){Text("Partager le compte rendu")}
                }
                Button("Effacer l’aperçu et libérer le modèle",role:.destructive){flow.clearStudio69();intent=""}
            }
            if session.linked57 {demonstration}
        }
        .onReceive(NotificationCenter.default.publisher(for:UIApplication.didReceiveMemoryWarningNotification)){_ in
            flow.clearStudio69()
        }
    }
    private var demonstration:some View {
        Section("ForMa · montrer un parcours"){
            Text("Choisis les applications autorisées. Visite-les en restant 3 s dans chacune. Reviens ici avant 90 s. Seul l’ordre des applications est appris, sans image ni gestes internes.").font(.caption)
            ForEach(session.apps59.keys.sorted(),id:\.self){name in
                Toggle(name,isOn:Binding(get:{permission.contains(name)},set:{yes in
                    if yes {permission.insert(name)} else {permission.remove(name)}
                })).disabled(locked)
            }
            Button("Démarrer la démonstration"){session.studio69(target:nil,allowed:permission)}
                .disabled(locked || permission.isEmpty)
            if !flow.draft69.isEmpty {
                Text(flow.draft69.joined(separator:" → ")+" → Master").font(.headline)
                TextField("Nom de la touche",text:$alias)
                Button("Confirmer cette séquence"){if session.learn59(alias,flow.draft69){alias=""}}
                    .disabled(locked || alias.isEmpty || !Set(flow.draft69).isSubset(of:permission))
                Text(session.status59).font(.caption)
            }
        }
    }
}
