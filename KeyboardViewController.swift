import UIKit

final class KeyboardViewController: UIInputViewController {
    private let d = UserDefaults.standard
    private var autoAlpha: Bool {
        get { d.bool(forKey: "autoAlpha") } set { d.set(newValue, forKey: "autoAlpha") }
    }
    private var autoNum: Bool {
        get { d.bool(forKey: "autoNum") } set { d.set(newValue, forKey: "autoNum") }
    }
    private var capital: Bool {
        get { d.object(forKey: "capital") as? Bool ?? true } set { d.set(newValue, forKey: "capital") }
    }
    private var alphaLimit: Int {
        get { d.object(forKey: "alphaLimit") as? Int ?? 25 } set { d.set(newValue, forKey: "alphaLimit") }
    }
    private var numLimit: Int {
        get { d.object(forKey: "numLimit") as? Int ?? 9 } set { d.set(newValue, forKey: "numLimit") }
    }
    private var numbersMode = false

    private let root = UIStackView()
    private let alphaLabel = UILabel()
    private let numLabel = UILabel()
    private let menuButton = UIButton(type: .system)
    private let keyColor = UIColor(white: 0.40, alpha: 1)
    private let darkKeyColor = UIColor(white: 0.27, alpha: 1)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(white: 0.10, alpha: 1)

        root.axis = .vertical
        root.spacing = 8
        root.distribution = .fill
        root.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(root)
        NSLayoutConstraint.activate([
            root.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            root.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -6),
            root.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 3),
            root.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -3),
            view.heightAnchor.constraint(equalToConstant: 290)
        ])

        menuButton.setImage(UIImage(systemName: "slider.horizontal.3"), for: .normal)
        menuButton.tintColor = .white
        menuButton.backgroundColor = darkKeyColor
        menuButton.layer.cornerRadius = 6
        menuButton.showsMenuAsPrimaryAction = true
        menuButton.widthAnchor.constraint(equalToConstant: 46).isActive = true
        rebuildMenu()
        refreshLabels()
        build()
    }

    // MARK: Layout
    private func build() {
        root.arrangedSubviews.forEach { $0.removeFromSuperview() }
        root.addArrangedSubview(topBar())
        if numbersMode {
            root.addArrangedSubview(keyRow("1234567890"))
            root.addArrangedSubview(keyRow("-/:;()$&@\""))
            root.addArrangedSubview(inset(keyRow(".,?!'"), slots: 2.5, trailing: deleteKey()))
        } else {
            root.addArrangedSubview(keyRow("QWERTYUIOP"))
            root.addArrangedSubview(inset(keyRow("ASDFGHJKL"), slots: 0.5))
            root.addArrangedSubview(inset(keyRow("ZXCVBNM"), slots: 1.5, trailing: deleteKey()))
        }
        root.addArrangedSubview(bottomRow())

        let rows = Array(root.arrangedSubviews.dropFirst())
        for r in rows.dropFirst() {
            r.heightAnchor.constraint(equalTo: rows[0].heightAnchor).isActive = true
        }
    }

    private func topBar() -> UIView {
        let spacer = UIView()
        let s = UIStackView(arrangedSubviews: [
            menuButton,
            spacer,
            stepper(alphaLabel, minus: { [weak self] in self?.changeAlpha(-1) }, plus: { [weak self] in self?.changeAlpha(1) }),
            stepper(numLabel, minus: { [weak self] in self?.changeNum(-1) }, plus: { [weak self] in self?.changeNum(1) })
        ])
        s.spacing = 6
        s.heightAnchor.constraint(equalToConstant: 32).isActive = true
        return s
    }

    private func keyRow(_ chars: String) -> UIStackView {
        let s = UIStackView()
        s.distribution = .fillEqually
        s.spacing = 6
        for ch in chars {
            var t = String(ch)
            if ch.isLetter { t = capital ? t.uppercased() : t.lowercased() }
            let title = t
            s.addArrangedSubview(key(title) { [weak self] in self?.type(title) })
        }
        return s
    }

    private func inset(_ content: UIView, slots: CGFloat, trailing: UIView? = nil) -> UIView {
        let c = UIView()
        let l = UILayoutGuide(), r = UILayoutGuide()
        c.addLayoutGuide(l)
        c.addLayoutGuide(r)
        content.translatesAutoresizingMaskIntoConstraints = false
        c.addSubview(content)
        NSLayoutConstraint.activate([
            l.leadingAnchor.constraint(equalTo: c.leadingAnchor),
            l.widthAnchor.constraint(equalTo: c.widthAnchor, multiplier: slots / 10),
            r.trailingAnchor.constraint(equalTo: c.trailingAnchor),
            r.widthAnchor.constraint(equalTo: c.widthAnchor, multiplier: slots / 10),
            content.leadingAnchor.constraint(equalTo: l.trailingAnchor),
            content.trailingAnchor.constraint(equalTo: r.leadingAnchor),
            content.topAnchor.constraint(equalTo: c.topAnchor),
            content.bottomAnchor.constraint(equalTo: c.bottomAnchor)
        ])
        if let t = trailing {
            t.translatesAutoresizingMaskIntoConstraints = false
            c.addSubview(t)
            NSLayoutConstraint.activate([
                t.trailingAnchor.constraint(equalTo: c.trailingAnchor),
                t.topAnchor.constraint(equalTo: c.topAnchor),
                t.bottomAnchor.constraint(equalTo: c.bottomAnchor),
                t.widthAnchor.constraint(equalTo: c.widthAnchor, multiplier: 0.13)
            ])
        }
        return c
    }

    private func deleteKey() -> UIButton {
        let b = key("⌫", dark: true) { [weak self] in self?.textDocumentProxy.deleteBackward() }
        b.setTitle(nil, for: .normal)
        b.setImage(UIImage(systemName: "delete.left"), for: .normal)
        b.tintColor = .white
        return b
    }

    private func bottomRow() -> UIView {
        let num = key(numbersMode ? "ABC" : "123", dark: true) { [weak self] in
            guard let self = self else { return }
            self.numbersMode.toggle()
            self.build()
        }
        let globe = key("", dark: true) {}
        globe.setImage(UIImage(systemName: "globe"), for: .normal)
        globe.tintColor = .white
        globe.removeTarget(nil, action: nil, for: .allEvents)
        globe.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        let space = key("space") { [weak self] in self?.textDocumentProxy.insertText(" ") }
        let send = key("Send") { [weak self] in self?.textDocumentProxy.insertText("\n") }
        send.backgroundColor = .systemBlue

        let s = UIStackView(arrangedSubviews: [num, globe, space, send])
        s.spacing = 6
        s.distribution = .fill
        NSLayoutConstraint.activate([
            num.widthAnchor.constraint(equalTo: s.widthAnchor, multiplier: 0.19),
            globe.widthAnchor.constraint(equalTo: s.widthAnchor, multiplier: 0.13),
            send.widthAnchor.constraint(equalTo: s.widthAnchor, multiplier: 0.24)
        ])
        return s
    }

    private func key(_ title: String, dark: Bool = false, action: @escaping () -> Void) -> UIButton {
        let b = UIButton(type: .system)
        b.setTitle(title, for: .normal)
        b.titleLabel?.font = .systemFont(ofSize: 22)
        b.setTitleColor(.white, for: .normal)
        b.backgroundColor = dark ? darkKeyColor : keyColor
        b.layer.cornerRadius = 7
        b.addAction(UIAction { _ in action() }, for: .touchDown)
        return b
    }

    private func stepper(_ label: UILabel, minus: @escaping () -> Void, plus: @escaping () -> Void) -> UIStackView {
        label.textAlignment = .center
        label.font = .boldSystemFont(ofSize: 14)
        label.textColor = .white
        let l = UIButton(type: .system); l.setTitle("◀", for: .normal)
        l.addAction(UIAction { _ in minus() }, for: .touchUpInside)
        let r = UIButton(type: .system); r.setTitle("▶", for: .normal)
        r.addAction(UIAction { _ in plus() }, for: .touchUpInside)
        let s = UIStackView(arrangedSubviews: [l, label, r])
        s.distribution = .fillEqually
        s.widthAnchor.constraint(equalToConstant: 96).isActive = true
        return s
    }

    // MARK: Settings
    private func rebuildMenu() {
        menuButton.menu = UIMenu(children: [
            UIAction(title: "Auto Alpha", state: autoAlpha ? .on : .off) { [weak self] _ in
                self?.autoAlpha.toggle(); self?.rebuildMenu()
            },
            UIAction(title: "Auto Number", state: autoNum ? .on : .off) { [weak self] _ in
                self?.autoNum.toggle(); self?.rebuildMenu()
            },
            UIAction(title: "Capital Letters", state: capital ? .on : .off) { [weak self] _ in
                self?.capital.toggle(); self?.rebuildMenu(); self?.build()
            }
        ])
    }

    private func refreshLabels() {
        alphaLabel.text = "A–" + String(UnicodeScalar(UInt8(65 + alphaLimit)))
        numLabel.text = "0–\(numLimit)"
    }

    private func changeAlpha(_ n: Int) { alphaLimit = min(25, max(0, alphaLimit + n)); refreshLabels() }
    private func changeNum(_ n: Int) { numLimit = min(9, max(0, numLimit + n)); refreshLabels() }

    // MARK: Typing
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
