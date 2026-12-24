-- Banco nativo (sin cocotb) para medir la velocidad de GHDL: estímulo de
-- un LFSR de 16 bits y una suma de comprobación de las salidas válidas.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_nativo is
  generic (CICLOS : natural := 1000);
end entity;

architecture banco of tb_nativo is
  signal clk, rst, ent_val, sal_val : std_logic := '0';
  signal x : signed(11 downto 0) := (others => '0');
  signal y : signed(14 downto 0);
begin
  u : entity work.suma_ventana port map (clk, rst, ent_val, x, sal_val, y);

  process
    variable lfsr : unsigned(15 downto 0) := x"ACE1";
    variable chk  : unsigned(31 downto 0) := (others => '0');
  begin
    rst <= '1';
    for k in 0 to CICLOS + 1 loop
      clk <= '1';
      wait for 5 ns;
      if sal_val = '1' then
        chk := chk + unsigned(resize(y, 32));
      end if;
      clk <= '0';
      if k = 1 then
        rst <= '0';
      end if;
      if k >= 1 then   -- LFSR de Galois, polinomio 0xB400
        lfsr := shift_right(lfsr, 1) xor (x"B400" and (15 downto 0 => lfsr(0)));
        x <= signed(lfsr(11 downto 0));
        ent_val <= lfsr(15) or lfsr(14);
      end if;
      wait for 5 ns;
    end loop;
    report "chk=" & to_hstring(chk);
    std.env.finish;
  end process;
end architecture;
