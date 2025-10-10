//
//  PlayerViewController.swift
//  DesafioGloboplay
//
//  Created by Marcio Maia on 08/10/2025.
//

import UIKit
import WebKit

class PlayerViewController: UIViewController, WKNavigationDelegate {

    private var videoKey: String // Armazena a chave do vídeo do YouTube
    private var webView: WKWebView! // Exibe o player dentro do app
    private let loadingOverlay = UIView() // Camada preta durante o carregamento

    // MARK: - Inicializador
    init(videoKey: String) {
        self.videoKey = videoKey
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen // Exibe o player em tela cheia
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Ciclo de vida
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()       // Monta a interface
        loadTrailer()   // Carrega o vídeo do YouTube
    }

    // MARK: - Interface
    private func setupUI() {
        view.backgroundColor = .black // Fundo inicial preto (evita flash branco)

        // Configuração para permitir autoplay dentro do app
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true // Reproduz o vídeo dentro da view
        config.mediaTypesRequiringUserActionForPlayback = [] // Permite autoplay sem clique

        webView = WKWebView(frame: .zero, configuration: config) // Cria o player
        webView.navigationDelegate = self // Detecta fim do carregamento
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.isOpaque = false // Evita fundo branco padrão
        webView.backgroundColor = .black // Fundo preto no player
        webView.scrollView.backgroundColor = .black // Fundo preto interno
        webView.scrollView.isScrollEnabled = false // Impede rolagem acidental
        view.addSubview(webView)

        loadingOverlay.backgroundColor = .black // Tela preta até o vídeo carregar
        loadingOverlay.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(loadingOverlay)

        // Cria o botão de fechar com efeito “Liquid Glass”
        let blurEffect = UIBlurEffect(style: .systemThinMaterialDark) // Efeito de vidro
        let blurView = UIVisualEffectView(effect: blurEffect)
        blurView.translatesAutoresizingMaskIntoConstraints = false
        blurView.layer.cornerRadius = 20 // Borda arredondada
        blurView.clipsToBounds = true // Mantém o blur dentro do círculo
        view.addSubview(blurView)

        // Ícone “X” dentro do vidro
        let closeButton = UIButton(type: .system)
        closeButton.setImage(
            UIImage(systemName: "xmark")?.withConfiguration(
                UIImage.SymbolConfiguration(pointSize: 18, weight: .bold)
            ),
            for: .normal
        )
        closeButton.tintColor = .white // Ícone branco sobre o blur
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.addTarget(self, action: #selector(closePlayer), for: .touchUpInside)
        blurView.contentView.addSubview(closeButton)

        // Layout de todos os elementos na tela
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: view.topAnchor), // Player ocupa o topo
            webView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            webView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            loadingOverlay.topAnchor.constraint(equalTo: view.topAnchor), // Tela preta cobre tudo
            loadingOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            loadingOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            loadingOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            blurView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12), // Posição do botão “X”
            blurView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
            blurView.widthAnchor.constraint(equalToConstant: 40), // Tamanho do botão
            blurView.heightAnchor.constraint(equalToConstant: 40),

            closeButton.centerXAnchor.constraint(equalTo: blurView.centerXAnchor), // Centraliza o ícone
            closeButton.centerYAnchor.constraint(equalTo: blurView.centerYAnchor)
        ])
    }

    // MARK: - Carregamento do vídeo
    private func loadTrailer() {
        // URL embed do YouTube com parametros
        let urlString = "https://www.youtube.com/embed/\(videoKey)?playsinline=1&autoplay=1&mute=1&controls=1&modestbranding=1&showinfo=0"
        guard let url = URL(string: urlString) else { return }
        webView.load(URLRequest(url: url)) // Inicia o carregamento do vídeo
    }

    // MARK: - WKNavigationDelegate
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        // Remove a tela preta assim que o vídeo estiver pronto
        UIView.animate(withDuration: 0.3) {
            self.loadingOverlay.alpha = 0 // Faz fade-out
        } completion: { _ in
            self.loadingOverlay.removeFromSuperview() // Remove o overlay
        }
    }

    // MARK: - Fechar player
    @objc private func closePlayer() {
        dismiss(animated: true) // Fecha o player e retorna à tela anterior
    }
}
