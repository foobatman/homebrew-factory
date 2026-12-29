class Factory < Formula
  desc "The factory command, which runs whichever parts of the factory are installed"
  homepage "https://github.com/foobatman/homebrew-factory"
  url "https://raw.githubusercontent.com/foobatman/homebrew-factory/v0.2.0/factory"
  version "0.2.0"
  sha256 "372d204291333757093c3840d3b8927f92767e71e8c54bbe99157d7756309a57"
  license "Apache-2.0"

  def install
    bin.install "factory"
  end

  test do
    assert_equal version.to_s, shell_output("#{bin}/factory version").strip
  end
end
