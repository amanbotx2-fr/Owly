class Owly < Formula
  desc "Developer-first macOS storage intelligence CLI"
  homepage "https://github.com/amanbotx2-fr/Owly"
  url "https://github.com/amanbotx2-fr/Owly/releases/download/v2.0.0/owly-2.0.0-universal-apple-darwin.tar.gz"
  sha256 "084629f0fb51c1d2e3bdb0ac6f0098889ee87c3baf95cefb622fd7ec8437f932"
  license "MIT"

  depends_on macos: :ventura

  def install
    libexec.install "owly", "Owly_StorageCore.bundle"
    bin.write_exec_script libexec/"owly"
  end

  test do
    assert_equal "2.0.0\n", shell_output("#{bin}/owly --version")

    fixture = testpath/"fixture"
    fixture.mkpath
    (fixture/"sample.txt").write("Owly Homebrew smoke test\n")
    output = shell_output("#{bin}/owly scan #{fixture} --json")
    assert_match '"schemaVersion":1', output
  end
end
