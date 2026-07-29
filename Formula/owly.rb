class Owly < Formula
  desc "Developer-first macOS storage intelligence CLI"
  homepage "https://github.com/amanbotx2-fr/Owly"
  url "https://github.com/amanbotx2-fr/Owly/releases/download/v1.0.0/owly-1.0.0-universal-apple-darwin.tar.gz"
  version "1.0.0"
  sha256 "580b78ccd3c07e3770035352028906e45b2c42e2a76db41c453d750f568a8e04"
  license "MIT"

  depends_on macos: :ventura

  def install
    libexec.install "owly", "Owly_StorageCore.bundle"
    bin.write_exec_script libexec/"owly"
  end

  test do
    assert_equal "1.0.0\n", shell_output("#{bin}/owly --version")

    fixture = testpath/"fixture"
    fixture.mkpath
    (fixture/"sample.txt").write("Owly Homebrew smoke test\n")
    output = shell_output("#{bin}/owly scan #{fixture} --json")
    assert_match '"schemaVersion":1', output
  end
end
