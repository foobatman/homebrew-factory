class FactoryControlPlane < Formula
  desc "Keeps the factory's tasks and hands them to each developer's runner"
  homepage "https://github.com/foobatman/mindstack-factory-control-plane"
  version "0.1.2"
  license "Apache-2.0"

  on_macos do
    url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.2/factory-control-plane-darwin-arm64.tar.gz"
    sha256 "82c3e3df3f978f2cae4465e1a87c5ae8269efbe47cfe422208339e53ff9f5e0b"
    depends_on arch: :arm64
  end
  on_linux do
    on_intel do
      url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.2/factory-control-plane-linux-amd64.tar.gz"
      sha256 "4ba7d8ca14167849bbf71a6410c79d0883e680313b7aa1b48cf5458a92882c9e"
    end
    on_arm do
      url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.2/factory-control-plane-linux-arm64.tar.gz"
      sha256 "e9fb5065cf2f9d3d1f68277be12a4ba306d066395ea47c5d3a42b45561e448f3"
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
