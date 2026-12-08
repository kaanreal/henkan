cask "henkan" do
  version "1.9.0"
  sha256 "350b3fb924cb52d867068d1ff735ac60a0a3a858a53fb4a21c899b797d5c6ad7"

  url "https://github.com/kaanreal/henkan/releases/download/v#{version}/Henkan-v#{version}-macos.dmg"
  name "Henkan"
  desc "Beatmap converter for osu!mania, Etterna, and StepMania"
  homepage "https://henkan.kaan.moe/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :monterey

  app "Henkan.app"

  zap trash: [
    "~/.config/henkan",
    "~/Library/Application Support/com.henkan.desktop",
    "~/Library/Saved Application State/com.henkan.desktop.savedState",
  ]
end
