// file: ShareSheet.swift
// what: apple's share sheet, used to save or send the exported csv files.
//       when it closes, the temporary files are deleted so no copy is left in the app.
// story: us13

import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    let urls: [URL]
    // runs when the sheet closes, whether the files were shared or not
    var onClose: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let sheet = UIActivityViewController(activityItems: urls, applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, _, _, _ in
            DataExport.cleanUp(urls)
            onClose()
        }
        return sheet
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}

    // also delete the files if the sheet is taken away without finishing (like when the app locks)
    static func dismantleUIViewController(_ controller: UIActivityViewController, coordinator: ()) {
        controller.completionWithItemsHandler?(nil, false, nil, nil)
    }
}
