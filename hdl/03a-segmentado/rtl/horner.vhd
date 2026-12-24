-- Polinomio de grado 4 por Horner en coma fija Q1.15, en VHDL-2008:
-- la misma entidad y el mismo comportamiento ciclo a ciclo que rtl/horner.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity horner is
  generic (
    W      : positive := 16;   -- bits de x, de los coeficientes y de y
    F      : positive := 15;   -- bits fraccionarios
    ETAPAS : positive := 4);   -- segmentos de lógica: 1, 2 o 4
  port (
    clk, rst, val_ent  : in  std_logic;
    x                  : in  signed(W-1 downto 0);
    c0, c1, c2, c3, c4 : in  signed(W-1 downto 0);
    val_sal            : out std_logic;
    y                  : out signed(W-1 downto 0));
end entity;

architecture rtl of horner is
  constant PASO : positive := 4 / ETAPAS;
  type vec_t is array (0 to 4) of signed(W-1 downto 0);
  type coef_t is array (0 to 3) of signed(W-1 downto 0);
  signal a, xa    : vec_t;              -- acumulado y x a la entrada de cada paso
  signal k        : coef_t;             -- coeficiente que suma cada paso
  signal va       : std_logic_vector(0 to 4);
  signal xr, k0, k1, k2, k3, k4 : signed(W-1 downto 0);
  signal vr       : std_logic;
begin
  entrada : process (clk)
  begin
    if rising_edge(clk) then
      xr <= x;
      k0 <= c0; k1 <= c1; k2 <= c2; k3 <= c3; k4 <= c4;
      vr <= '0' when rst = '1' else val_ent;
    end if;
  end process;

  a(0) <= k4;  xa(0) <= xr;  va(0) <= vr;
  k(0) <= k3;  k(1) <= k2;  k(2) <= k1;  k(3) <= k0;

  pasos : for i in 0 to 3 generate
    signal p : signed(2*W-1 downto 0);
    signal s : signed(W-1 downto 0);
  begin
    p <= a(i) * xa(i);                    -- producto: un DSP
    s <= p(F+W-1 downto F) + k(i);        -- trunca F bits y suma (sin resize)
    con_registro : if (i + 1) mod PASO = 0 generate
      process (clk)
      begin
        if rising_edge(clk) then
          a(i+1)  <= s;
          xa(i+1) <= xa(i);
          va(i+1) <= '0' when rst = '1' else va(i);
        end if;
      end process;
    else generate
      a(i+1)  <= s;
      xa(i+1) <= xa(i);
      va(i+1) <= va(i);
    end generate;
  end generate;

  y       <= a(4);
  val_sal <= va(4);
end architecture;
