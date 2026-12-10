cask "solunotch" do
  version "1.0.4"
  sha256 "8e0ce78e8ffaec53cd9d062741de144c1604d41b0b411c2324c6c91ba7958bdf"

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
