class FactoryControlPlane < Formula
  desc "Keeps the factory's tasks and hands them to each developer's runner"
  homepage "https://github.com/foobatman/mindstack-factory-control-plane"
  version "0.1.1"
  license "Apache-2.0"

  on_macos do
    url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.1/factory-control-plane-darwin-arm64.tar.gz"
    sha256 "7a908451098851a1313b7a40bea08f0b637ae92e0e4726a05d72f99829c78413"
    depends_on arch: :arm64
  end
  on_linux do
    on_intel do
      url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.1/factory-control-plane-linux-amd64.tar.gz"
      sha256 "8e69d569f8b8d9706465029345a2e0604ce0a3ecedd23d9bba455ff987ad7d8c"
    end
    on_arm do
      url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.1/factory-control-plane-linux-arm64.tar.gz"
      sha256 "0d03d4a6097419a8436c0b9262793e2297936f8630f66f9b812344c8eabf2a5f"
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
