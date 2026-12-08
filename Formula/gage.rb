class Gage < Formula
  include Language::Python::Shebang

  desc "Catches docs that drifted from the code they describe"
  homepage "https://github.com/JACK-COM/gage"
  # scripts/release.sh in the gage repository sets url and sha256 at each release
  url "https://github.com/JACK-COM/gage/archive/refs/tags/v0.16.3.tar.gz"
  sha256 "391d158e86dc8a359c06667044487871bae0bfcb4fc744d0f2d81342bf3eeb54"
  license "MIT"

  depends_on "python@3.14"

  def install
    libexec.install Dir["src/gage/*"]
    rewrite_shebang detected_python_shebang, libexec/"gage.py"
    bin.install_symlink libexec/"gage.py" => "gage"
  end

  def caveats
    <<~EOS
      To guard commits, add this to your pre-commit hook:
        gage check --staged
      The guide shows lefthook and CI:
        https://github.com/JACK-COM/homebrew-panoply/blob/main/docs/gage/README.md
    EOS
  end

  test do
    # the selftest builds its own repository with every kind of finding planted
    assert_match "selftest ok", shell_output("#{bin}/gage selftest")
    assert_match version.to_s, shell_output("#{bin}/gage --version")
    assert_match "not inside a git repository", shell_output("#{bin}/gage audit --all --root #{testpath} 2>&1", 2)
  end
end
