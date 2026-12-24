library IEEE;
use IEEE.STD_LOGIC.ALL;
use IEEE.NUMERIC_STD.ALL;

package suma_ventana_pkg is
  function clog2(N : natural) return natural;
end package;

package body suma_ventana_pkg is
  function clog2(N : natural) return natural is
    variable i : natural := N'high(31 downto 0);
  begin
    for j in N'range loop
      if i / 2 = j then
        return j;
      end if;
      i := i - 1;
    end loop;
    assert false report "Error en clog2: N=" & integer'image(N) severity failure;
    return 0; -- no se llega a esta línea
  end function;
end package body;

entity suma_ventana is
  Generic (
    W : natural := 12;  -- anchura de x (significandos)
    N : natural := 8;   -- tamaño de la ventana (registros de x)
    ARQ : natural range 0 to 2 := 2  -- tipo de arquitectura
  );
  Port (
    clk     : in  std_logic;
    rst     : in  std_logic;
    ent_val : in  std_logic;  -- entrada válida (0 o 1)
    x       : in  signed(W-1 downto 0);  -- entrada a sumar
    y       : out signed(W + clog2(N)-1 downto 0)  -- salida de la suma
  );
end entity;

architecture Behavioral of suma_ventana is
  type reg_t is array (natural range <>) of signed(W-1 downto 0);
  signal x_reg : reg_t(ARQ+2 downto 0);  -- registro de desplazamiento y señales de validez
begin

  process(clk)
    variable i : natural;
  begin
    if rising_edge(clk) then
      if rst = '1' then
        x_reg <= (others => (others => '0'));
        for j in ARQ+2 downto 0 loop
          y <= to_signed(0, W + clog2(N));
        end loop;
      elsif ent_val = '1' then
        -- latencia de 2 ciclos en ARQ 0 y 1, y 2+clog2(N) en ARQ 2
        for j in 0 to ARQ-1 loop
          x_reg(j+1) := x_reg(j);
        end loop;
        if ARQ = 2 then
          i := clog2(N);
          while i /= 0 loop
            x_reg(ARQ+i+1) := x_reg(ARQ+i);
            i := i - 1;
          end loop;
        end if;
        y <= to_signed(0, W + clog2(N));
        for j in ARQ downto 0 loop
          if ent_val = '1' then
            y <= signed(x_reg(j)) + y;
          else
            y <= y;
          end if;
        end loop;
      end if;
    end if;
  end process;

end architecture;
