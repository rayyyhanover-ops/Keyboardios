import UIKit

final class KeyboardViewController: UIInputViewController {
    private let d = UserDefaults.standard
    private var autoAlpha: Bool {
        get { d.bool(forKey: "autoAlpha") } set { d.set(newValue, forKey: "autoAlpha") }
    }
    private var autoNum: Bool {
        get { d.bool(forKey: "autoNum") } set { d.set(newValue, forKey: "autoNum") }
    }
    private var alphaLimit: Int { // 0...25  (A..limit)
        get { d.object(forKey: "alphaLimit") as? Int ?? 25 } set { d.set(newValue, forKey: "alphaLimit") }
    }
    private var numLimit: Int { // 0...9
        get { d.object(forKey: "numLimit") as? Int ?? 9 } set { d.set(newValue, forKey: "numLimit") }
    }
    private var shift = false
    private var letterButtons: [UIButton] = []
    private let alphaLabel = UILabel()
    private let numLabel = UILabel()
    private let menuButton = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        buildUI()
    }

    // MARK: UI
    private func buildUI() {
        let root = UIStackView()
        root.axis = .vertical
        root.distribution = .fillEqually
        root.spacing = 6
        root.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(root)
        NSLayoutConstraint.activate([
            root.topAnchor.constraint(equalTo: view.topAnchor, constant: 6),
            root.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -6),
            root.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 3),
            root.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -3),
            view.heightAnchor.constraint(equalToConstant: 280)
        ])

        // top bar
        menuButton.setTitle("•••", for: .normal)
        menuButton.titleLabel?.font = .boldSystemFont(ofSize: 20)
        menuButton.showsMenuAsPrimaryAction = true
        rebuildMenu()
        let top = UIStackView(arrangedSubviews: [
            menuButton,
            stepper(alphaLabel, minus: { [weak self] in self?.changeAlpha(-1) }, plus: { [weak self] in self?.changeAlpha(1) }),
            stepper(numLabel, minus: { [weak self] in self?.changeNum(-1) }, plus: { [weak self] in self?.changeNum(1) })
        ])
        top.distribution = .fillEqually
        root.addArrangedSubview(top)
        refreshLabels()

        // number row
        root.addArrangedSubview(row(Array("1234567890").map(String.init)))

        // letter rows
        root.addArrangedSubview(row(Array("qwertyuiop").map(String.init), letters: true))
        root.addArrangedSubview(row(Array("asdfghjkl").map(String.init), letters: true))

        let shiftBtn = key("⇧") { [weak self] in self?.toggleShift() }
        let del = key("⌫") { [weak self] in self?.textDocumentProxy.deleteBackward() }
        let r3 = row(Array("zxcvbnm").map(String.init), letters: true)
        r3.insertArrangedSubview(shiftBtn, at: 0)
        r3.addArrangedSubview(del)
        root.addArrangedSubview(r3)

        // bottom row
        let globe = key("🌐") {}
        globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        let space = key("space") { [weak self] in self?.textDocumentProxy.insertText(" ") }
        let ret = key("return") { [weak self] in self?.textDocumentProxy.insertText("\n") }
        let bottom = UIStackView(arrangedSubviews: [globe, space, ret])
        bottom.spacing = 4
        space.widthAnchor.constraint(equalTo: bottom.widthAnchor, multiplier: 0.55).isActive = true
        root.addArrangedSubview(bottom)
    }

    private func row(_ keys: [String], letters: Bool = false) -> UIStackView {
        let s = UIStackView()
        s.distribution = .fillEqually
        s.spacing = 4
        for k in keys {
            let b = key(k) { [weak self] in self?.type(letters && self?.shift == true ? k.uppercased() : k) }
            if letters { letterButtons.append(b) }
            s.addArrangedSubview(b)
        }
        return s
    }

    private func key(_ title: String, action: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 20)
        b.setTitleColor(.label, for: .normal)
        b.backgroundColor = .secondarySystemBackground
        b.layer.cornerRadius = 6
        b.addAction(UIAction { _ in action() }, for: .touchDown) // touchDown = no delay
        return b
    }

    private func stepper(_ label: UILabel, minus: @escaping () -> Void, plus: @escaping () -> Void) -> UIStackView {
        label.textAlignment = .center
        label.font = .boldSystemFont(ofSize: 16)
        let l = UIButton(type: .system); l.setTitle("◀", for: .normal)
        l.addAction(UIAction { _ in minus() }, for: .touchUpInside)
        let r = UIButton(type: .system); r.setTitle("▶", for: .normal)
        r.addAction(UIAction { _ in plus() }, for: .touchUpInside)
        let s = UIStackView(arrangedSubviews: [l, label, r])
        s.distribution = .fillEqually
        return s
    }

    private func rebuildMenu() {
        menuButton.menu = UIMenu(children: [
            UIAction(title: "Auto Alpha", state: autoAlpha ? .on : .off) { [weak self] _ in
                self?.autoAlpha.toggle(); self?.rebuildMenu()
            },
            UIAction(title: "Auto Number", state: autoNum ? .on : .off) { [weak self] _ in
                self?.autoNum.toggle(); self?.rebuildMenu()
            }
        ])
    }

    private func refreshLabels() {
        alphaLabel.text = "A–" + String(UnicodeScalar(UInt8(65 + alphaLimit)))
        numLabel.text = "0–\(numLimit)"
    }

    private func changeAlpha(_ n: Int) { alphaLimit = min(25, max(0, alphaLimit + n)); refreshLabels() }
    private func changeNum(_ n: Int) { numLimit = min(9, max(0, numLimit + n)); refreshLabels() }

    private func toggleShift() {
        shift.toggle()
        for b in letterButtons {
            let t = (b.title(for: .normal) ?? "")
            b.setTitle(shift ? t.uppercased() : t.lowercased(), for: .normal)
        }
    }

    // MARK: typing
    private func type(_ s: String) {
        let p = textDocumentProxy
        p.insertText(s)
        guard let v = s.lowercased().unicodeScalars.first?.value else { return }
        if v >= 97 && v <= 122, autoAlpha, Int(v) - 97 <= alphaLimit {
            p.insertText("\n")
        } else if v >= 48 && v <= 57, autoNum, Int(v) - 48 <= numLimit {
            p.insertText("\n")
        }
    }
}
