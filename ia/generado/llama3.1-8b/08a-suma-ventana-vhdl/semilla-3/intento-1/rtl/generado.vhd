library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package suma_ventana_pkg is
  function clog2(N : natural) return natural;
end package suma_ventana_pkg;

package body suma_ventana_pkg is
  function clog2(N : natural) return natural is
    variable r : natural := N;
  begin
    if r = 0 then
      return 0;
    elsif r = 1 then
      return 0;
    else
      return 1 + clog2(r / 2);
    end if;
  end function clog2;
end package body suma_ventana_pkg;

library work;
use work.suma_ventana_pkg.all;

entity suma_ventana is
  Generic (
    W : natural := 12; -- anchura de la suma (bits)
    N : natural := 8;  -- tamaño de la ventana (registros)
    ARQ : natural range 0 to 2 := 0 -- arquitectura: 0=directo, 1=árbol, 2=árbol segmentado
  );
  Port (
    clk : in std_logic;
    rst : in std_logic; -- reset síncrono activo alto
    ent_val : in std_logic; -- entrada válida
    x : in signed(W-1 downto 0); -- entrada de la suma
    sal_val : out std_logic; -- salida válida
    y : out signed(W+clog2(N)-1 downto 0) -- resultado de la suma
  );
end entity suma_ventana;

architecture behavioral of suma_ventana is
  type state_t is (idle, valid);
  signal estado : state_t := idle; -- registro del estado actual
  signal desplazamiento : natural range 0 to N-1 := 0; -- registro de desplazamiento de la ventana
  signal sumando : signed(W+clog2(N)-1 downto 0) := (others => '0'); -- acumulador de las sumas
begin
  process(clk)
    variable i : natural range 0 to N-1; -- índice del registro actual
    variable j : natural range 0 to W-1; -- índice del bit actual
  begin
    if rising_edge(clk) then
      case estado is
        when idle =>
          if rst = '1' then
            desplazamiento <= 0;
            sumando <= (others => '0');
          elsif ent_val = '1' then
            estado <= valid;
            i <= desplazamiento;
            j <= 0;
          end if;

        when valid =>
          if rst = '1' then
            estado <= idle;
          elsif ent_val = '1' then
            sumando(i) := sumando(i) + x(j);
            i <= (i+1) mod N;
            j <= (j+1) when j < W-1 else 0;
          end if;

          if i = desplazamiento and ent_val /= '1' then
            estado <= idle;
          elsif i = N-1 then
            y <= sumando(N-1 downto 0);
            sal_val <= '1';
            estado <= idle;
          end if;
      end case;
    end if;
  end process;

  process(clk)
  begin
    if rising_edge(clk) then
      if ARQ = 2 then
        for i in N-1 downto 0 loop
          sumando(i) := sumando(i) + sumando(i+1);
        end loop;
      elsif ARQ = 1 then
        for i in W-1 downto 0 loop
          if sumando(N-1+i) /= sumando(N-2+i) then
            sumando(N-1 downto N-i) := (others => '0');
          end if;
        end loop;
      end if;
    end if;
  end process;

end architecture behavioral;
