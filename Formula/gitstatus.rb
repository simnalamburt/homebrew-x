class Gitstatus < Formula
  desc "Status daemon used by shell prompts"
  homepage "https://github.com/simnalamburt/gitstatus"
  url "https://github.com/simnalamburt/gitstatus/archive/21242047dfa06eeef77687c5e41200f1f63b48e5.tar.gz"
  version "1.5.5+simnalamburt.18.g2124204"
  sha256 "e7c401afe442ef3625a2f6eff5851359f72bf8f78a35a5b53edbc84a2dc72b99"
  license "GPL-3.0-or-later"
  head "https://github.com/simnalamburt/gitstatus.git", branch: "master"

  livecheck do
    skip "Pinned to a commit of a patched fork"
  end

  bottle do
    root_url "https://github.com/simnalamburt/homebrew-x/releases/download/gitstatus-1.5.5+simnalamburt.18.g2124204"
    sha256 cellar: :any_skip_relocation, arm64_golden_gate: "82eb72d3097a4d42584e735b4084d9f91013a718f1e394faf728fa8d6fb080db"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:       "9948d33eb5d15225b6a7ea4a06da2b81eaee777b6e0f165ef1de107f5fbb0c9e"
    sha256 cellar: :any_skip_relocation, arm64_sequoia:     "c874801206436b93824dcfc1b58ce4484a5438aeaa616be681cb8dee8c9608a5"
    sha256 cellar: :any,                 arm64_linux:       "d8f592b6ff6d52f2b025efaedd7ec7ad78421fad2dbd9e0f4232de3b6a24f58e"
    sha256 cellar: :any,                 x86_64_linux:      "24c9aa98be62f060ad85100955f1dca7b29c1ed78cb0b22d4531810519511478"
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
