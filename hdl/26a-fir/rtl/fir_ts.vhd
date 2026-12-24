-- FIR en forma transpuesta con coeficientes simétricos (26a), VHDL-2008.
-- La misma entidad que rtl/fir_ts.v; los coeficientes se leen con textio.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity fir_ts is
  generic (
    N         : positive := 41;     -- tomas
    WX        : positive := 16;     -- bits de la entrada
    WC        : positive := 18;     -- bits de los coeficientes
    FRAC      : positive := 17;     -- bits fraccionarios de c
    WA        : positive := 34;     -- bits de las sumas (cota L1)
    WO        : positive := 16;     -- bits de la salida
    SIMETRICO : natural  := 1;      -- 1: c(k) = c(N-1-k)
    COEF      : string   := "fir_coef.hex");
  port (
    clk   : in  std_logic;
    rst   : in  std_logic;
    x     : in  signed(WX-1 downto 0);
    x_val : in  std_logic;
    y     : out signed(WO-1 downto 0);
    y_val : out std_logic);
end entity;

architecture rtl of fir_ts is
  type coef_t is array (0 to N-1) of signed(WC-1 downto 0);

  impure function lee_coef return coef_t is
    file f     : text open read_mode is COEF;
    variable l : line;
    variable v : std_logic_vector(4*((WC+3)/4)-1 downto 0);
    variable r : coef_t;
  begin
    for k in r'range loop
      readline(f, l);
      hread(l, v);
      r(k) := signed(v(WC-1 downto 0));
    end loop;
    return r;
  end function;

  -- como en Verilog: se queda con los WA bits bajos (dar la vuelta)
  function ajusta(v : signed) return signed is
    variable e : signed(v'length + WA - 1 downto 0) := resize(v, v'length + WA);
  begin
    return e(WA-1 downto 0);
  end function;

  constant C  : coef_t   := lee_coef;
  constant M  : positive := (N + 1) / 2 * SIMETRICO + N * (1 - SIMETRICO);
  type prod_t is array (0 to M-1) of signed(WX+WC-1 downto 0);
  type suma_t is array (0 to N) of signed(WA-1 downto 0);
  signal xr         : signed(WX-1 downto 0);
  signal p          : prod_t;
  signal s          : suma_t := (others => (others => '0'));
  signal v1, v2, v3 : std_logic;
begin
  process (clk)
    variable j  : natural;
    variable r  : signed(WA downto 0);
  begin
    if rising_edge(clk) then
      xr <= x;                                        -- etapa 1
      for k in 0 to M-1 loop                          -- etapa 2
        p(k) <= xr * C(k);
      end loop;
      for k in 0 to N-1 loop                          -- etapa 3
        j := k when k < M else N - 1 - k;
        if rst = '1' then
          s(k) <= (others => '0');
        elsif v2 = '1' then
          s(k) <= s(k+1) + ajusta(p(j));
        end if;
      end loop;
      r := shift_right(resize(s(0), WA+1) + 2**(FRAC-1), FRAC);   -- etapa 4
      if v3 = '1' then
        if r > 2**(WO-1) - 1 then
          y <= to_signed(2**(WO-1) - 1, WO);
        elsif r < -2**(WO-1) then
          y <= to_signed(-2**(WO-1), WO);
        else
          y <= r(WO-1 downto 0);
        end if;
      end if;
      if rst = '1' then
        v1 <= '0'; v2 <= '0'; v3 <= '0'; y_val <= '0';
      else
        v1 <= x_val; v2 <= v1; v3 <= v2; y_val <= v3;
      end if;
    end if;
  end process;
end architecture;
