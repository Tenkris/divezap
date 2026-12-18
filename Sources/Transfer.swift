import Foundation

enum TransferError: Error {
    case empty, invalid, unknownCommand
}

enum Transfer {
    // Services supplies the content. Only the user-entered field is a command.
    static func prepare(_ text: String?, command: String?) -> Result<String, TransferError> {
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .failure(.empty)
        }
        guard !text.utf8.contains(0) else { return .failure(.invalid) }
        if let command {
            switch command.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            case "เอาที่เลือกไปใส่ textedit", "คัดลอกไป textedit", "to textedit", "textedit": break
            default: return .failure(.unknownCommand)
            }
        }
        return .success(text)
    }
}
