import UIKit

class SplashViewController: UIViewController {

    private let logoImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFit
        imageView.image = UIImage(named: "globoplayLogo")?.withRenderingMode(.alwaysOriginal)
        return imageView
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupLayout()
        navigateToHomeAfterDelay()
    }

    private func setupLayout() {
        view.addSubview(logoImageView)

        NSLayoutConstraint.activate([
            logoImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            logoImageView.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            logoImageView.widthAnchor.constraint(equalToConstant: 200),
            logoImageView.heightAnchor.constraint(equalToConstant: 60)
        ])
    }

    private func navigateToHomeAfterDelay() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            let tabBar = MainTabBarController()
            self.navigationController?.setViewControllers([tabBar], animated: true)
        }
    }
}
