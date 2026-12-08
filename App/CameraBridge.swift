import SwiftUI
import AVFoundation
import Photos

struct SystemCamera: UIViewControllerRepresentable {
    var captured: (UIImage) -> Void
    var cancelled: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(self) }
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera; picker.cameraCaptureMode = .photo
        picker.mediaTypes = ["public.image"]; picker.allowsEditing = false
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ controller: UIImagePickerController,context: Context) {}
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var parent: SystemCamera
        init(_ parent: SystemCamera) { self.parent = parent }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { parent.cancelled() }
        func imagePickerController(_ picker: UIImagePickerController,didFinishPickingMediaWithInfo info:[UIImagePickerController.InfoKey:Any]) {
            if let image = info[.originalImage] as? UIImage { parent.captured(image) } else { parent.cancelled() }
        }
    }
}
@MainActor enum CameraPermission {
    static func request() async throws {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            throw FilmError.message("当前设备没有可用的系统相机。可以用照片导入或练习场景完成整卷流程。")
        }
        let status = AVCaptureDevice.authorizationStatus(for:.video)
        if status == .authorized { return }
        if status == .notDetermined, await AVCaptureDevice.requestAccess(for:.video) { return }
        throw FilmError.message("相机权限未开启。请在 iPad 设置中允许 EMULSION 使用相机，或先用照片与练习场景。")
    }
}
enum PhotoExport {
    static func save(_ url: URL) async throws {
        let authorization = await PHPhotoLibrary.requestAuthorization(for:.addOnly)
        guard authorization == .authorized || authorization == .limited else { throw FilmError.message("未获得添加到照片的权限，可以改用分享导出到文件。") }
        try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL:url) }
    }
}
struct ShareSheet: UIViewControllerRepresentable {
    var url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems:[url],applicationActivities:nil)
        controller.popoverPresentationController?.sourceView = controller.view
        controller.popoverPresentationController?.sourceRect = CGRect(x:1,y:1,width:1,height:1)
        return controller
    }
    func updateUIViewController(_ controller: UIActivityViewController,context: Context) {}
}
