library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity arbitro is
  generic (
    N: integer := 4
  );
  port (
    clk: in std_logic;
    rst: in std_logic;                -- síncrono, activo alto
    req: in std_logic_vector(N-1 downto 0);                -- peticiones (nivel)
    gnt: out std_logic_vector(N-1 downto 0)               -- concesión registrada, un solo bit
  );
end entity arbitro;

architecture behavioral of arbitro is
  constant PW: integer := ifthenelse(N > 1, log2ceil(N), 1);

  signal ptr: unsigned(PW-1 downto 0);
  signal idx: unsigned(PW-1 downto 0);
  signal hay: std_logic;
begin

  -- Busca desde ptr+N-1 hasta ptr: la última asignación (k = 0) manda.
  process(req, ptr)
    variable k, j: integer;
  begin
    idx <= to_unsigned(0, PW);
    hay <= '0';
    for k in N-1 downto 0 loop
      j := to_integer(ptr + k);
      if j >= N then j := j - N; end if;
      if req(j) = '1' then
        idx <= to_unsigned(j, PW);
        hay <= '1';
      end if;
    end loop;
  end process;

  -- Proceso para actualizar gnt y ptr en el borde positivo de clk
  process(clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        gnt <= (others => '0');
        ptr <= to_unsigned(0, PW);
      else
        gnt <= (others => '0');
        if hay = '1' then
          gnt(to_integer(idx)) <= '1';
          ptr <= std_logic_vector(unsigned(ptr) + 1);
        end if;
      end if;
    end if;
  end process;

end architecture behavioral;
