import UIKit

/// Explains what the clock shows and links to the privacy policy and the support page.
final class InfoViewController: UIViewController {
  private static let sections: [(title: String, body: String)] = [
    (
      "What it is for",
      "Put this screen in the shot while you record video. Afterwards every frame of the video "
        + "shows the time at which it was filmed, so you can measure how long things took or "
        + "line up several recordings."
    ),
    (
      "The digits",
      "Unless you choose otherwise, the digits show seconds and tenths of a second. They are "
        + "the last three digits of Unix time, the number of seconds since 1 January 1970 "
        + "(UTC), so they count from 000.0 to 999.9 and start again every 16 minutes and 40 "
        + "seconds. In the settings you can have them show the time of day instead."
    ),
    (
      "The band",
      "The coloured band is a second hand. Each second a new colour starts at the top centre "
        + "and runs clockwise once around the screen. Even seconds are blue and odd seconds are "
        + "orange. The position of the leading edge shows the fraction of the second far more "
        + "finely than the digits do."
    ),
    (
      "The QR code",
      "In the settings you can add a QR code to the digits or show it in their place. It holds "
        + "Unix time in whole seconds, written out in full, so a single frame tells the exact "
        + "second it was filmed."
    ),
    (
      "The date and the time",
      "The settings can also put a line with the date and the time at the top of the clock, "
        + "written the way this device writes them."
    ),
    (
      "Appearance",
      "The clock is white on black unless you choose the light appearance, which is black on "
        + "white. In the dark appearance the QR code is light on dark. If your QR reader "
        + "cannot read such a code, use the light appearance."
    ),
    (
      "Accuracy",
      "The clock follows this device's own clock, which the system keeps in step over the "
        + "network. Every refresh of the display shows the time at which that picture appears "
        + "on the screen."
    ),
    (
      "Privacy",
      "Frame Clock collects no data. It has no accounts, no ads and no analytics. Your "
        + "settings are kept on this device and, if you use iCloud, in your own iCloud "
        + "account, so that your other devices show the same clock. That is the only use the "
        + "app makes of the network."
    ),
  ]

  private static let links: [(title: String, url: URL)] = [
    ("Privacy Policy", AppLinks.privacyPolicy),
    ("Help and Support", AppLinks.support),
  ]

  private static var text: NSAttributedString {
    let heading: [NSAttributedString.Key: Any] = [
      .font: UIFont.preferredFont(forTextStyle: .headline), .foregroundColor: UIColor.label,
    ]
    let body: [NSAttributedString.Key: Any] = [
      .font: UIFont.preferredFont(forTextStyle: .body), .foregroundColor: UIColor.label,
    ]
    let text = NSMutableAttributedString()
    for section in sections {
      text.append(NSAttributedString(string: section.title + "\n", attributes: heading))
      text.append(NSAttributedString(string: section.body + "\n\n", attributes: body))
    }
    for link in links {
      let linked = body.merging([.link: link.url]) { _, link in link }
      text.append(NSAttributedString(string: link.title, attributes: linked))
      text.append(NSAttributedString(string: "\n\n", attributes: body))
    }
    return text
  }

  override func loadView() {
    let textView = UITextView()
    textView.isEditable = false
    textView.attributedText = Self.text
    textView.textContainerInset = UIEdgeInsets(top: 20, left: 16, bottom: 20, right: 16)
    view = textView
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    title = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
    navigationItem.rightBarButtonItem = UIBarButtonItem(
      systemItem: .done,
      primaryAction: UIAction { [unowned self] _ in dismiss(animated: true) })
  }
}
