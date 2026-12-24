-- Producto en coma fija Q(W-F).F con fixed_pkg: redondeo convergente
-- (al par) y saturación, las dos opciones por defecto de resize.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.fixed_float_types.all;
use ieee.fixed_pkg.all;

entity producto_q is
  generic (
    W : positive := 16;   -- bits de a, b e y (con signo)
    F : natural  := 15);  -- bits fraccionarios
  port (
    clk : in  std_logic;
    rst : in  std_logic;
    a   : in  signed(W-1 downto 0);
    b   : in  signed(W-1 downto 0);
    y   : out signed(W-1 downto 0));
end entity;

architecture rtl of producto_q is
  constant L : integer := W - F - 1;          -- índice del bit de signo
  subtype q_t is sfixed(L downto -F);         -- formato de a, b e y
  signal p : sfixed(2*L + 1 downto -2*F);     -- producto exacto
begin
  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        p <= (others => '0');
        y <= (others => '0');
      else
        -- etapa 1: producto exacto (un DSP)
        p <= to_sfixed(std_logic_vector(a), q_t'high, q_t'low) *
             to_sfixed(std_logic_vector(b), q_t'high, q_t'low);
        -- etapa 2: vuelta al formato de salida
        y <= signed(to_slv(resize(p, q_t'high, q_t'low,
                                  fixed_saturate, fixed_round)));
      end if;
    end if;
  end process;
end architecture;
