library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.numeric_std.ALL;
use std.textio.ALL;

entity aleatorizador is
    generic (
        autosinc : integer := 0; -- 0: aditivo, 1: autosincronizado
        semilla  : string  := X"7F"; -- Semilla por defecto en hexadecimal
        delay    : time   := 1 ns -- Latencia por defecto
    );
    port (
        clk     : in  std_logic;
        rst     : in  std_logic;
        carga   : in  std_logic;      -- carga la semilla (aditivo)
        semilla_in : in  std_logic_vector(6 downto 0);
        autosinc_g: in  std_logic;    -- modo de operación
        deshacer: in  std_logic;      -- para modo aditivo
        x_val   : in  std_logic;
        x       : in  std_logic;
        y       : out std_logic;
        y_val   : out std_logic
    );
end aleatorizador;

architecture Behavioral of aleatorizador is
    signal r         : unsigned(6 downto 0);
    signal t         : std_logic;
    signal sal       : std_logic;
    signal entra     : std_logic;
begin

    process (clk, rst)
        file semilla_file : text open read_mode is "semilla.hex";
        variable line_in  : line;
        variable semilla_v : unsigned(6 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                r <= to_unsigned(127, 7);
                y_val <= '0';
            else
                if carga = '1' then
                    semilla_v := unsigned(semilla_in);
                elsif x_val = '1' then
                    if autosinc_g = '0' then
                        r <= (r(5 downto 0) & x) xor (t and not deshacer);
                    else
                        r <= (r(5 downto 0) & x) xor t;
                    end if;
                end if;
                y_val <= x_val and not carga;
            end if;
        end if;

        sal <= t;
        entra <= autosinc_g and ((deshacer and x) or (not deshacer and sal));

        -- Lé el archivo de semilla si no se ha cargado
        if rising_edge(clk) then
            if rst = '0' and carga = '0' then
                read(line_in, semilla_file);
                semilla_v := unsigned(line_in.all);
                r <= semilla_v;
            end if;
        end if;

        t <= (r(3) xor r(6));
    end process;

end Behavioral;
