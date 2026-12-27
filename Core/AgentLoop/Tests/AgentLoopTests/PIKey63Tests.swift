import XCTest
import AgentLoop
final class PIKey63Tests:XCTestCase {
    func testLesson(){
        for raw in ["apprend la touche bureau pour notion puis fichier","memorise une routine bureau avec notion et fichiers","cree moi un bouton bureau qui ouvre notion puis les fichiers","peux tu faire une touche bureau pour notion puis fichiers merci"] {
            let x=PIKey63.lesson(PIKey63.clean(raw))
            XCTAssertEqual(x?.name,"bureau")
            XCTAssertEqual(x?.apps,["notion","fichiers"])
        }
    }
    func testMeaning(){
        XCTAssertEqual(PIKey63.reuse("garde ce parcours sous le nom bureau"),"bureau")
        XCTAssertEqual(PIKey63.replay("relance bureau",keys:["bureau"]),"bureau")
        XCTAssertNil(PIKey63.replay("ne relance pas bureau",keys:["bureau"]))
        XCTAssertNil(PIKey63.replay("relance bureau",keys:["bureaux"]))
        XCTAssertNil(PIKey63.modelName("secret",in:"memorise le bouton atelier avec safari"))
        XCTAssertNil(PIKey63.modelName("atelier",in:"memorise pas le bouton atelier avec safari"))
        XCTAssertEqual(PIKey63.modelName("atelier",in:"garde en memoire le parcours atelier via safari"),"atelier")
        XCTAssertEqual(PIKey63.lesson("cree une touche a1 pour safari puis inconnu")?.apps,["safari","inconnu"])
    }
}
