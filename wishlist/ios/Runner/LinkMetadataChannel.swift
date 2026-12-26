import Flutter
import LinkPresentation
import UIKit

/// Aperçu d'un lien lu par iOS (LinkPresentation, le moteur des aperçus de
/// Messages) : la page est chargée depuis le téléphone, avec son IP, là où
/// l'Edge Function link-preview est souvent bloquée (Amazon).
///
/// Canal `com.raphtang.wishy/link_metadata`, méthode `fetch` avec `{url}` :
/// renvoie `{title, imagePath}` (chacun peut manquer), ou nil si rien n'a pu
/// être lu. Jamais d'erreur Flutter pour un échec de lecture.
final class LinkMetadataChannel {
  static let channelName = "com.raphtang.wishy/link_metadata"

  /// Lecture de la page, image comprise (le délai par défaut est de 30 s).
  private static let fetchTimeout: TimeInterval = 15

  /// Plus petit côté accepté, en pixels : en dessous, c'est une icône ou une
  /// miniature, pas une photo de produit (même seuil que link-preview).
  private static let minImageSide: CGFloat = 200

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "fetch" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let args = call.arguments as? [String: Any],
            let urlString = args["url"] as? String,
            let url = URL(string: urlString),
            let scheme = url.scheme?.lowercased(),
            scheme == "http" || scheme == "https" else {
        result(nil)
        return
      }
      fetch(url: url) { payload in
        DispatchQueue.main.async { result(payload) }
      }
    }
  }

  /// Appelé sur le thread principal (handler du canal). `completion` est
  /// appelé une seule fois, sur n'importe quelle file.
  private static func fetch(url: URL, completion: @escaping ([String: String]?) -> Void) {
    let provider = LPMetadataProvider()
    provider.timeout = fetchTimeout
    // `provider` est retenu par la closure jusqu'à la fin de la lecture.
    provider.startFetchingMetadata(for: url) { metadata, error in
      _ = provider
      guard let metadata = metadata, error == nil else {
        #if DEBUG
        print("[Wishy link_metadata] fetch failed: \(String(describing: error))")
        #endif
        completion(nil)
        return
      }
      let title = metadata.title?.trimmingCharacters(in: .whitespacesAndNewlines)
      loadImagePath(from: metadata.imageProvider) { imagePath in
        var payload: [String: String] = [:]
        if let title = title, !title.isEmpty { payload["title"] = title }
        if let imagePath = imagePath { payload["imagePath"] = imagePath }
        completion(payload.isEmpty ? nil : payload)
      }
    }
  }

  /// Enregistre l'image de l'aperçu en JPEG dans le dossier temporaire et
  /// renvoie son chemin, ou nil (pas d'image, trop petite, illisible).
  private static func loadImagePath(
    from imageProvider: NSItemProvider?,
    completion: @escaping (String?) -> Void
  ) {
    guard let imageProvider = imageProvider,
          imageProvider.canLoadObject(ofClass: UIImage.self) else {
      completion(nil)
      return
    }
    imageProvider.loadObject(ofClass: UIImage.self) { object, _ in
      guard let image = object as? UIImage,
            min(image.size.width, image.size.height) * image.scale >= minImageSide,
            let data = image.jpegData(compressionQuality: 0.9) else {
        completion(nil)
        return
      }
      let fileURL = FileManager.default.temporaryDirectory.appendingPathComponent(
        "wish_preview_native_\(UUID().uuidString).jpg"
      )
      do {
        try data.write(to: fileURL)
        completion(fileURL.path)
      } catch {
        completion(nil)
      }
    }
  }
}
