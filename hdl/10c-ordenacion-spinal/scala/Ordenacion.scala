//> using scala 2.13.16
//> using dep com.github.spinalhdl::spinalhdl-core:1.15.1
//> using dep com.github.spinalhdl::spinalhdl-lib:1.15.1
//> using plugin com.github.spinalhdl::spinalhdl-idsl-plugin:1.15.1
// La red de 10a en SpinalHDL. Uso: scala-cli run scala/ → rtl/ordenacion.v
import spinal.core._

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

class Ordenacion(n: Int = 8, w: Int = 8) extends Component {
  val io = new Bundle {
    val clk, rst, ent_val = in Bool()
    val ent = in UInt (n * w bits)
    val sal_val = out Bool()
    val sal = out UInt (n * w bits)
  }
  noIoPrefix()
  setDefinitionName("ordenacion")
  val dominio = ClockDomain(io.clk, io.rst,
    config = ClockDomainConfig(resetKind = SYNC, resetActiveLevel = HIGH))
  new ClockingArea(dominio) {
    var x: Seq[UInt] = (0 until n).map(i => io.ent(i * w, w bits))
    var v = io.ent_val
    for (capa <- Redes.capas(Redes.parImpar(n), n)) {
      val y = Array.tabulate(n)(x(_))       // los cables sin comparador pasan
      for ((a, b) <- capa) {
        val menor = x(b) < x(a)             // un restador de W bits
        y(a) = Mux(menor, x(b), x(a))
        y(b) = Mux(menor, x(a), x(b))
      }
      x = y.toSeq.map(RegNext(_))           // datos sin reset
      v = RegNext(v) init (False)           // la validez, con reset
    }
    io.sal := Cat(x).asUInt                 // en SpinalHDL, el primero va abajo
    io.sal_val := v
  }
}

object Genera extends App {
  SpinalConfig(targetDirectory = "rtl", oneFilePerComponent = false)
    .generateVerilog(new Ordenacion())
}
