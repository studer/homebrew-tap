class Blean < Formula
  desc "Experimental independent checker for Lean proofs written in Blood"
  homepage "https://github.com/querygraph/blean"
  url "https://github.com/querygraph/blean/archive/e9a2bf880465e8afc15d3af4238d7e4870863145.tar.gz"
  version "0.1.0.20261229"
  sha256 "b8925ef5490d085db951497e7bb28df75ccd08152648e89791fa591244f3dfd8"
  license "Apache-2.0"
  revision 1

  depends_on arch: :arm64
  depends_on macos: :sequoia

  # Override the snapshot's 0.0.25 pin with a tested compiler and matching std-store.
  resource "blood" do
    url "https://github.com/anomalyco/blood/releases/download/v0.0.28/blood-0.0.28-macos-arm64.tar.gz"
    sha256 "67037f4b13d6e8eacfd9f320dac2a02f9f6fe393263bed06d02ba281db2d9ee1"
  end

  deny_network_access! [:build, :test]

  def install
    compiler = buildpath/".tools"
    resource("blood").stage do
      compiler.install "blood", "blood-dev", "std-store"
    end

    ENV["BLOOD_TOOLCHAIN"] = "local"
    ENV["BLOOD_OFFLINE"] = "1"
    system "sh", "tools/blood.sh", "build", "--release", "-o", buildpath/"blean"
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
