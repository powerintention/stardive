import Foundation
import SwiftUI

private final class PINoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

struct PIPocket: Sendable {
    let port: Int
    let token: String
    struct Models: Decodable {
        struct Item: Decodable { let id: String }
        let data: [Item]
    }
    struct Answer: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable { let content: String }
            let message: Message
        }
        let choices: [Choice]
    }
    private func request(_ body:Data?) async throws -> Data {
        guard (1024...65535).contains(port), port != 8200, !token.contains("\n"), !token.contains("\r") else { throw PIAsset.Issue("Port ou clé locale incorrecte.") }
        let path = body == nil ? "models" : "chat/completions"
        let url = URL(string:"http://127.0.0.1:\(port)/v1/\(path)")!
        var r = URLRequest(url:url)
        if let body {
            r.httpMethod = "POST"
            r.httpBody = body
            r.setValue("application/json",forHTTPHeaderField:"Content-Type")
        }
        if !token.isEmpty { r.setValue("Bearer "+token,forHTTPHeaderField:"Authorization") }
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpShouldSetCookies = false
        config.urlCredentialStorage = nil
        config.connectionProxyDictionary = [:]
        config.timeoutIntervalForResource = body == nil ? 5 : 30
        let client = URLSession(configuration:config,delegate:PINoRedirect(),delegateQueue:nil)
        defer { client.invalidateAndCancel() }
        let (bytes,response) = try await client.bytes(for:r)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200, http.url == url else {
            throw PIAsset.Issue("PocketPal · vérifiez la clé et le modèle chargé.")
        }
        var data = Data()
        for try await byte in bytes {
            guard data.count < 65536 else { throw PIAsset.Issue("Réponse locale trop longue.") }
            data.append(byte)
        }
        return data
    }
    func model() async throws -> String {
        let data = try await request(nil)
        let list = try JSONDecoder().decode(Models.self,from:data)
        guard list.data.count == 1, let id = list.data.first?.id, !id.isEmpty, id.count <= 256 else { throw PIAsset.Issue("Chargez un modèle unique dans PocketPal.") }
        return id
    }
    func decide(_ prompt:String,modelID:String) async throws -> String {
        guard try await model() == modelID else { throw PIAsset.Issue("PocketPal · modèle changé. Refaites le test.") }
        let body:[String:Any] = ["model":modelID,"messages":[["role":"user","content":prompt]],"temperature":0,"max_tokens":32,"stream":false,"chat_template_kwargs":["enable_thinking":false]]
        let data = try await request(JSONSerialization.data(withJSONObject:body))
        let response = try JSONDecoder().decode(Answer.self,from:data)
        guard let answer = response.choices.first?.message.content else { throw PIAsset.Issue("PocketPal · réponse vide.") }
        return answer.trimmingCharacters(in:.whitespacesAndNewlines)
    }
}

struct PIPocketPanel: View {
    @EnvironmentObject private var session: SessionController
    @AppStorage("piNeedsPocket") private var needsPocket = false
    @State private var port = ""
    @State private var key = ""
    @State private var busy = false
    @State private var status = ""
    var body: some View {
        Group {
            if let connection = session.piPocket {
                Text("Moteur de mission · PocketPal · " + connection.id)
                Button("Déconnecter et revenir au GGUF intégré") {
                    session.piPocket = nil
                    needsPocket = false
                    status = ""
                }
            } else {
                if needsPocket { Button("Utiliser le GGUF intégré") { needsPocket = false } }
                Text("Option PocketPal · gardez le serveur visible et limité à cet appareil. La cible et des extraits de libellés sont communiqués au modèle local pendant les missions. Le test utilise une demande fictive.")
                TextField("Port local de PocketPal",text:$port).keyboardType(.numberPad)
                SecureField("Clé locale PocketPal si configurée",text:$key)
                Button("Tester et choisir PocketPal") {
                    guard let n = Int(port) else { status = "Vérifiez le port."; return }
                    let api = PIPocket(port:n,token:key)
                    busy = true
                    status = "Test local…"
                    Task { @MainActor in
                        defer { busy = false }
                        do {
                            let id = try await api.model()
                            let output = try await api.decide("/no_think\nRéponds uniquement par down 0.90",modelID:id)
                            guard output == "down 0.90", session.canConfigure else { status = "Réponse incompatible ou session en cours."; return }
                            session.piPocket = (api,id)
                            needsPocket = true
                            key = ""
                            status = "Test réussi. Choix en mémoire jusqu’à déconnexion ou fermeture de l’app."
                        } catch { status = "Échec · vérifiez serveur, port, clé et modèle." }
                    }
                }.disabled(busy)
            }
            Text(status).font(.footnote)
        }
    }
}
