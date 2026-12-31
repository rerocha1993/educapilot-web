import Capacitor
import UIKit

/// Abre a tela de impressão do iPhone com a página atual (dela também se salva ou compartilha o PDF).
/// No WKWebView o window.print() não faz nada. Quem chama é src/lib/arquivos/imprimir.ts, no site.
@objc(ImpressaoPlugin)
class ImpressaoPlugin: CAPPlugin, CAPBridgedPlugin {
    let identifier = "ImpressaoPlugin"
    let jsName = "Impressao"
    let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "imprimir", returnType: CAPPluginReturnPromise)
    ]

    @objc func imprimir(_ call: CAPPluginCall) {
        let titulo = call.getString("titulo") ?? "EducaPilot"
        let paisagem = call.getBool("paisagem") ?? false

        DispatchQueue.main.async { [weak self] in
            guard let webView = self?.bridge?.webView else {
                call.reject("Tela indisponível.")
                return
            }
            let info = UIPrintInfo(dictionary: nil)
            info.outputType = .general
            info.jobName = titulo
            info.orientation = paisagem ? .landscape : .portrait

            let impressao = UIPrintInteractionController.shared
            impressao.printInfo = info
            // Usa o CSS de impressão da página (@media print).
            impressao.printFormatter = webView.viewPrintFormatter()

            let aoFechar: UIPrintInteractionController.CompletionHandler = { _, _, erro in
                if let erro = erro {
                    call.reject("Não foi possível imprimir.", nil, erro)
                } else {
                    call.resolve() // Fechar sem imprimir não é erro.
                }
            }
            let abriu: Bool
            if UIDevice.current.userInterfaceIdiom == .pad {
                let meio = CGRect(x: webView.bounds.midX, y: webView.bounds.midY, width: 1, height: 1)
                abriu = impressao.present(from: meio, in: webView, animated: true, completionHandler: aoFechar)
            } else {
                abriu = impressao.present(animated: true, completionHandler: aoFechar)
            }
            if !abriu {
                call.reject("Não foi possível abrir a impressão.")
            }
        }
    }
}

/// A tela do app: a do Capacitor mais os plugins próprios da casca.
class TelaPrincipalViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(ImpressaoPlugin())
    }
}
