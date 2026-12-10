cask "solunotch" do
  version "1.0.8"
  sha256 "e4395a2a3bbaf829c89587dd724e335d9268531f77404e3ccc042f77aa590942"

  url "https://github.com/croissantsam/Soluna/releases/download/v#{version}/SoluNotch-#{version}-macOS.zip"
  name "SoluNotch"
  desc "Sun and Moon times around the notch"
  homepage "https://github.com/croissantsam/Soluna"

  livecheck do
    url :url
    strategy :github_latest
  end

  app "SoluNotch.app"

  caveats <<~EOS
    SoluNotch is signed ad hoc and not notarized, so macOS may block the first
    launch. To clear that check once:
      xattr -dr com.apple.quarantine "#{appdir}/SoluNotch.app"
  EOS
end
