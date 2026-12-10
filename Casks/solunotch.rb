cask "solunotch" do
  version "1.0.7"
  sha256 "4436ad0260cbc3560053ee899d101580b7b39d6c8c174825fabacf437997728a"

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
