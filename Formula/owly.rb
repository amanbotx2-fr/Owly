class Owly < Formula
  desc "Developer-first macOS storage intelligence CLI"
  homepage "https://github.com/amanbotx2-fr/Owly"
  url "https://github.com/amanbotx2-fr/Owly/releases/download/v2.0.0/owly-2.0.0-universal-apple-darwin.tar.gz"
  sha256 "54a040922f42004c2161a8e6b41260b4d8ac8f4e9c7715cdb3dcb417013bb64a"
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
