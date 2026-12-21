cask "aartiq" do
  version "0.3.8"
  sha256 arm:   "503530201d778510ebe13e2252dff0024f016100b89c114fc5092b7935f49aec",
         intel: "edcc5b4738039e62f5d88325ee26fbfe78586eb791b9a4a07fa46b6884cb81fe"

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
