-- Ventana 3x3 deslizante con dos line buffers: la misma entidad que ventana3x3.v
-- (puertos, latencia de 2 ciclos y orden de la ventana, ver el .v).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ventana3x3 is
  generic (ANCHO : integer := 160; BPP : integer := 8);
  port (
    clk, rst, val_e, sof_e : in  std_logic;
    pix_e                  : in  std_logic_vector(BPP-1 downto 0);
    val_s, sof_s, dentro   : out std_logic;
    ventana                : out std_logic_vector(9*BPP-1 downto 0));
end entity;

architecture rtl of ventana3x3 is
  function log2c(n : integer) return integer is
    variable r : integer := 0;
  begin
    while 2**r < n loop r := r + 1; end loop;
    return r;
  end function;
  constant AW : integer := log2c(ANCHO);
  subtype palabra is std_logic_vector(2*BPP-1 downto 0);
  type memoria is array (0 to ANCHO-1) of palabra;
  signal mem : memoria := (others => (others => '0'));
  type fila_px is array (0 to 8) of std_logic_vector(BPP-1 downto 0);
  signal w : fila_px := (others => (others => '0'));
  signal col  : unsigned(AW-1 downto 0) := (others => '0');
  signal fila : unsigned(1 downto 0) := "00";
  signal rd   : palabra := (others => '0');
  signal pix1 : std_logic_vector(BPP-1 downto 0) := (others => '0');
  signal dir1 : unsigned(AW-1 downto 0) := (others => '0');
  signal v1, s1, d1, vs, ss, ds : std_logic := '0';
begin
  -- etapa 1: lectura de la memoria y registro del píxel
  etapa1 : process (clk)
    variable c : unsigned(AW-1 downto 0);
    variable f : unsigned(1 downto 0);
    variable fin : boolean;
  begin
    if rising_edge(clk) then
      c := (others => '0') when sof_e = '1' else col;
      f := "00" when sof_e = '1' else fila;
      fin := c = ANCHO - 1;
      if val_e = '1' then
        rd   <= mem(to_integer(c));
        pix1 <= pix_e;
        dir1 <= c;
        d1   <= '1' when c >= 2 and f = 2 else '0';
        s1   <= sof_e;
        col  <= (others => '0') when fin else c + 1;
        fila <= f + 1 when fin and f /= 2 else f;
      end if;
      v1 <= val_e;
      if rst = '1' then
        col <= (others => '0'); fila <= "00"; v1 <= '0';
      end if;
    end if;
  end process;

  -- etapa 2: escritura de la memoria y desplazamiento de la ventana
  etapa2 : process (clk)
  begin
    if rising_edge(clk) then
      if v1 = '1' then
        mem(to_integer(dir1)) <= rd(BPP-1 downto 0) & pix1;
        w(0) <= w(1); w(1) <= w(2); w(2) <= rd(2*BPP-1 downto BPP);
        w(3) <= w(4); w(4) <= w(5); w(5) <= rd(BPP-1 downto 0);
        w(6) <= w(7); w(7) <= w(8); w(8) <= pix1;
        ds <= d1;
        ss <= s1;
      end if;
      vs <= v1;
      if rst = '1' then vs <= '0'; end if;
    end if;
  end process;

  val_s <= vs; sof_s <= ss; dentro <= ds;
  salida : for k in 0 to 8 generate
    ventana((k+1)*BPP-1 downto k*BPP) <= w(k);
  end generate;
end architecture;
