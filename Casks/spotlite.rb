cask "spotlite" do
  version "0.1.0"
  sha256 "75a782cf280a9389d87ecf27e1abef2fb36b2fcf7098aff4c0a71350231244cf"

  url "https://github.com/elliemoo/Spotlite/releases/download/v#{version}/Spotlite-#{version}.zip"
  name "Spotlite"
  desc "Share a region of your screen as its own window in video calls"
  homepage "https://github.com/elliemoo/Spotlite"

  depends_on macos: ">= :sonoma"

  app "Spotlite.app"

  caveats <<~EOS
    Spotlite is not yet signed with an Apple Developer ID. If macOS blocks the
    first launch, either right-click the app and choose Open, or run:
      xattr -d com.apple.quarantine /Applications/Spotlite.app

    Spotlite needs Screen Recording permission:
      System Settings → Privacy & Security → Screen Recording
  EOS
end
