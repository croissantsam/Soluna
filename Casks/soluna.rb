cask "soluna" do
  version "1.0.2"
  sha256 "ce2c4ab2ec3b0e0fd91f3db6c49cbeb0551c14d787893bc4921fcc7d6c37d638"

  url "https://github.com/croissantsam/Soluna/releases/download/v#{version}/Soluna-#{version}-macOS.zip"
  name "Soluna"
  desc "Sun and Moon times around the notch"
  homepage "https://github.com/croissantsam/Soluna"

  livecheck do
    url :url
    strategy :github_latest
  end

  app "Soluna.app"

  caveats <<~EOS
    Soluna is signed ad hoc and not notarized, so macOS may block the first
    launch. To clear that check once:
      xattr -dr com.apple.quarantine "#{appdir}/Soluna.app"
  EOS
end
