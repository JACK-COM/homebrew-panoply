class Gage < Formula
  include Language::Python::Shebang

  desc "Catches docs that drifted from the code they describe"
  homepage "https://github.com/JACK-COM/gage"
  # scripts/release.sh in the gage repository sets url and sha256 at each release
  url "https://github.com/JACK-COM/gage/archive/refs/tags/v0.18.1.tar.gz"
  sha256 "b99a98c72a4896f32f80ed7727254e87f8d7c21267431226873c71f6690f91a6"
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
