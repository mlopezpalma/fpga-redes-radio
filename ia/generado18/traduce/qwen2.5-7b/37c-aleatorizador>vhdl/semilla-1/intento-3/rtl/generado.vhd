library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity aleatorizador is
    generic (
        autosync_default : integer := 0;
        semilla_default  : std_logic_vector(6 downto 0) := x"7F"
    );
    port (
        clk     : in  std_logic;
        rst     : in  std_logic;
        carga   : in  std_logic;
        semilla : in  std_logic_vector(6 downto 0);
        autosync: in  std_logic := autosync_default;
        deshacer: in  std_logic;
        x_val   : in  std_logic;
        x       : in  std_logic;
        y       : out std_logic;
        y_val   : out std_logic
    );
end entity aleatorizador;

architecture behavioral of aleatorizador is
    signal r : unsigned(6 downto 0);
    signal t, sal, entra : std_logic;
begin

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                r <= to_unsigned(to_integer(unsigned(semilla_default)), 7);
                y_val <= '0';
            else
                if carga = '1' then
                    r <= to_unsigned(to_integer(unsigned(semilla)), 7);
                elsif x_val = '1' then
                    r <= (r(5 downto 0) & entra);
                end if;
                y_val <= x_val and not carga;
            end if;
            sal <= t;
        end if;
    end process;

    -- LFSR para el polinomio x^7 + x^4 + 1
    t <= r(3) xor r(6); -- x^4 y x^7

    -- Determinar la entrada basada en autosincronización
    entra <= (autosync = '1') ? ((deshacer = '1' ? x : sal)) : t;

    -- Asignación de salida y_val
    y <= sal;

end architecture behavioral;
