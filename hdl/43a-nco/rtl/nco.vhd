-- NCO en VHDL-2008: el mismo diseño que rtl/nco.v, con la tabla
-- calculada al elaborar (ieee.math_real) en vez de leída de un fichero.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

entity nco is
  generic (
    N : positive := 32;   -- bits del acumulador de fase
    P : positive := 12;   -- bits de fase que direccionan la tabla
    A : positive := 16);  -- bits de la amplitud (con signo)
  port (
    clk    : in  std_logic;
    rst    : in  std_logic;
    fcw    : in  std_logic_vector(N-1 downto 0);
    seno   : out signed(A-1 downto 0);
    coseno : out signed(A-1 downto 0));
end entity;

architecture rtl of nco is
  constant M : positive := P - 2;
  type tabla_t is array (0 to 2**M - 1) of unsigned(A-2 downto 0);

  function hace_tabla return tabla_t is
    variable t : tabla_t;
  begin
    for k in t'range loop
      t(k) := to_unsigned(integer(round(real(2**(A-1) - 1) *
                sin(MATH_PI / 2.0 * (real(k) + 0.5) / real(2**M)))), A-1);
    end loop;
    return t;
  end function;

  constant TABLA : tabla_t := hace_tabla;
  signal fase         : unsigned(N-1 downto 0) := (others => '0');
  signal dir_s, dir_c : unsigned(M-1 downto 0);
  signal neg_s, neg_c : std_logic;
  signal ms, mc       : unsigned(A-2 downto 0);
  signal ns, nc       : std_logic;
begin
  process (clk)
    variable ps, pc : unsigned(P-1 downto 0);
  begin
    if rising_edge(clk) then
      -- etapa 1: acumulador de fase
      if rst = '1' then
        fase <= (others => '0');
      else
        fase <= fase + unsigned(fcw);
      end if;
      -- etapa 2: cuadrante y dirección
      ps := fase(N-1 downto N-P);
      pc := ps + 2**M;
      dir_s <= not ps(M-1 downto 0) when ps(M) = '1' else ps(M-1 downto 0);
      dir_c <= not pc(M-1 downto 0) when pc(M) = '1' else pc(M-1 downto 0);
      neg_s <= ps(P-1);
      neg_c <= pc(P-1);
      -- etapa 3: lectura síncrona de la tabla
      ms <= TABLA(to_integer(dir_s));
      mc <= TABLA(to_integer(dir_c));
      ns <= neg_s;
      nc <= neg_c;
      -- etapa 4: signo
      seno   <= -signed('0' & ms) when ns = '1' else signed('0' & ms);
      coseno <= -signed('0' & mc) when nc = '1' else signed('0' & mc);
    end if;
  end process;
end architecture;
