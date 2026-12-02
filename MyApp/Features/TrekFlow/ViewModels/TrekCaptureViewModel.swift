import SwiftUI
import Observation

// The steps and details of logging one finding with the trek camera (frames 05–07).
@Observable
final class TrekCaptureViewModel {
    // The three camera steps.
    enum Step { case capture, review, confirm }

    // Which camera step is showing: take a photo, check it, or fill in the details.
    var step: Step = .capture
    // The photo taken or picked from Photos.
    var photo: UIImage?
    var capturedAt = Date.now
    // The category shown on the confirm sheet ("Viewpoint", "Bird" …).
    var kind = ""
    var note = ""

    // Options in the "Change" menu on the confirm sheet.
    let kinds = ["Trail junction", "Viewpoint", "Plant", "Bird", "Other"]

    // Starts with the category the quest suggests, or "Other" for a free find.
    func prepare(for quest: TrekQuestItem?) {
        kind = quest?.suggestedKind ?? "Other"
    }

    // Keeps a new photo and moves on to Retake / Use Photo.
    func didCapture(_ image: UIImage) {
        photo = image
        capturedAt = .now
        step = .review
    }

    // Retake: back to the live camera.
    func retake() {
        photo = nil
        step = .capture
    }

    // Use Photo: open the confirm sheet.
    func usePhoto() {
        step = .confirm
    }

    // The finding to submit, or nil when there is no photo yet.
    func makeFinding(questTitle: String?, coordinate: String) -> TrekFinding? {
        guard let photo else { return nil }
        return TrekFinding(image: photo, kind: kind, note: note, questTitle: questTitle,
                           coordinate: coordinate, capturedAt: capturedAt)
    }
}
