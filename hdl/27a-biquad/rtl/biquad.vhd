-- Biquad en forma directa I y coma fija, en VHDL-2008: la misma entidad
-- que biquad.v. modo: 0 redondea, 1 trunca hacia 0. re: realimenta el
-- error de redondeo (2e[n-1] - e[n-2]). sat: 1 satura.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity biquad is
  generic (W : positive := 16; C : positive := 18);
  port (
    clk, rst, val_ent  : in  std_logic;
    x                  : in  signed(W-1 downto 0);
    b0, b1, b2, a1, a2 : in  signed(C-1 downto 0);
    modo, re, sat      : in  std_logic;
    val_sal            : out std_logic;
    y                  : out signed(W-1 downto 0);
    desb               : out std_logic);
end entity;

architecture rtl of biquad is
  constant FC : natural  := C - 2;
  constant WA : positive := W + C + 3;
  constant WS : positive := WA + 1 - FC;
  signal x0, x1, x2, yr, y2 : signed(W-1 downto 0) := (others => '0');
  signal ff     : signed(WA-1 downto 0);
  signal e1, e2 : signed(FC+1 downto 0) := (others => '0');
  signal v1, v2 : std_logic;
begin
  y <= yr;
  process (clk)
    variable acc         : signed(WA-1 downto 0);
    variable desv, suma  : signed(WA downto 0);
    variable s           : signed(WS-1 downto 0);
    variable fuera       : boolean;
    variable e           : signed(FC+1 downto 0);
  begin
    if rising_edge(clk) then
      -- etapa 1: línea de retardo de la entrada
      if rst = '1' then
        x0 <= (others => '0');  x1 <= (others => '0');  x2 <= (others => '0');
      elsif val_ent = '1' then
        x0 <= x;  x1 <= x0;  x2 <= x1;
      end if;
      v1 <= '0' when rst = '1' else val_ent;
      -- etapa 2: parte no recursiva
      if v1 = '1' then
        ff <= resize(b0 * x0, WA) + resize(b1 * x1, WA) + resize(b2 * x2, WA);
      end if;
      v2 <= '0' when rst = '1' else v1;
      -- etapa 3: el lazo, redondeo y saturación
      acc := ff - resize(a1 * yr, WA) - resize(a2 * y2, WA);
      if re = '1' then
        acc := acc + shift_left(resize(e1, WA), 1) - resize(e2, WA);
      end if;
      if modo = '1' then
        desv := (others => '0');
        if acc(WA-1) = '1' then
          desv := shift_left(to_signed(1, WA + 1), FC) - 1;
        end if;
      else
        desv := shift_left(to_signed(1, WA + 1), FC - 1);
      end if;
      suma  := resize(acc, WA + 1) + desv;
      s     := suma(WA downto FC);
      e     := signed("00" & suma(FC-1 downto 0)) - desv(FC+1 downto 0);
      fuera := s(WS-1 downto W-1) /= (WS-W downto 0 => s(WS-1));
      if rst = '1' then
        yr <= (others => '0');  y2 <= (others => '0');  desb <= '0';
        e1 <= (others => '0');  e2 <= (others => '0');
      elsif v2 = '1' then
        if fuera and sat = '1' then
          yr <= (others => not s(WS-1));    -- máximo o mínimo
          yr(W-1) <= s(WS-1);
        else
          yr <= s(W-1 downto 0);
        end if;
        y2   <= yr;
        e1   <= e;
        e2   <= e1;
        desb <= '1' when fuera else '0';
      end if;
      val_sal <= '0' when rst = '1' else v2;
    end if;
  end process;
end architecture;
