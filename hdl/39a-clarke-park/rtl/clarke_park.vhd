-- Clarke y Park en VHDL-2008: el mismo diseño que rtl/clarke_park.v.
-- Park es la entidad cordic de 43b (hdl/43b-cordic/rtl/cordic.vhd).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity clarke_park is
  generic (
    W    : positive := 16;
    ITER : positive := 16;
    G    : positive := 4;
    CK   : natural  := 39797;   -- K·2^16
    CB   : natural  := 22977);  -- K/√3·2^16
  port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    val_ent : in  std_logic;
    ia      : in  signed(W-1 downto 0);
    ib      : in  signed(W-1 downto 0);
    theta   : in  unsigned(W-1 downto 0);
    val_sal : out std_logic;
    id      : out signed(W+1 downto 0);
    iq      : out signed(W+1 downto 0));
end entity;

architecture rtl of clarke_park is
  constant KA : signed(17 downto 0) := to_signed(CK, 18);
  constant KB : signed(17 downto 0) := to_signed(CB, 18);
  signal pa       : signed(W+17 downto 0);
  signal pb       : signed(W+19 downto 0);
  signal th1, z2  : unsigned(W-1 downto 0);
  signal xa, yb   : signed(W-1 downto 0);
  signal v1, v2   : std_logic;
  signal zr       : signed(W-1 downto 0);

  -- redondeo (quita 16 bits) y saturación a W bits
  function red_sat(p : signed) return signed is
    constant R   : signed := shift_right(p + 2**15, 16);
    constant MAX : integer := 2**(W-1) - 1;
  begin
    if R > MAX then
      return to_signed(MAX, W);
    elsif R < -MAX - 1 then
      return to_signed(-MAX - 1, W);
    end if;
    return resize(R, W);
  end function;
begin
  process (clk)
    variable s : signed(W+1 downto 0);
  begin
    if rising_edge(clk) then
      -- etapa 1: productos por constante
      s   := resize(ia, W+2) + shift_left(resize(ib, W+2), 1);
      pa  <= ia * KA;
      pb  <= s * KB;
      th1 <= theta;
      v1  <= '0' when rst = '1' else val_ent;
      -- etapa 2: redondeo, saturación y −theta
      xa  <= red_sat(pa);
      yb  <= red_sat(pb);
      z2  <= 0 - th1;
      v2  <= '0' when rst = '1' else v1;
    end if;
  end process;

  park : entity work.cordic
    generic map (W => W, ITER => ITER, G => G)
    port map (clk => clk, rst => rst, val_ent => v2,
              x_ent => xa, y_ent => yb, z_ent => z2,
              val_sal => val_sal, x_sal => id, y_sal => iq, z_sal => zr);
end architecture;
