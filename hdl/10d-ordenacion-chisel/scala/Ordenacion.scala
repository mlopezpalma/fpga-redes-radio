//> using scala 2.13.16
//> using dep org.chipsalliance::chisel:7.17.0
//> using plugin org.chipsalliance:::chisel-plugin:7.17.0
//> using options -language:reflectiveCalls
// La red de 10a en Chisel. Uso: scala-cli run scala/ → rtl/ordenacion.sv
import chisel3._
import chisel3.util.Cat
import circt.stage.ChiselStage

object Redes {
  // Batcher par-impar, recursiva, como redes.par_impar de 10a
  def parImpar(n: Int): Seq[(Int, Int)] = {
    def mezcla(lo: Int, hi: Int, r: Int): Seq[(Int, Int)] =
      if (2 * r < hi - lo)
        mezcla(lo, hi, 2 * r) ++ mezcla(lo + r, hi, 2 * r) ++
          (lo + r until hi - r by 2 * r).map(i => (i, i + r))
      else Seq((lo, lo + r))
    def ordena(lo: Int, hi: Int): Seq[(Int, Int)] =
      if (hi - lo < 1) Seq()
      else {
        val m = lo + (hi - lo) / 2
        ordena(lo, m) ++ ordena(m + 1, hi) ++ mezcla(lo, hi, 1)
      }
    ordena(0, n - 1)
  }
  // primera capa libre de los dos cables de cada comparador
  def capas(red: Seq[(Int, Int)], n: Int): Seq[Seq[(Int, Int)]] = {
    val libre = Array.fill(n)(0)
    val out = scala.collection.mutable.ArrayBuffer[Seq[(Int, Int)]]()
    for ((a, b) <- red) {
      val c = libre(a) max libre(b)
      if (c == out.length) out += Seq()
      out(c) = out(c) :+ ((a, b))
      libre(a) = c + 1; libre(b) = c + 1
    }
    out.toSeq
  }
}

class Ordenacion(n: Int = 8, w: Int = 8) extends RawModule {
  override def desiredName = "ordenacion"
  val clk = IO(Input(Clock()))
  val rst = IO(Input(Bool()))                // síncrono, activo alto
  val ent_val = IO(Input(Bool()))
  val ent = IO(Input(UInt((n * w).W)))
  val sal_val = IO(Output(Bool()))
  val sal = IO(Output(UInt((n * w).W)))
  withClockAndReset(clk, rst) {
    var x: Seq[UInt] = (0 until n).map(i => ent(i * w + w - 1, i * w))
    var v: Bool = ent_val
    for (capa <- Redes.capas(Redes.parImpar(n), n)) {
      val y = Array.tabulate(n)(x(_))       // los cables sin comparador pasan
      for ((a, b) <- capa) {
        val menor = x(b) < x(a)             // un restador de W bits
        y(a) = Mux(menor, x(b), x(a))
        y(b) = Mux(menor, x(a), x(b))
      }
      x = y.toSeq.map(RegNext(_))           // datos sin reset
      v = RegNext(v, false.B)               // la validez, con reset
    }
    sal := Cat(x.reverse)
    sal_val := v
  }
}

object Genera extends App {
  ChiselStage.emitSystemVerilogFile(new Ordenacion(),
    Array("--target-dir", "rtl"),
    Array("-disable-all-randomization", "-strip-debug-info",
      "-lowering-options=disallowLocalVariables"))   // Icarus 11 no lee automatic
  // las capas de verificación salen vacías: no hacen falta
  new scala.reflect.io.Directory(new java.io.File("rtl/verification"))
    .deleteRecursively()
  new java.io.File("rtl/filelist.f").delete()
}
