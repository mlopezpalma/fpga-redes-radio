library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity aleatorizador is
    generic (
        autosinc_default : std_logic := '0';
        semilla_default  : unsigned(6 downto 0) := x"7F"
    );
    port (
        clk     : in  std_logic;
        rst     : in  std_logic;
        carga   : in  std_logic;
        semilla : in  unsigned(6 downto 0);
        autosinc: in  std_logic;
        deshacer: in  std_logic;
        x_val   : in  std_logic;
        x       : in  std_logic;
        y       : out std_logic;
        y_val   : out std_logic
    );
end aleatorizador;

architecture Behavioral of aleatorizador is
    signal r : unsigned(6 downto 0);
    signal t, sal, entra : std_logic;
begin

    -- Implementación del polinomio x^7 + x^4 + 1
    t <= r(3) xor r(6);

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                r <= semilla_default;
                y_val <= '0';
            else
                if carga = '1' then
                    r <= semilla;
                elsif x_val = '1' then
                    r <= (others => '0') & t or (t, r(6 downto 1));
                end if;
                y_val <= x_val and not carga;
            end if;
            sal <= x xor t;
            entra <= autosinc and ((not deshacer) ? x : sal);
        end if;
    end process;

    -- Asignación de la salida y
    y <= sal;

end Behavioral;
