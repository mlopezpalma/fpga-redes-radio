library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity arbitro is
  generic (
    N : natural := 4;  -- número de peticionarios
    PW : natural := (N > 1) ? to_integer(ceil(log2(real(N)))) : 1);
  port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    req     : in  std_logic_vector(N-1 downto 0);  -- peticiones (nivel)
    gnt     : out std_logic_vector(N-1 downto 0)   -- concesión registrada, un solo bit
  );
end arbitro;

architecture behavioral of arbitro is
  type state_type is (reset, active);
  signal current_state, next_state : state_type;
  signal ptr, idx, k, j : unsigned(PW-1 downto 0);
  signal hay : boolean;
begin

  -- Busca desde ptr+N-1 hasta ptr: la última asignación (k = 0) manda.
  process(clk)
  begin
    if rising_edge(clk) then
      current_state <= next_state;
    end if;
  end process;

  process(current_state, req, ptr, hay)
  begin
    idx <= (others => '0');
    for k in N-1 downto 0 loop
      j := ptr + k;
      if j >= to_unsigned(N, PW) then
        j := j - to_unsigned(N, PW);
      end if;
      if req(to_integer(j)) then
        idx <= j;
        hay <= true;
      end if;
    end loop;
  end process;

  -- Síncrono
  process(clk)
  begin
    if rising_edge(clk) then
      gnt <= (others => '0');
      if current_state = active and hay then
        gnt(to_integer(idx)) <= '1';
        ptr <= (idx = to_unsigned(N-1, PW)) ? to_unsigned(0, PW) : idx + 1;
      end if;
    end if;
  end process;

  -- Reset síncrono
  process(clk)
  begin
    if rising_edge(clk) then
      if rst then
        current_state <= reset;
        ptr <= (others => '0');
      else
        current_state <= active;
      end if;
    end if;
  end process;

`ifdef FORMAL
  -- Invariante para la inducción: con N que no es potencia de dos, ptr
  -- tiene valores que no se alcanzan (p. ej. 5, 6 y 7 con N = 5).
  -- Tras el primer flanco (el de reset), nunca vale N o más.
  signal f_arrancado : boolean := false;
  process(clk)
  begin
    if rising_edge(clk) then
      f_arrancado <= true;
    end if;
  end process;

  process(f_arrancado, ptr)
  begin
    if f_arrancado and not ptr = to_unsigned(N, PW) then
      assert (ptr < to_unsigned(N, PW));
    end if;
  end process;
`endif

end behavioral;
