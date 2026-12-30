class Blean < Formula
  desc "Experimental independent checker for Lean proofs written in Blood"
  homepage "https://github.com/querygraph/blean"
  url "https://github.com/querygraph/blean.git",
      revision: "e9a2bf880465e8afc15d3af4238d7e4870863145"
  version "0.1.0.20261229"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :sequoia

  # Keep the compiler and its standard library at the exact version
  # specified by package.blood at the pinned revision.
  resource "blood" do
    url "https://github.com/anomalyco/blood/releases/download/v0.0.25/blood-0.0.25-macos-arm64.tar.gz"
    sha256 "d480f13c805a11a829297fd5dcc9cb0cef71fbcbbacae87725dd3edaabdbe566"
  end

  def install
    compiler = buildpath/".tools/blood-0.0.25-macos-arm64"
    compiler.mkpath
    resource("blood").stage do
      compiler.install Dir["*"]
    end

    ENV.prepend_path "PATH", compiler
    ENV["BLOOD_TOOLCHAIN"] = "local"
    system compiler/"blood", "build", "--release", "-o", "blean"
    bin.install "blean"
  end

  def caveats
    <<~EOS
      This is an experimental BLean snapshot. Use "blean native" to check
      Lean source fragments or NDJSON exports with BLean's own checker.
      The separate "blean check" command requires Gruszka, which is not
      bundled by this formula. Continue verifying proofs with standard Lean.
    EOS
  end

  test do
    (testpath/"valid.lean").write <<~EOS
      theorem selfImp (P : Prop) : P → P :=
        fun (h : P) => h
    EOS
    (testpath/"invalid.lean").write <<~EOS
      theorem invalid (P Q : Prop) : P → Q :=
        fun (h : P) => h
    EOS

    system bin/"blean", "native", "valid.lean"
    (testpath/"valid.ndjson").write shell_output("#{bin}/blean export valid.lean")
    system bin/"blean", "native", "-j", "1", "valid.ndjson"
    shell_output("#{bin}/blean native invalid.lean 2>&1", 1)
  end
end
