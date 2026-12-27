import XCTest
import AgentLoop
final class PIKey62Tests:XCTestCase {
    func testVariants(){
        for verb in ["apprend","apprends","apprendre","cree","memorise","enregistre"] {
            for file in ["fichier","fichiers","les fichiers"] {
                let lesson=PIKey62.lesson(verb+" la touche bureau pour notion puis "+file)
                XCTAssertEqual(lesson?.name,"bureau")
                XCTAssertEqual(lesson?.apps,["notion","fichiers"])
            }
        }
    }
    func testSeparateActions(){
        XCTAssertNil(PIKey62.lesson("touche bureau"))
        XCTAssertNil(PIKey62.lesson("apprend la douche"))
        XCTAssertEqual(PIKey62.lesson("apprend la touche bureau")?.apps,[])
        XCTAssertEqual(PIKey62.lesson("cree la touche pro pour chatgpt puis raccourci")?.apps,["chat gpt","raccourcis"])
        XCTAssertEqual(PIKey62.lesson("apprends la touche pro pour inconnu")?.apps,["inconnu"])
    }
}
