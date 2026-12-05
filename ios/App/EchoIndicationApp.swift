import SwiftUI
import WebKit
import Vision
import UIKit
import ImageIO

@main
struct EchoIndicationApp: App {
    var body: some Scene {
        WindowGroup { ClinicalWorkspace().ignoresSafeArea(.keyboard, edges: .bottom) }
    }
}
struct ClinicalWorkspace: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> WorkspaceController { WorkspaceController() }
    func updateUIViewController(_ controller: WorkspaceController, context: Context) {}
}
final class WorkspaceController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private var web: WKWebView!
    override func viewDidLoad() {
        super.viewDidLoad()
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.userContentController.add(self, name: "echoNative")
        config.userContentController.addUserScript(WKUserScript(source: Self.bridge, injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(web)
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            web.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            web.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
        guard let page = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web") else {
            web.loadHTMLString("<h1>Workspace missing</h1><p>Rebuild with the bundled web resources.</p>", baseURL: nil)
            return
        }
        web.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        if url.isFileURL || url.scheme == "about" { decisionHandler(.allow); return }
        if action.navigationType == .linkActivated && ["https", "http"].contains(url.scheme ?? "") {
            UIApplication.shared.open(url)
        }
        decisionHandler(.cancel)
    }
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url, ["https","http"].contains(url.scheme ?? "") { UIApplication.shared.open(url) }
        return nil
    }
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any], let action = body["action"] as? String else { return }
        switch action {
        case "scan":
            guard let token = body["token"] as? String, let pages = body["pages"] as? [String], !pages.isEmpty, pages.count <= 5, pages.allSatisfy({ $0.utf8.count < 12_000_000 }) else { return }
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                var texts: [String] = []
                var errorText = ""
                do {
                    for page in pages {
                        guard let data = Data(base64Encoded: page), data.count <= 8 * 1024 * 1024 else { throw ScanError.invalidImage }
                        let req = VNRecognizeTextRequest()
                        req.recognitionLevel = .accurate
                        req.recognitionLanguages = ["en-US"]
                        req.usesLanguageCorrection = true
                        let source = CGImageSourceCreateWithData(data as CFData, nil)
                        let props = source.flatMap { CGImageSourceCopyPropertiesAtIndex($0, 0, nil) as? [CFString: Any] }
                        let raw = (props?[kCGImagePropertyOrientation] as? NSNumber)?.uint32Value ?? 1
                        let orientation = CGImagePropertyOrientation(rawValue: raw) ?? .up
                        try VNImageRequestHandler(data: data, orientation: orientation, options: [:]).perform([req])
                        let text = (req.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
                        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ScanError.noText }
                        texts.append(text)
                    }
                } catch { errorText = error.localizedDescription }
                DispatchQueue.main.async { self?.completeScan(token, texts.joined(separator: "\n\n"), errorText) }
            }
        case "share":
            guard let text = body["text"] as? String, text.utf8.count < 1_000_000 else { return }
            let sheet = UIActivityViewController(activityItems: [text], applicationActivities: nil)
            sheet.popoverPresentationController?.sourceView = view
            sheet.popoverPresentationController?.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
            present(sheet, animated: true)
        case "print":
            let printer = UIPrintInteractionController.shared
            let info = UIPrintInfo(dictionary: nil)
            info.jobName = "EchoIndication Research Report"
            info.outputType = .general
            printer.printInfo = info
            printer.printFormatter = web.viewPrintFormatter()
            if UIDevice.current.userInterfaceIdiom == .pad {
                printer.present(from: CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1), in: view, animated: true, completionHandler: nil)
            } else { printer.present(animated: true, completionHandler: nil) }
        default: break
        }
    }
    private func completeScan(_ token: String, _ text: String, _ error: String) {
        web.callAsyncJavaScript("window.echoNativeScanFinished(token, text, error)", arguments: ["token":token, "text":text, "error":error], in: nil, in: .page) { _ in }
    }
    private enum ScanError: LocalizedError {
        case invalidImage, noText
        var errorDescription: String? {
            switch self { case .invalidImage: return "Invalid or oversized image."; case .noText: return "No readable English text found." }
        }
    }
    private static let bridge = """
    (() => {
      if (typeof scan8 !== 'function' || typeof prefill8 !== 'function') return;
      const bridge = window.webkit.messageHandlers.echoNative;
      let pending = null;
      function readFile(f) { return new Promise((resolve,reject)=>{const reader=new FileReader();reader.onload=()=>resolve(String(reader.result).split(',')[1]);reader.onerror=reject;reader.readAsDataURL(f);}); }
      scan8 = async function(files) {
        if (!$('scanConsent8').checked) { $('scanStatus8').textContent='Confirm synthetic documents only first.'; return; }
        const list=Array.from(files);
        if(!list.length || list.length>5 || list.some(f=>!f.type.startsWith('image/') || f.size>8*1024*1024)) { $('scanStatus8').textContent='Use up to five images, each under 8 MB.';return; }
        const token=String(++epoch8);pending=token;
        $('scanStatus8').textContent='Reading on device with Apple Vision…';
        try { const pages=await Promise.all(list.map(readFile)); if(pending!==token||String(epoch8)!==token||!$('scanConsent8').checked)return;bridge.postMessage({action:'scan',token,pages}); }
        catch(e){$('scanStatus8').textContent='Could not read image. Paste text instead.';}
      };
      window.echoNativeScanFinished=(token,text,error)=>{
        if(pending!==token||String(epoch8)!==token||!$('scanConsent8').checked)return;
        pending=null;
        if(error){$('scanStatus8').textContent=error;return;}
        $('history').value=text;extract();prefill8();
      };
      const previousReport=buildAuditReport;
      let latestReport=null;
      buildAuditReport=function(...args){latestReport=previousReport(...args);return latestReport;};
      const previousAssess=$('assess').onclick;
      $('assess').onclick=()=>{latestReport=null;previousAssess();if(latestReport&&$('export')){$('export').textContent='Share research report (JSON)';$('export').onclick=()=>bridge.postMessage({action:'share',text:JSON.stringify(latestReport,null,2)});}};
      window.print=()=>bridge.postMessage({action:'print'});
      const help=$('scanConsent8')?.parentElement?.querySelector('span');
      if(help)help.textContent='Apple Vision reads images on this device. Synthetic documents only. Verify all proposed fields.';
      const ai=$('aiPanel');if(ai)ai.classList.add('hidden');
    })();
    """
}
