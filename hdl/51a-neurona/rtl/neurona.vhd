-- Neurona cuantizada en VHDL-2008: la misma entidad y los mismos ciclos que
-- rtl/neurona.v (MAC, requantización con m0 y desp, ReLU con saturación).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity neurona is
  generic (
    BX   : positive := 8;
    BW   : positive := 8;
    NLOG : positive := 8;
    BM   : positive := 16;
    WA   : positive := 25);   -- BX + BW + NLOG + 1
  port (
    clk, rst              : in  std_logic;
    val, primero, ultimo  : in  std_logic;
    x       : in  unsigned(BX-1 downto 0);
    w       : in  signed(BW-1 downto 0);
    sesgo   : in  signed(WA-1 downto 0);
    m0      : in  unsigned(BM-1 downto 0);
    desp    : in  unsigned(5 downto 0);
    y       : out unsigned(BX-1 downto 0);
    val_sal : out std_logic);
end entity;

architecture rtl of neurona is
  constant WP : positive := WA + BM + 1;
  signal p         : signed(BX+BW downto 0);
  signal b1, acc   : signed(WA-1 downto 0);
  signal prod, t   : signed(WP-1 downto 0);
  signal v1, pr1, ul1, fin2, v3, v4 : std_logic := '0';
begin
  process (clk)
    variable r : signed(WP-1 downto 0);
  begin
    if rising_edge(clk) then
      -- etapa 1: producto x*w y sesgo
      p   <= signed('0' & x) * w;
      pr1 <= primero;
      ul1 <= ultimo;
      if val = '1' and primero = '1' then
        b1 <= sesgo;
      end if;
      -- etapa 2: acumulador
      if v1 = '1' and pr1 = '1' then
        acc <= b1 + resize(p, WA);
      elsif v1 = '1' then
        acc <= acc + resize(p, WA);
      end if;
      -- etapa 3: producto por m0
      if fin2 = '1' then
        prod <= resize(acc * signed('0' & m0), WP);
      end if;
      -- etapa 4: desplazamiento aritmético de desp - 1 bits
      if v3 = '1' then
        t <= shift_right(prod, to_integer(desp) - 1);
      end if;
      -- etapa 5: redondeo, ReLU y saturación
      if v4 = '1' then
        r := shift_right(t + 1, 1);
        if r(WP-1) = '1' then
          y <= (others => '0');
        elsif r(WP-2 downto BX) /= 0 then
          y <= (others => '1');
        else
          y <= unsigned(r(BX-1 downto 0));
        end if;
      end if;
      -- validez, con reset
      if rst = '1' then
        v1 <= '0'; fin2 <= '0'; v3 <= '0'; v4 <= '0'; val_sal <= '0';
      else
        v1 <= val;
        fin2 <= v1 and ul1;
        v3 <= fin2;
        v4 <= v3;
        val_sal <= v4;
      end if;
    end if;
  end process;
end architecture;
