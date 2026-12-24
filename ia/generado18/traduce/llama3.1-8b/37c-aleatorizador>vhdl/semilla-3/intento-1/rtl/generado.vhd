library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity aleatorizador is
    generic (
        WIDTH : natural := 7;
        WIDTH2 : natural := 1
    );
    port (
        clk     : in std_logic;
        rst     : in std_logic;
        carga   : in std_logic;
        semilla : in std_logic_vector(WIDTH-1 downto 0);
        autosinc: in std_logic;
        deshacer: in std_logic;
        x_val   : in std_logic;
        x       : in std_logic;
        y       : out std_logic;
        y_val   : out std_logic
    );
end aleatorizador;

architecture behavioral of aleatorizador is

    signal r : unsigned(WIDTH-1 downto 0);
    signal t : std_logic;
    signal sal: std_logic;
    signal entra : std_logic;

begin

    -- x^4 y x^7
    t <= (r(3) xor r(WIDTH));

    -- Salida del LFSR
    sal <= x xor t;

    -- Entrada para el circuito autosincronizado o aditivo
    entra <= autosync ? ((deshacer ? x : sal)) : t;

    process(clk)
        variable temp_r: unsigned(WIDTH-1 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                r <= (others => '1');
                y_val <= '0';
            else
                -- Carga la semilla
                if carga = '1' then
                    r <= unsigned(semilla);
                -- Actualiza el estado del LFSR sin resetearlo
                elsif x_val = '1' then
                    temp_r := (r(WIDTH-1) & r);
                    r <= temp_r(WIDTH-1 downto 0) or entra;
                y_val <= x_val and not carga;
            end if;
        end if;

        -- Salida del LFSR
        y <= sal;
    end process;

end behavioral;
