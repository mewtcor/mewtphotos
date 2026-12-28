import Testing
@testable import MewtPhotosCore

struct PhotoPartsNameTests {
    private func name(_ companion: String, _ main: String, _ type: String?, canNumber: Bool = true) -> String? {
        PhotoParts.companionName(companion, main: main, typeExtension: type, canNumber: canNumber)
    }

    @Test func differentNamesAreKept() {
        #expect(name("IMG_1.MOV", "IMG_1.HEIC", "mov") == "IMG_1.MOV")
        #expect(name("IMG_1.JPG", "IMG_1.DNG", nil, canNumber: false) == "IMG_1.JPG")
    }

    @Test func aSharedNameTakesTheExtensionOfTheRealType() {
        #expect(name("IMG_1.HEIC", "IMG_1.HEIC", "mov") == "IMG_1.mov")
        #expect(name("img_1.dng", "IMG_1.DNG", "JPEG", canNumber: false) == "img_1.jpeg")
        #expect(name("FullRender", "FullRender", "mov") == "FullRender.mov")
    }

    @Test func aSharedNameAndTypeIsNumbered() {
        #expect(name("IMG_1.JPG", "IMG_1.JPG", "jpg") == "IMG_1 (2).JPG")
        #expect(name("IMG_1.JPG", "img_1.jpg", nil) == "IMG_1 (2).JPG")
    }

    @Test func anOlderServerIsNotSentANumberedName() {
        #expect(name("IMG_1.JPG", "IMG_1.JPG", "jpg", canNumber: false) == nil)
        #expect(name("IMG_1.JPG", "IMG_1.JPG", nil, canNumber: false) == nil)
    }

    @Test func aTypeTheServerDoesNotAcceptIsRefused() {
        #expect(name("IMG_1.JPG", "IMG_1.JPG", "xyz") == nil)
        #expect(name("IMG_1.xyz", "IMG_1.xyz", nil) == nil)
        #expect(name("FullRender", "FullRender", nil) == nil)
    }
}
