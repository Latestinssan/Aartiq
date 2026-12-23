cask "aartiq" do
  version "0.3.10"
  sha256 arm:   "fd801f0695d76594cb20bae32f2973ff6067e621943f479983ef1b57174cc8be",
         intel: "3eecd8021a4238d3c5ff93e62b16dcd4078f676cf02dd31e862059b671b8ff51"

  on_arm do
    url "https://github.com/Latestinssan/Aartiq/releases/download/v#{version}/Aartiq-#{version}-arm64.dmg"
  end
  on_intel do
    url "https://github.com/Latestinssan/Aartiq/releases/download/v#{version}/Aartiq-#{version}.dmg"
  end

  name "Aartiq"
  desc "Open-source AI-native browser with planning, permissions, and automation"
  homepage "https://aartiq.ponsrischool.in/"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates true
  depends_on macos: :big_sur

  app "Aartiq.app"

  zap trash: [
    "~/Library/Application Support/Aartiq",
    "~/Library/Application Support/aartiq-browser",
    "~/Library/Caches/com.latestinssan.aartiqbrowser",
    "~/Library/Caches/com.latestinssan.aartiqbrowser.ShipIt",
    "~/Library/HTTPStorages/com.latestinssan.aartiqbrowser",
    "~/Library/Preferences/com.latestinssan.aartiqbrowser.plist",
    "~/Library/Saved Application State/com.latestinssan.aartiqbrowser.savedState",
  ]

  caveats <<~EOS
    If macOS reports "Aartiq is damaged and can't be opened", remove the quarantine attribute:
      xattr -dr com.apple.quarantine "/Applications/Aartiq.app"
  EOS
end
