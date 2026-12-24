-- Aleatorizador x^7 + x^4 + 1 en VHDL-2008: misma entidad y mismo ciclo a ciclo
-- que aleatorizador.v.
library ieee;
use ieee.std_logic_1164.all;

entity aleatorizador is
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        carga    : in  std_logic;
        semilla  : in  std_logic_vector(6 downto 0);
        autosinc : in  std_logic;
        deshacer : in  std_logic;
        x_val    : in  std_logic;
        x        : in  std_logic;
        y        : out std_logic;
        y_val    : out std_logic
    );
end entity;

architecture rtl of aleatorizador is
    signal r : std_logic_vector(6 downto 0);
begin
    process (clk)
        variable t, sal, entra : std_logic;
    begin
        if rising_edge(clk) then
            t := r(3) xor r(6);
            sal := x xor t;
            if autosinc = '0' then
                entra := t;
            elsif deshacer = '1' then
                entra := x;
            else
                entra := sal;
            end if;
            if rst = '1' then
                r <= (others => '1');
                y_val <= '0';
            else
                if carga = '1' then
                    r <= semilla;
                elsif x_val = '1' then
                    r <= r(5 downto 0) & entra;
                end if;
                y_val <= x_val and not carga;
            end if;
            y <= sal;
        end if;
    end process;
end architecture;
