-- Árbitro de turno rotatorio (round-robin) de N peticiones (VHDL-2008).
-- Misma entidad y mismo comportamiento ciclo a ciclo que arbitro.v.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity arbitro is
  generic (N : positive := 4);
  port (
    clk : in  std_logic;
    rst : in  std_logic;                  -- síncrono, activo alto
    req : in  std_logic_vector(N - 1 downto 0);
    gnt : out std_logic_vector(N - 1 downto 0)
  );
end entity;

architecture rtl of arbitro is
  signal ptr : natural range 0 to N - 1 := 0;  -- quién tiene la prioridad
begin
  process (clk)
    variable idx : natural range 0 to N - 1;
    variable j   : natural range 0 to 2 * N - 2;
    variable hay : boolean;
  begin
    if rising_edge(clk) then
      -- busca desde ptr+N-1 hasta ptr: la última asignación (k = 0) manda
      idx := 0;
      hay := false;
      for k in N - 1 downto 0 loop
        j := ptr + k;
        if j >= N then
          j := j - N;                     -- módulo N sin divisor
        end if;
        if req(j) = '1' then
          idx := j;
          hay := true;
        end if;
      end loop;
      gnt <= (others => '0');
      if rst = '1' then
        ptr <= 0;
      elsif hay then
        gnt(idx) <= '1';
        ptr <= 0 when idx = N - 1 else idx + 1;
      end if;
    end if;
  end process;
end architecture;
