cask "solunotch" do
  version "1.0.5"
  sha256 "f7a2f76a8c96a4461bc3aa3c4a811178434373ce4c9f42df3e0a6b88e98c32a0"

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
