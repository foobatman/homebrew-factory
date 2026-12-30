class FactoryControlPlane < Formula
  desc "Keeps the factory's tasks and hands them to each developer's runner"
  homepage "https://github.com/foobatman/mindstack-factory-control-plane"
  version "0.1.3"
  license "Apache-2.0"

  on_macos do
    url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.3/factory-control-plane-darwin-arm64.tar.gz"
    sha256 "b0226de007b3d583336602e68176190827c95f8da4a744d3d587466d208104f2"
    depends_on arch: :arm64
  end
  on_linux do
    on_intel do
      url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.3/factory-control-plane-linux-amd64.tar.gz"
      sha256 "76f496e1be66963add88671a6e5c2d0ef248e1b4989d6d9bcd647b68f2b0c4b7"
    end
    on_arm do
      url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.3/factory-control-plane-linux-arm64.tar.gz"
      sha256 "f3c7fd11232c94299913df8789b1a5ca211dc95a65e024113d1cfae0cdd26abc"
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
