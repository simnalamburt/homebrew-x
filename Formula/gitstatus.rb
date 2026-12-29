class Gitstatus < Formula
  desc "Status daemon used by shell prompts"
  homepage "https://github.com/simnalamburt/gitstatus"
  url "https://github.com/simnalamburt/gitstatus/archive/70a9b7752aa2b9d34d17aa063e6b2db27cd3eb2e.tar.gz"
  version "1.5.5+simnalamburt.17.g70a9b77"
  sha256 "8eb50dfe359a54582027b5eef0175bce1347007b508967ad6f910426ad2229dc"
  license "GPL-3.0-or-later"
  head "https://github.com/simnalamburt/gitstatus.git", branch: "master"

  livecheck do
    skip "Pinned to a commit of a patched fork"
  end

  bottle do
    root_url "https://github.com/simnalamburt/homebrew-x/releases/download/gitstatus-1.5.5+simnalamburt.17.g70a9b77"
    sha256 cellar: :any_skip_relocation, arm64_golden_gate: "969a7be2bc6f11f16b1ff93a8dfd24a3b350410ceac7d1525f4f5d47cd51ef69"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:       "94985300ef31a649088799aa5ceb127c68e208c40f3204e245b9fa258d0351d0"
    sha256 cellar: :any_skip_relocation, arm64_sequoia:     "14ae2b10f8245485901395bf2f0e4356414b471303e5797a28adef17888c9f44"
    sha256 cellar: :any,                 arm64_linux:       "73e9c68276e6e47c55934efd5cf6dbbdabc5c0838ddf368a981acbcc882f81df"
    sha256 cellar: :any,                 x86_64_linux:      "09cef42babc898c6e2bab20ce50f60e66454b8aa023585db29b7d8e9de5949a6"
  end

  depends_on "cmake" => :build

  uses_from_macos "zlib"

  on_macos do
    depends_on "libiconv" => :build
  end

  resource "libgit2" do
    url "https://github.com/libgit2/libgit2/archive/refs/tags/v2.0.0.tar.gz"
    sha256 "8abf4c52a1494031a50ba2e9627027dee21a0c8b146b83b4c913eec21d9782f5"
  end

  def install
    if OS.mac?
      inreplace "build",
                'brew_prefix="$(command brew --prefix)"',
                "brew_prefix=\"#{HOMEBREW_PREFIX}\""
    end

    if OS.linux?
      # glibc static PIE can crash in Homebrew's Linux sandbox during the
      # build script's smoke test; keep Homebrew's system runtime dynamic.
      inreplace "build" do |s|
        s.sub!(
          "  linux)\n    gitstatus_ldflags=\"$gitstatus_ldflags ${static_pie:--static}\"",
          "  linux)\n    gitstatus_ldflags=\"$gitstatus_ldflags\"",
        )
      end
    end

    (buildpath/"deps").mkpath
    cp resource("libgit2").cached_download,
       buildpath/"deps/libgit2-v2.0.0.tar.gz"

    system "./build"

    bin.install "usrbin/gitstatusd"
    pkgshare.install "gitstatus.plugin.sh", "gitstatus.plugin.zsh"
    pkgshare.install "gitstatus.prompt.sh", "gitstatus.prompt.zsh"
  end

  def caveats
    <<~EOS
      Add this to your shell startup file, such as ~/.zshrc or ~/.bashrc:

        export GITSTATUS_DAEMON=#{HOMEBREW_PREFIX}/bin/gitstatusd
    EOS
  end

  test do
    assert_match version.to_s.split("+").first, shell_output("#{bin}/gitstatusd --version")

    system "git", "init", "--initial-branch=main", testpath/"repo"
    system "git", "-C", testpath/"repo", "config", "user.name", "Your Name"
    system "git", "-C", testpath/"repo", "config", "user.email", "you@example.com"
    system "git", "-C", testpath/"repo", "commit", "--allow-empty",
           "--allow-empty-message", "--no-gpg-sign", "-m", ""

    response = pipe_output(bin/"gitstatusd", "hello\037#{testpath}/repo\036")
    assert_match "hello", response
    assert_match "#{testpath}/repo", response
    assert_match "main", response
  end
end
