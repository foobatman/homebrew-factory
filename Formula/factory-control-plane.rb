class FactoryControlPlane < Formula
  desc "Keeps the factory's tasks and hands them to each developer's runner"
  homepage "https://github.com/foobatman/mindstack-factory-control-plane"
  version "0.1.5"
  license "Apache-2.0"

  on_macos do
    url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.5/factory-control-plane-darwin-arm64.tar.gz"
    sha256 "6f9b86c948f5b46bdf50fbdd3f64ec6b6a110033c8d9f61e0d5043f411ce82ef"
    depends_on arch: :arm64
  end
  on_linux do
    on_intel do
      url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.5/factory-control-plane-linux-amd64.tar.gz"
      sha256 "d77b3c8b924b66f3dff31eb8292d177a9479945d5ea5f4aa87bb932c262ab2d2"
    end
    on_arm do
      url "https://github.com/foobatman/mindstack-factory-control-plane/releases/download/v0.1.5/factory-control-plane-linux-arm64.tar.gz"
      sha256 "e632e68ba71016a237984647537dfdd4dd55c9c17211238275ac3d70c47faccf"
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
