cask "solunotch" do
  version "1.0.3"
  sha256 "ba31082d6f289e9ddc8554458c3768a7c7c89d5f5529c697769044c3c1357987"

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
