class FactoryControlPlane < Formula
  desc "Keeps the factory's tasks and hands them to each developer's runner"
  homepage "https://github.com/foobatman/mindstack-factory-control-plane"
  version "0.1.4"
  license "Apache-2.0"

  on_macos do
    url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.4/factory-control-plane-darwin-arm64.tar.gz"
    sha256 "9052ac67aea9834415f516a01ddbe5ed93dd5c714553bf28403acd5c49faa0f1"
    depends_on arch: :arm64
  end
  on_linux do
    on_intel do
      url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.4/factory-control-plane-linux-amd64.tar.gz"
      sha256 "0343f469cb52684ca97c20fa792e460f87946e686e6cb81e80d69c2f373c03e5"
    end
    on_arm do
      url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.4/factory-control-plane-linux-arm64.tar.gz"
      sha256 "adeb6c3b9f9dd3caed73475f6b8b2ad9529bf678a03a8b78668b815bd3b3095d"
    end
  end

  # Postgres is not named here: the database may be on another computer.
  depends_on "foobatman/factory/factory"

  def install
    bin.install "factory-control-plane"
  end

  # Runs as you, from login, never as root, and with the default settings.
  service do
    run [opt_bin/"factory-control-plane", "serve"]
    keep_alive true
    error_log_path var/"log/factory-control-plane.log"
  end

  def caveats
    <<~TEXT
      It needs a Postgres database, by default factory_control on this computer:
        brew install postgresql@16 && brew services start postgresql@16
        "$(brew --prefix postgresql@16)/bin/createdb" factory_control
      Then: factory control-plane serve
      Before an upgrade, stop it. An older one must not use an upgraded database:
        brew services stop factory-control-plane
    TEXT
  end

  test do
    assert_equal "v#{version}", shell_output("#{bin}/factory-control-plane version").strip
  end
end
