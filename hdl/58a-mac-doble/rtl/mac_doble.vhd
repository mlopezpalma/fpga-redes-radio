-- Dos productos escalares INT8 con un solo multiplicador, en VHDL-2008: la
-- misma entidad y los mismos ciclos que rtl/mac_doble.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mac_doble is
  generic (
    NLOG : positive := 10;
    G    : positive := 7;
    WA   : positive := 26);   -- 16 + NLOG
  port (
    clk, rst              : in  std_logic;
    val, primero, ultimo  : in  std_logic;
    a, w1, w2             : in  signed(7 downto 0);
    desp                  : in  unsigned(4 downto 0);
    relu                  : in  std_logic;
    y1, y2                : out signed(7 downto 0);
    acc1, acc2            : out signed(WA-1 downto 0);
    val_sal               : out std_logic);
end entity;

architecture rtl of mac_doble is
  constant WR : positive := maximum(WA, 31) + 2;
  signal a1, w11, w21   : signed(7 downto 0);
  signal p2             : signed(34 downto 0);
  signal sp             : signed(35 downto 0);
  signal c              : unsigned(2 downto 0) := "000";
  signal t1, t2         : signed(WA-1 downto 0);
  signal v1, pr1, ul1, v2, pr2, ul2 : std_logic := '0';
  signal pd3, cg3, ul3, fin4        : std_logic := '0';

  function recorta(r : signed(WR-1 downto 0); rl : std_logic) return signed is
  begin
    if r < 0 and rl = '1' then return to_signed(0, 8);
    elsif r > 127 then         return to_signed(127, 8);
    elsif r < -128 then        return to_signed(-128, 8);
    else                       return r(7 downto 0);
    end if;
  end function;
begin
  process (clk)
    variable k      : signed(26 downto 0);
    variable s1, s2 : signed(18 downto 0);
    variable rnd    : signed(WR-1 downto 0);
  begin
    if rising_edge(clk) then
      -- etapa 1: registros de entrada
      a1 <= a; w11 <= w1; w21 <= w2;
      pr1 <= primero; ul1 <= ultimo;
      v1  <= val and not rst;
      -- etapa 2: presumador y producto de 27 x 8 bits
      k  := shift_left(resize(w11, 27), 18) + resize(w21, 27);
      p2 <= k * a1;
      pr2 <= pr1; ul2 <= ul1;
      v2  <= v1 and not rst;
      -- etapa 3: acumulador del DSP por grupos de G productos
      if v2 = '1' then
        sp <= resize(p2, 36) when c = 0 else sp + p2;
        if c = 0 then pd3 <= pr2; end if;
        c   <= "000" when (ul2 = '1' or c = G - 1) else c + 1;
        ul3 <= ul2;
      end if;
      cg3 <= v2 and (ul2 or (c ?= G - 1));
      if rst = '1' then c <= "000"; cg3 <= '0'; end if;
      -- etapa 4: separar las dos sumas y acumular
      s2 := resize(sp(17 downto 0), 19);
      s1 := resize(sp(35 downto 18), 19);
      if sp(17) = '1' then s1 := s1 + 1; end if;    -- el préstamo
      if cg3 = '1' and pd3 = '1' then
        t1 <= resize(s1, WA);
        t2 <= resize(s2, WA);
      elsif cg3 = '1' then
        t1 <= t1 + s1;
        t2 <= t2 + s2;
      end if;
      fin4 <= cg3 and ul3 and not rst;
      -- etapa 5: requantización, saturación y ReLU
      if fin4 = '1' then
        rnd := (others => '0');
        if desp /= 0 then
          rnd := shift_left(to_signed(1, WR), to_integer(desp) - 1);
        end if;
        y1 <= recorta(shift_right(resize(t1, WR) + rnd, to_integer(desp)), relu);
        y2 <= recorta(shift_right(resize(t2, WR) + rnd, to_integer(desp)), relu);
        acc1 <= t1; acc2 <= t2;
      end if;
      val_sal <= fin4 and not rst;
    end if;
  end process;
end architecture;
